import 'dart:convert';
import 'dart:io';

import 'package:docmind_backend/config.dart';
import 'package:docmind_backend/db.dart';
import 'package:docmind_backend/llm.dart';
import 'package:docmind_backend/parser.dart';
import 'package:docmind_backend/rag.dart';
import 'package:docmind_backend/router.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  group('Parser', () {
    late Directory tmpDir;

    setUp(() async {
      tmpDir = await Directory.systemTemp.createTemp('docmind_test_');
    });

    tearDown(() async {
      if (tmpDir.existsSync()) {
        await tmpDir.delete(recursive: true);
      }
    });

    test('parses CSV rows with header', () async {
      final file = File(p.join(tmpDir.path, 'data.csv'));
      await file.writeAsString('name,score\nalice,10\nbob,20\n');

      final sections = await parseFile(file.path);
      expect(sections.length, 1);
      expect(sections.first.location, 'Rows 1-2');
      expect(sections.first.text, contains('alice'));
    });

    test('splits Markdown by headings', () async {
      final file = File(p.join(tmpDir.path, 'notes.md'));
      await file.writeAsString('# Intro\nHello world\n## Details\nMore info\n');

      final sections = await parseFile(file.path);
      expect(sections.length, 2);
      expect(sections[0].location, 'Intro');
      expect(sections[1].location, 'Details');
    });

    test('parses TXT document', () async {
      final file = File(p.join(tmpDir.path, 'plain.txt'));
      await file.writeAsString('Simple text content.');

      final sections = await parseFile(file.path);
      expect(sections.length, 1);
      expect(sections.first.location, 'Document');
      expect(sections.first.text, 'Simple text content.');
    });
  });

  group('RAG & LLM', () {
    test('chunkText splits with overlap', () {
      final text = List.filled(1000, 'a').join();
      final chunks = chunkText(text, size: 800, overlap: 100);
      expect(chunks.length, 2);
      expect(chunks[0].length, 800);
      expect(chunks[1].length, 300);
    });

    test('empty chunks refuses to answer', () async {
      final config = AppConfig.load();
      final ans = await answerQuestion(config, 'What is the secret?', []);
      expect(ans.toLowerCase(), contains('cannot confirm'));
    });

    test('systemPrompt requires grounding', () {
      expect(systemPrompt, contains('ONLY from the provided sources'));
      expect(systemPrompt, contains('cannot confirm'));
    });
  });

  group('HTTP Endpoints', () {
    late Directory tmpDir;
    late AppDatabase db;
    late Handler handler;

    setUp(() async {
      tmpDir = await Directory.systemTemp.createTemp('docmind_api_');
      final config = AppConfig.load(tmpDir.path);
      Directory(config.uploadsDir).createSync(recursive: true);
      db = AppDatabase(config.dbPath)..initDb();
      handler = buildHandler(config, db);
    });

    tearDown(() async {
      db.close();
      if (tmpDir.existsSync()) {
        await tmpDir.delete(recursive: true);
      }
    });

    test('GET /health returns ok', () async {
      final res = await handler(
        Request('GET', Uri.parse('http://localhost/health')),
      );
      expect(res.statusCode, 200);
      final body = jsonDecode(await res.readAsString());
      expect(body['status'], 'ok');
    });

    test('POST /chats and GET /chats work', () async {
      final createRes = await handler(
        Request(
          'POST',
          Uri.parse('http://localhost/chats'),
          body: jsonEncode({'title': 'Test Chat', 'doc_ids': []}),
        ),
      );
      expect(createRes.statusCode, 201);
      final chat = jsonDecode(await createRes.readAsString());
      expect(chat['title'], 'Test Chat');

      final listRes = await handler(
        Request('GET', Uri.parse('http://localhost/chats')),
      );
      expect(listRes.statusCode, 200);
      final chats = jsonDecode(await listRes.readAsString()) as List;
      expect(chats.length, 1);
    });

    test('POST /chats/{id}/messages refuses when no chunks', () async {
      final createRes = await handler(
        Request(
          'POST',
          Uri.parse('http://localhost/chats'),
          body: jsonEncode({'title': 'Test', 'doc_ids': []}),
        ),
      );
      final chat = jsonDecode(await createRes.readAsString());

      final msgRes = await handler(
        Request(
          'POST',
          Uri.parse('http://localhost/chats/${chat['id']}/messages'),
          body: jsonEncode({'question': 'What is on page 99?'}),
        ),
      );
      expect(msgRes.statusCode, 200);
      final data = jsonDecode(await msgRes.readAsString());
      expect((data['answer'] as String).toLowerCase(), contains('cannot confirm'));
      expect(data['citations'], isEmpty);
    });
  });
}
