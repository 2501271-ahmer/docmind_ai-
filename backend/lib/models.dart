/// Request body for `POST /chats`.
class ChatCreate {
  final String title;
  final List<String> docIds;

  ChatCreate({
    this.title = 'New Chat',
    this.docIds = const [],
  });

  factory ChatCreate.fromJson(Map<String, dynamic> json) {
    final rawIds = json['doc_ids'];
    final ids = rawIds is List
        ? rawIds.map((e) => e.toString()).toList()
        : <String>[];
    return ChatCreate(
      title: (json['title'] as String?) ?? 'New Chat',
      docIds: ids,
    );
  }
}

/// Request body for `POST /chats/{chat_id}/messages`.
class MessageCreate {
  final String question;
  final List<String>? docIds;

  MessageCreate({
    required this.question,
    this.docIds,
  });

  factory MessageCreate.fromJson(Map<String, dynamic> json) {
    final rawIds = json['doc_ids'];
    final ids = rawIds is List
        ? rawIds.map((e) => e.toString()).toList()
        : null;
    return MessageCreate(
      question: (json['question'] as String?) ?? '',
      docIds: ids,
    );
  }
}

/// Request body for `POST /documents/{doc_id}/study`.
class StudyRequest {
  final String type; // "summary", "quiz", or "flashcards"

  StudyRequest({required this.type});

  factory StudyRequest.fromJson(Map<String, dynamic> json) {
    return StudyRequest(
      type: (json['type'] as String?) ?? '',
    );
  }

  bool get isValid =>
      type == 'summary' || type == 'quiz' || type == 'flashcards';
}

/// A source citation attached to an assistant answer.
class Citation {
  final int n;
  final String docName;
  final String location;
  final String excerpt;

  Citation({
    required this.n,
    required this.docName,
    required this.location,
    required this.excerpt,
  });

  Map<String, dynamic> toJson() => {
        'n': n,
        'doc_name': docName,
        'location': location,
        'excerpt': excerpt,
      };

  factory Citation.fromJson(Map<String, dynamic> json) {
    return Citation(
      n: (json['n'] as num).toInt(),
      docName: (json['doc_name'] as String?) ?? 'Unknown',
      location: (json['location'] as String?) ?? '',
      excerpt: (json['excerpt'] as String?) ?? '',
    );
  }
}

/// A parsed text section from a document (e.g., one PDF page or slide).
class ParsedSection {
  final String text;
  final String location;

  ParsedSection({
    required this.text,
    required this.location,
  });
}
