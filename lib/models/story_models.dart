/// Story styles supported by Story-Based Learning.
enum StoryStyle {
  storyMode('story_mode', 'Story Mode', 'Engaging narrative that explains concepts as a cohesive story.'),
  interactiveStory('interactive_story', 'Interactive Story', 'Learn with checkpoints, choices, and reflection prompts.'),
  realLifeStory('real_life_story', 'Real-Life Story', 'Practical real-world scenarios and case-study examples.'),
  simpleStory('simple_story', 'Simple Story', 'Clear, beginner-friendly language with everyday analogies.');

  final String apiValue;
  final String label;
  final String description;

  const StoryStyle(this.apiValue, this.label, this.description);

  static StoryStyle fromApiValue(String? value) {
    return StoryStyle.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => StoryStyle.storyMode,
    );
  }
}

/// An important concept or definition extracted from the document.
class StoryConcept {
  final String term;
  final String definition;
  final int? pageReference;

  const StoryConcept({
    required this.term,
    required this.definition,
    this.pageReference,
  });

  factory StoryConcept.fromJson(Map<String, dynamic> json) {
    return StoryConcept(
      term: (json['term'] ?? '').toString(),
      definition: (json['definition'] ?? '').toString(),
      pageReference: json['page_reference'] is int
          ? json['page_reference'] as int
          : int.tryParse('${json['page_reference'] ?? ''}'),
    );
  }

  Map<String, dynamic> toJson() => {
        'term': term,
        'definition': definition,
        if (pageReference != null) 'page_reference': pageReference,
      };
}

/// A single section/chapter of a generated learning story.
class StorySection {
  final String heading;
  final String content;
  final int? pageReference;
  final String? interactivePrompt;

  const StorySection({
    required this.heading,
    required this.content,
    this.pageReference,
    this.interactivePrompt,
  });

  factory StorySection.fromJson(Map<String, dynamic> json) {
    return StorySection(
      heading: (json['heading'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      pageReference: json['page_reference'] is int
          ? json['page_reference'] as int
          : int.tryParse('${json['page_reference'] ?? ''}'),
      interactivePrompt: json['interactive_prompt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'heading': heading,
        'content': content,
        if (pageReference != null) 'page_reference': pageReference,
        if (interactivePrompt != null) 'interactive_prompt': interactivePrompt,
      };
}

/// A multiple-choice quiz question generated from the story.
class StoryQuizQuestion {
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String explanation;

  const StoryQuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
  });

  factory StoryQuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final optionsList = rawOptions is List
        ? rawOptions.map((e) => e.toString()).toList()
        : <String>[];
    return StoryQuizQuestion(
      question: (json['question'] ?? '').toString(),
      options: optionsList,
      correctAnswer: (json['correct_answer'] ?? '').toString(),
      explanation: (json['explanation'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'correct_answer': correctAnswer,
        'explanation': explanation,
      };
}

/// A follow-up question and answer about the story.
class StoryFollowUp {
  final String question;
  final String answer;
  final List<int> pageReferences;

  const StoryFollowUp({
    required this.question,
    required this.answer,
    this.pageReferences = const [],
  });

  factory StoryFollowUp.fromJson(Map<String, dynamic> json) {
    final rawPages = json['page_references'];
    final pages = rawPages is List
        ? rawPages.map((e) => int.tryParse(e.toString())).whereType<int>().toList()
        : <int>[];
    return StoryFollowUp(
      question: (json['question'] ?? '').toString(),
      answer: (json['answer'] ?? '').toString(),
      pageReferences: pages,
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'answer': answer,
        'page_references': pageReferences,
      };
}

/// Complete educational story generated from an uploaded document.
class LearningStory {
  final String id;
  final String documentId;
  final String documentName;
  final String topic;
  final StoryStyle style;
  final String title;
  final String summary;
  final List<StorySection> sections;
  final List<StoryConcept> concepts;
  final int estimatedReadMinutes;
  final DateTime createdAt;
  final double readingProgress;

  const LearningStory({
    required this.id,
    required this.documentId,
    required this.documentName,
    required this.topic,
    required this.style,
    required this.title,
    required this.summary,
    required this.sections,
    required this.concepts,
    required this.estimatedReadMinutes,
    required this.createdAt,
    this.readingProgress = 0.0,
  });

  LearningStory copyWith({
    double? readingProgress,
  }) {
    return LearningStory(
      id: id,
      documentId: documentId,
      documentName: documentName,
      topic: topic,
      style: style,
      title: title,
      summary: summary,
      sections: sections,
      concepts: concepts,
      estimatedReadMinutes: estimatedReadMinutes,
      createdAt: createdAt,
      readingProgress: readingProgress ?? this.readingProgress,
    );
  }

  /// Plain text version of the story for text-to-speech playback.
  String toSpeakableText() {
    final buffer = StringBuffer('$title. $summary. ');
    for (final section in sections) {
      buffer.write('${section.heading}. ${section.content} ');
    }
    return buffer.toString().trim();
  }

  factory LearningStory.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final sectionsList = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map((e) => StorySection.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <StorySection>[];

    final rawConcepts = json['concepts'];
    final conceptsList = rawConcepts is List
        ? rawConcepts
            .whereType<Map>()
            .map((e) => StoryConcept.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <StoryConcept>[];

    final wordCount = sectionsList.fold<int>(
      0,
      (sum, s) => sum + s.content.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length,
    );
    final computedMinutes = (wordCount / 180).ceil().clamp(1, 60);

    return LearningStory(
      id: (json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString()).toString(),
      documentId: (json['document_id'] ?? '').toString(),
      documentName: (json['document_name'] ?? 'Document').toString(),
      topic: (json['topic'] ?? 'General').toString(),
      style: StoryStyle.fromApiValue(json['style']?.toString()),
      title: (json['title'] ?? 'Learning Story').toString(),
      summary: (json['summary'] ?? '').toString(),
      sections: sectionsList,
      concepts: conceptsList,
      estimatedReadMinutes: json['estimated_read_minutes'] is int
          ? json['estimated_read_minutes'] as int
          : computedMinutes,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      readingProgress: (json['reading_progress'] is num)
          ? (json['reading_progress'] as num).toDouble().clamp(0.0, 1.0)
          : 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'document_id': documentId,
        'document_name': documentName,
        'topic': topic,
        'style': style.apiValue,
        'title': title,
        'summary': summary,
        'sections': sections.map((s) => s.toJson()).toList(),
        'concepts': concepts.map((c) => c.toJson()).toList(),
        'estimated_read_minutes': estimatedReadMinutes,
        'created_at': createdAt.toIso8601String(),
        'reading_progress': readingProgress,
      };
}
