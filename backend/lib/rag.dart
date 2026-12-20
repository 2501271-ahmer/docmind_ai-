import 'dart:math';

import 'package:uuid/uuid.dart';

import 'db.dart';
import 'parser.dart';

const _uuid = Uuid();

/// Splits [text] into overlapping character chunks (default 800 chars, 100 overlap).
List<String> chunkText(String text, {int size = 800, int overlap = 100}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return [];

  final chunks = <String>[];
  var start = 0;
  final step = max(1, size - overlap);

  while (start < trimmed.length) {
    final end = min(start + size, trimmed.length);
    final piece = trimmed.substring(start, end).trim();
    if (piece.isNotEmpty) {
      chunks.add(piece);
    }
    if (end >= trimmed.length) break;
    start += step;
  }
  return chunks;
}

/// Parses [filePath], chunks its sections, and stores them in SQLite.
Future<void> indexDocument(
    AppDatabase db, String docId, String filePath) async {
  try {
    final sections = await parseFile(filePath);
    final rows = <Map<String, String>>[];

    for (final sec in sections) {
      for (final chunk in chunkText(sec.text)) {
        rows.add({
          'id': _uuid.v4().replaceAll('-', ''),
          'doc_id': docId,
          'location': sec.location,
          'text': chunk,
        });
      }
    }

    if (rows.isEmpty) {
      throw Exception('No text could be extracted from the document.');
    }

    db.insertChunks(rows);
    db.updateDocumentStatus(docId, 'ready');
  } catch (e) {
    db.updateDocumentStatus(docId, 'failed', e.toString());
  }
}

/// Removes all indexed chunks for [docId].
void deleteDocumentVectors(AppDatabase db, String docId) {
  db.deleteChunksByDoc(docId);
}

/// Retrieves the top [limit] most relevant chunks for [query] from [docIds].
List<Map<String, dynamic>> retrieve(
  AppDatabase db,
  String query,
  List<String> docIds, {
  int limit = 5,
}) {
  if (docIds.isEmpty) return [];

  final chunks = db.getChunksByDocIds(docIds);
  if (chunks.isEmpty) return [];

  final queryTerms = _tokenize(query);
  if (queryTerms.isEmpty) {
    return chunks.take(limit).toList();
  }

  final scored = <_ScoredChunk>[];
  for (final chunk in chunks) {
    final text = (chunk['text'] as String?) ?? '';
    final score = _scoreChunk(queryTerms, text);
    scored.add(_ScoredChunk(chunk, score));
  }

  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored.take(limit).map((s) => s.chunk).toList();
}

Set<String> _tokenize(String text) {
  return RegExp(r'[a-z0-9]+')
      .allMatches(text.toLowerCase())
      .map((m) => m.group(0)!)
      .where((w) => w.length > 1)
      .toSet();
}

double _scoreChunk(Set<String> queryTerms, String text) {
  final lower = text.toLowerCase();
  final docTerms = _tokenize(lower);
  if (docTerms.isEmpty) return 0.0;

  var matches = 0;
  for (final term in queryTerms) {
    if (docTerms.contains(term)) {
      matches++;
    }
  }
  if (matches == 0) return 0.0;

  // Normalize by sqrt of document length so shorter focused chunks rank well.
  return matches / sqrt(docTerms.length);
}

class _ScoredChunk {
  final Map<String, dynamic> chunk;
  final double score;
  _ScoredChunk(this.chunk, this.score);
}
