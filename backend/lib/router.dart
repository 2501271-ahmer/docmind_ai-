import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';

import 'config.dart';
import 'db.dart';
import 'email.dart';
import 'llm.dart';
import 'models.dart';
import 'parser.dart';
import 'rag.dart';

const _uuid = Uuid();

Response _jsonResponse(int statusCode, Object body) {
  return Response(
    statusCode,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json'},
  );
}

String _userId(Request request) {
  return (request.headers['x-user-id'] ?? '').trim();
}

String _mimeType(String filePath) {
  switch (p.extension(filePath).toLowerCase()) {
    case '.html':
      return 'text/html; charset=utf-8';
    case '.js':
    case '.mjs':
      return 'application/javascript; charset=utf-8';
    case '.css':
      return 'text/css; charset=utf-8';
    case '.json':
      return 'application/json; charset=utf-8';
    case '.png':
      return 'image/png';
    case '.jpg':
    case '.jpeg':
      return 'image/jpeg';
    case '.svg':
      return 'image/svg+xml';
    case '.ico':
      return 'image/x-icon';
    case '.woff':
      return 'font/woff';
    case '.woff2':
      return 'font/woff2';
    case '.ttf':
      return 'font/ttf';
    case '.otf':
      return 'font/otf';
    case '.wasm':
      return 'application/wasm';
    default:
      return 'application/octet-stream';
  }
}

Future<Response> _serveWebApp(Request request, String publicDir) async {
  final root = Directory(publicDir);
  if (!root.existsSync()) {
    return _jsonResponse(404, {'detail': 'Web app not built'});
  }
  final relPath = request.url.path.isEmpty ? 'index.html' : request.url.path;
  final candidate = File(p.normalize(p.join(publicDir, relPath)));
  if (p.isWithin(p.normalize(publicDir), candidate.path) &&
      candidate.existsSync()) {
    return Response.ok(
      await candidate.readAsBytes(),
      headers: {'content-type': _mimeType(candidate.path)},
    );
  }
  final indexFile = File(p.join(publicDir, 'index.html'));
  if (indexFile.existsSync()) {
    return Response.ok(
      await indexFile.readAsBytes(),
      headers: {'content-type': 'text/html; charset=utf-8'},
    );
  }
  return Response.notFound('Not found');
}

/// Builds the Shelf HTTP [Handler] with all DocuMind AI endpoints.
Handler buildHandler(AppConfig config, AppDatabase db) {
  final router = Router();

  router.get('/health', (Request request) {
    return _jsonResponse(200, {'status': 'ok'});
  });

  router.post('/auth/notify-login', (Request request) async {
    try {
      final raw = await request.readAsString();
      final json = raw.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(raw) as Map<String, dynamic>;
      final email = (json['email'] as String? ?? '').trim();
      final event = (json['event'] as String? ?? 'login').trim();
      if (email.isEmpty) {
        return _jsonResponse(400, {'detail': 'Email is required'});
      }
      if (!config.isEmailConfigured) {
        return _jsonResponse(200, {
          'sent': false,
          'reason': 'Email not configured in backend/.env',
        });
      }
      final sent = await sendAuthNotificationEmail(
        config,
        toEmail: email,
        event: event,
      );
      stdout.writeln(
          'Auth email [$event] -> $email (from: ${config.smtpFrom}) | sent=$sent');
      return _jsonResponse(200, {'sent': sent, 'to': email});
    } catch (e) {
      return _jsonResponse(200, {'sent': false, 'error': e.toString()});
    }
  });

  router.post('/documents', (Request request) async {
    try {
      final multipart = request.multipart();
      if (multipart == null) {
        return _jsonResponse(400, {'detail': 'Expected multipart/form-data'});
      }

      String? filename;
      List<int>? content;

      await for (final part in multipart.parts) {
        final disposition = part.headers['content-disposition'] ?? '';
        final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(disposition);
        if (nameMatch?.group(1) == 'file' && content == null) {
          final fileMatch =
              RegExp(r'filename="([^"]*)"').firstMatch(disposition);
          filename = fileMatch?.group(1) ?? 'untitled';
          content = await part.readBytes();
        } else {
          // Drain any extra parts so the HTTP socket closes cleanly.
          await part.drain<void>();
        }
      }

      if (filename == null || content == null) {
        return _jsonResponse(400, {'detail': 'Missing file field'});
      }

      final ext = p.extension(filename).replaceFirst('.', '').toLowerCase();
      if (!AppConfig.allowedExts.contains(ext)) {
        return _jsonResponse(400, {'detail': 'Unsupported file type: .$ext'});
      }

      if (content.length > AppConfig.maxFileSize) {
        return _jsonResponse(400, {'detail': 'File exceeds 20 MB limit'});
      }

      final docId = _uuid.v4().replaceAll('-', '');
      final filePath = p.join(config.uploadsDir, '$docId.$ext');
      await File(filePath).writeAsBytes(content);

      final doc = db.insertDocument(
        docId: docId,
        userId: _userId(request),
        name: filename,
        ext: ext,
        size: content.length,
        filePath: filePath,
      );

      unawaited(Future.delayed(
        const Duration(milliseconds: 50),
        () => indexDocument(db, docId, filePath),
      ));
      return _jsonResponse(201, doc);
    } catch (e) {
      return _jsonResponse(500, {'detail': 'Upload failed: $e'});
    }
  });

  router.get('/documents', (Request request) {
    return _jsonResponse(200, db.listDocuments(userId: _userId(request)));
  });

  router.delete('/documents/<docId>', (Request request, String docId) {
    final doc = db.getDocument(docId);
    if (doc == null || doc['user_id'] != _userId(request)) {
      return _jsonResponse(404, {'detail': 'Document not found'});
    }

    deleteDocumentVectors(db, docId);

    final file = File(doc['file_path'] as String);
    if (file.existsSync()) {
      file.deleteSync();
    }

    db.deleteDocument(docId);
    return _jsonResponse(200, {'deleted': docId});
  });

  router.post('/chats', (Request request) async {
    final raw = await request.readAsString();
    final json = raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final body = ChatCreate.fromJson(json);
    final chatId = _uuid.v4().replaceAll('-', '');
    final chat = db.insertChat(
      chatId: chatId,
      userId: _userId(request),
      title: body.title,
      docIds: body.docIds,
    );
    return _jsonResponse(201, chat);
  });

  router.get('/chats', (Request request) {
    return _jsonResponse(200, db.listChats(userId: _userId(request)));
  });

  router.delete('/chats/<chatId>', (Request request, String chatId) {
    final chat = db.getChat(chatId);
    if (chat == null || chat['user_id'] != _userId(request)) {
      return _jsonResponse(404, {'detail': 'Chat not found'});
    }
    db.deleteChat(chatId);
    return _jsonResponse(200, {'deleted': chatId});
  });

  router.get('/chats/<chatId>/messages', (Request request, String chatId) {
    final chat = db.getChat(chatId);
    if (chat == null || chat['user_id'] != _userId(request)) {
      return _jsonResponse(404, {'detail': 'Chat not found'});
    }
    return _jsonResponse(200, db.listMessages(chatId));
  });

  router.post('/chats/<chatId>/messages',
      (Request request, String chatId) async {
    final chat = db.getChat(chatId);
    if (chat == null || chat['user_id'] != _userId(request)) {
      return _jsonResponse(404, {'detail': 'Chat not found'});
    }

    final raw = await request.readAsString();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final body = MessageCreate.fromJson(json);
    final question = body.question.trim();
    if (question.isEmpty) {
      return _jsonResponse(400, {'detail': 'Question cannot be empty'});
    }

    final docIds = body.docIds ??
        (chat['doc_ids'] as List<dynamic>).map((e) => e.toString()).toList();

    db.insertMessage(
      msgId: _uuid.v4().replaceAll('-', ''),
      chatId: chatId,
      role: 'user',
      content: question,
    );

    final rawChunks = retrieve(db, question, docIds, limit: 5);
    final docNames = <String, String>{};
    final enriched = <Map<String, dynamic>>[];
    final citations = <Map<String, dynamic>>[];

    for (var i = 0; i < rawChunks.length; i++) {
      final c = rawChunks[i];
      final did = c['doc_id'] as String;
      docNames.putIfAbsent(did, () {
        final d = db.getDocument(did);
        return (d?['name'] as String?) ?? 'Unknown';
      });
      enriched.add({...c, 'doc_name': docNames[did]});
      citations.add(Citation(
        n: i + 1,
        docName: docNames[did]!,
        location: c['location'] as String,
        excerpt: c['text'] as String,
      ).toJson());
    }

    final String answer;
    try {
      answer = await answerQuestion(config, question, enriched);
    } catch (e) {
      return _jsonResponse(502, {'detail': e.toString()});
    }

    db.insertMessage(
      msgId: _uuid.v4().replaceAll('-', ''),
      chatId: chatId,
      role: 'assistant',
      content: answer,
      citations: citations,
    );

    return _jsonResponse(200, {'answer': answer, 'citations': citations});
  });

  router.post('/documents/<docId>/study',
      (Request request, String docId) async {
    final doc = db.getDocument(docId);
    if (doc == null || doc['user_id'] != _userId(request)) {
      return _jsonResponse(404, {'detail': 'Document not found'});
    }
    if (doc['status'] != 'ready') {
      return _jsonResponse(400, {'detail': 'Document is not ready yet'});
    }

    final raw = await request.readAsString();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final body = StudyRequest.fromJson(json);
    if (!body.isValid) {
      return _jsonResponse(400, {
        'detail': 'Invalid study type. Must be summary, quiz, or flashcards.'
      });
    }

    final sections = await parseFile(doc['file_path'] as String);
    final fullText = sections.map((s) => s.text).join('\n\n').trim();
    if (fullText.isEmpty) {
      return _jsonResponse(400, {'detail': 'Document has no text'});
    }

    try {
      final result = await generateStudyMaterial(
        config,
        body.type,
        doc['name'] as String,
        fullText,
      );
      return _jsonResponse(200, result);
    } catch (e) {
      return _jsonResponse(502, {'detail': e.toString()});
    }
  });

  final publicDir = p.join(config.baseDir, 'public');
  final apiHandler = router.call;

  Future<Response> rootHandler(Request request) async {
    final res = await apiHandler(request);
    if (res.statusCode == 404 && request.method == 'GET') {
      return await _serveWebApp(request, publicDir);
    }
    return res;
  }

  return const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsHeaders(headers: {
        'Access-Control-Allow-Headers':
            'Origin, Content-Type, Accept, Authorization, X-User-Id',
      }))
      .addHandler(rootHandler);
}
