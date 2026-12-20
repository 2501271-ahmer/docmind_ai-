import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

/// SQLite database wrapper for documents, chats, messages, and RAG chunks.
class AppDatabase {
  final Database _db;

  AppDatabase(String dbPath) : _db = sqlite3.open(dbPath);

  /// Creates tables if they do not exist yet and migrates user_id columns.
  void initDb() {
    _db.execute('''
      CREATE TABLE IF NOT EXISTS documents (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        ext TEXT NOT NULL,
        size INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        status TEXT NOT NULL,
        error TEXT,
        created_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS chats (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        doc_ids TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS messages (
        id TEXT PRIMARY KEY,
        chat_id TEXT NOT NULL,
        role TEXT NOT NULL,
        content TEXT NOT NULL,
        citations TEXT,
        created_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS chunks (
        id TEXT PRIMARY KEY,
        doc_id TEXT NOT NULL,
        location TEXT NOT NULL,
        text TEXT NOT NULL
      );
    ''');
    _ensureColumn('documents', 'user_id', "TEXT NOT NULL DEFAULT ''");
    _ensureColumn('chats', 'user_id', "TEXT NOT NULL DEFAULT ''");
  }

  void _ensureColumn(String table, String column, String definition) {
    final cols = _db.select('PRAGMA table_info($table)');
    final exists = cols.any((row) => row['name'] == column);
    if (!exists) {
      _db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  void close() => _db.dispose();

  String nowIso() => DateTime.now().toUtc().toIso8601String();

  // --- Documents ---

  Map<String, dynamic> insertDocument({
    required String docId,
    required String userId,
    required String name,
    required String ext,
    required int size,
    required String filePath,
  }) {
    final createdAt = nowIso();
    _db.execute(
      'INSERT INTO documents (id, user_id, name, ext, size, file_path, status, error, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [docId, userId, name, ext, size, filePath, 'queued', null, createdAt],
    );
    return getDocument(docId)!;
  }

  List<Map<String, dynamic>> listDocuments({String userId = ''}) {
    final result = _db.select(
      'SELECT * FROM documents WHERE user_id = ? ORDER BY created_at DESC',
      [userId],
    );
    return result.map(_rowToMap).toList();
  }

  Map<String, dynamic>? getDocument(String docId) {
    final result =
        _db.select('SELECT * FROM documents WHERE id = ?', [docId]);
    if (result.isEmpty) return null;
    return _rowToMap(result.first);
  }

  void updateDocumentStatus(String docId, String status, [String? error]) {
    _db.execute(
      'UPDATE documents SET status = ?, error = ? WHERE id = ?',
      [status, error, docId],
    );
  }

  void deleteDocument(String docId) {
    _db.execute('DELETE FROM documents WHERE id = ?', [docId]);
  }

  // --- Chats ---

  Map<String, dynamic> _chatMap(Row row) {
    final map = _rowToMap(row);
    map['doc_ids'] = jsonDecode(map['doc_ids'] as String) as List<dynamic>;
    return map;
  }

  Map<String, dynamic> insertChat({
    required String chatId,
    required String userId,
    required String title,
    required List<String> docIds,
  }) {
    final createdAt = nowIso();
    _db.execute(
      'INSERT INTO chats (id, user_id, title, doc_ids, created_at) VALUES (?, ?, ?, ?, ?)',
      [chatId, userId, title, jsonEncode(docIds), createdAt],
    );
    return getChat(chatId)!;
  }

  List<Map<String, dynamic>> listChats({String userId = ''}) {
    final result = _db.select(
      'SELECT * FROM chats WHERE user_id = ? ORDER BY created_at DESC',
      [userId],
    );
    return result.map(_chatMap).toList();
  }

  Map<String, dynamic>? getChat(String chatId) {
    final result = _db.select('SELECT * FROM chats WHERE id = ?', [chatId]);
    if (result.isEmpty) return null;
    return _chatMap(result.first);
  }

  void deleteChat(String chatId) {
    _db.execute('DELETE FROM messages WHERE chat_id = ?', [chatId]);
    _db.execute('DELETE FROM chats WHERE id = ?', [chatId]);
  }

  // --- Messages ---

  Map<String, dynamic> insertMessage({
    required String msgId,
    required String chatId,
    required String role,
    required String content,
    List<Map<String, dynamic>>? citations,
  }) {
    final createdAt = nowIso();
    final citJson = citations != null ? jsonEncode(citations) : null;
    _db.execute(
      'INSERT INTO messages (id, chat_id, role, content, citations, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [msgId, chatId, role, content, citJson, createdAt],
    );
    return {
      'id': msgId,
      'chat_id': chatId,
      'role': role,
      'content': content,
      'citations': citations ?? <Map<String, dynamic>>[],
      'created_at': createdAt,
    };
  }

  List<Map<String, dynamic>> listMessages(String chatId) {
    final result = _db.select(
      'SELECT * FROM messages WHERE chat_id = ? ORDER BY created_at ASC',
      [chatId],
    );
    return result.map((row) {
      final map = _rowToMap(row);
      final rawCit = map['citations'] as String?;
      map['citations'] =
          rawCit != null ? jsonDecode(rawCit) as List<dynamic> : <dynamic>[];
      return map;
    }).toList();
  }

  // --- RAG Chunks ---

  void insertChunks(List<Map<String, String>> chunks) {
    final stmt = _db.prepare(
      'INSERT INTO chunks (id, doc_id, location, text) VALUES (?, ?, ?, ?)',
    );
    try {
      for (final c in chunks) {
        stmt.execute([c['id'], c['doc_id'], c['location'], c['text']]);
      }
    } finally {
      stmt.dispose();
    }
  }

  void deleteChunksByDoc(String docId) {
    _db.execute('DELETE FROM chunks WHERE doc_id = ?', [docId]);
  }

  List<Map<String, dynamic>> getChunksByDocIds(List<String> docIds) {
    if (docIds.isEmpty) return [];
    final placeholders = List.filled(docIds.length, '?').join(', ');
    final result = _db.select(
      'SELECT doc_id, location, text FROM chunks WHERE doc_id IN ($placeholders)',
      docIds,
    );
    return result.map(_rowToMap).toList();
  }

  Map<String, dynamic> _rowToMap(Row row) {
    final map = <String, dynamic>{};
    for (final col in row.keys) {
      map[col] = row[col];
    }
    return map;
  }
}
