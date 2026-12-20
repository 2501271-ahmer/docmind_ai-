import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/chat_mode_models.dart';

final String kBaseUrl =
    kIsWeb ? 'http://127.0.0.1:8000' : 'http://192.168.0.102:8000';

final dio = Dio(BaseOptions(
  baseUrl: kBaseUrl,
  connectTimeout: const Duration(seconds: 30),
  receiveTimeout: const Duration(seconds: 30),
))
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
        if (uid.isNotEmpty) {
          options.headers['X-User-Id'] = uid;
        }
        handler.next(options);
      },
    ),
  );

final documentsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await dio.get('/documents');
  return List<Map<String, dynamic>>.from(res.data);
});

Future<void> uploadDocument(PlatformFile file) async {
  final bytes = await file.readAsBytes();
  await uploadDocumentBytes(file.name, bytes);
}

Future<void> uploadDocumentBytes(String name, List<int> bytes) async {
  final multipart = MultipartFile.fromBytes(bytes, filename: name);
  final form = FormData.fromMap({'file': multipart});
  await dio.post(
    '/documents',
    data: form,
    options: Options(
      sendTimeout: const Duration(minutes: 2),
      receiveTimeout: const Duration(minutes: 2),
    ),
  );
}

Future<void> deleteDocument(String id) async {
  await dio.delete('/documents/$id');
}

final chatsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await dio.get('/chats');
  return List<Map<String, dynamic>>.from(res.data);
});

Future<List<Map<String, dynamic>>> getChatMessages(String chatId) async {
  final res = await dio.get('/chats/$chatId/messages');
  return List<Map<String, dynamic>>.from(res.data);
}

Future<void> deleteChat(String chatId) async {
  await dio.delete('/chats/$chatId');
}

Future<Map<String, dynamic>> createChat(String title, List<String> docIds) async {
  final res = await dio.post('/chats', data: {'title': title, 'doc_ids': docIds});
  return Map<String, dynamic>.from(res.data);
}

Future<Map<String, dynamic>> sendChatMessage(
  String chatId,
  String question,
  List<String> docIds, {
  ChatMode mode = ChatMode.document,
  bool searchLibrary = false,
}) async {
  final req = AskQuestionRequest(
    question: question,
    mode: mode,
    documentIds: mode == ChatMode.document ? docIds : null,
    searchLibrary: searchLibrary,
  );
  final res = await dio.post(
    '/chats/$chatId/messages',
    data: req.toJson(),
  );
  return Map<String, dynamic>.from(res.data);
}

Future<Map<String, dynamic>> generateStudy(String docId, String type) async {
  final res = await dio.post('/documents/$docId/study', data: {'type': type});
  return Map<String, dynamic>.from(res.data);
}

Future<void> notifyAuthEmail(String email, {required bool isRegister}) async {
  try {
    await dio.post(
      '/auth/notify-login',
      data: {'email': email, 'event': isRegister ? 'register' : 'login'},
    );
  } catch (_) {
    // Never block login/registration if email notification fails.
  }
}
