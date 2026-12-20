/// Chat mode: grounded in selected documents, or open-ended Ask Anything.
enum ChatMode {
  document('document'),
  anything('anything');

  final String value;
  const ChatMode(this.value);
}

/// Request payload for `POST /chats/{chat_id}/messages`.
class AskQuestionRequest {
  final String question;
  final ChatMode mode;
  final List<String>? documentIds;
  final bool searchLibrary;

  const AskQuestionRequest({
    required this.question,
    this.mode = ChatMode.document,
    this.documentIds,
    this.searchLibrary = false,
  });

  Map<String, dynamic> toJson() => {
        'question': question,
        'mode': mode.value,
        if (documentIds != null) 'document_ids': documentIds,
        'search_library': searchLibrary,
      };
}

/// Response payload from `POST /chats/{chat_id}/messages`.
class AskQuestionResponse {
  final String answer;
  final List<Map<String, dynamic>> citations;
  final String sourceType; // "documents" | "general"

  const AskQuestionResponse({
    required this.answer,
    required this.citations,
    required this.sourceType,
  });

  bool get isFromDocuments => sourceType == 'documents';

  factory AskQuestionResponse.fromJson(Map<String, dynamic> json) {
    final rawCitations = json['citations'] as List<dynamic>? ?? const [];
    return AskQuestionResponse(
      answer: (json['answer'] as String?) ?? '',
      citations: rawCitations
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      sourceType: (json['source_type'] as String?) ??
          (rawCitations.isNotEmpty ? 'documents' : 'general'),
    );
  }
}
