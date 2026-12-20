import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../models/chat_mode_models.dart';
import '../models/story_models.dart';

const _kSavedStoriesKey = 'saved_learning_stories_v1';

/// Reusable service for generating, querying, quizzing, and saving learning stories.
/// Reuses the existing backend chat/Groq endpoints so no API keys are exposed in Flutter.
class StoryService {
  const StoryService();

  /// Generates an educational story strictly from the selected document and topic.
  Future<LearningStory> generateStory({
    required String documentId,
    required String documentName,
    required String topic,
    required StoryStyle style,
  }) async {
    final cleanTopic = topic.trim().isEmpty ? 'main concepts and summary' : topic.trim();
    final prompt = '''
$cleanTopic

Explain "$cleanTopic" from "$documentName" as a ${style.label} (${style.description}).
Keep all facts accurate to the document. Return ONLY valid JSON:
{"title":"Title","summary":"2-sentence summary","estimated_read_minutes":3,"sections":[{"heading":"Heading","content":"Story text","page_reference":1,"interactive_prompt":null}],"concepts":[{"term":"Term","definition":"Definition","page_reference":1}]}
''';

    try {
      final rawText = await _askDocument(
        documentId: documentId,
        title: 'Story: $cleanTopic',
        prompt: prompt,
      );
      Map<String, dynamic> jsonMap;
      try {
        jsonMap = _extractJsonMap(rawText);
      } catch (_) {
        jsonMap = {
          'title': '$cleanTopic (${style.label})',
          'summary': 'Generated from $documentName',
          'sections': [
            {
              'heading': cleanTopic,
              'content': rawText.trim().isEmpty ? 'No content returned from AI.' : rawText.trim(),
            }
          ],
          'concepts': <Map<String, dynamic>>[],
        };
      }
      if ((jsonMap['sections'] as List?)?.isEmpty ?? true) {
        jsonMap['sections'] = [
          {
            'heading': cleanTopic,
            'content': rawText.trim().isEmpty ? 'No content returned from AI.' : rawText.trim(),
          }
        ];
      }
      jsonMap['id'] ??= DateTime.now().millisecondsSinceEpoch.toString();
      jsonMap['document_id'] = documentId;
      jsonMap['document_name'] = documentName;
      jsonMap['topic'] = cleanTopic;
      jsonMap['style'] = style.apiValue;
      return LearningStory.fromJson(jsonMap);
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Failed to generate story.'));
    } catch (e) {
      throw Exception('Failed to generate story: $e');
    }
  }

  /// Asks a follow-up question grounded in the generated story and source document.
  Future<StoryFollowUp> askFollowUp({
    required LearningStory story,
    required String question,
  }) async {
    final prompt = '''
Based strictly on the document "${story.documentName}" and this story titled "${story.title}":
${story.toSpeakableText()}

Answer the user's follow-up question: "$question"

Return ONLY valid JSON (no markdown fences):
{
  "answer": "Clear, accurate answer",
  "page_references": [1]
}
''';

    try {
      final rawText = await _askDocument(
        documentId: story.documentId,
        title: 'Story Q&A: ${story.topic}',
        prompt: prompt,
      );
      final jsonMap = _extractJsonMap(rawText);
      jsonMap['question'] = question.trim();
      return StoryFollowUp.fromJson(jsonMap);
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Failed to answer follow-up question.'));
    } catch (e) {
      throw Exception('Failed to answer follow-up question: $e');
    }
  }

  /// Generates a multiple-choice quiz based on the story.
  Future<List<StoryQuizQuestion>> generateQuiz({
    required LearningStory story,
  }) async {
    final prompt = '''
Based strictly on this story titled "${story.title}" from "${story.documentName}":
${story.toSpeakableText()}

Create 4 multiple-choice quiz questions to test understanding.
Return ONLY valid JSON (no markdown fences):
{
  "questions": [
    {
      "question": "Question text?",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correct_answer": "Option A",
      "explanation": "Brief explanation"
    }
  ]
}
''';

    try {
      final rawText = await _askDocument(
        documentId: story.documentId,
        title: 'Story Quiz: ${story.topic}',
        prompt: prompt,
      );
      final jsonMap = _extractJsonMap(rawText);
      final rawQuestions = jsonMap['questions'];
      if (rawQuestions is! List) return [];
      return rawQuestions
          .whereType<Map>()
          .map((q) => StoryQuizQuestion.fromJson(Map<String, dynamic>.from(q)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_extractError(e, 'Failed to generate quiz from story.'));
    } catch (e) {
      throw Exception('Failed to generate quiz: $e');
    }
  }

  /// Sends a prompt through the existing `/chats` + `/chats/{id}/messages` backend.
  Future<String> _askDocument({
    required String documentId,
    required String title,
    required String prompt,
  }) async {
    final chat = await createChat(title, [documentId]);
    final chatId = (chat['id'] ?? chat['chat_id']).toString();
    final res = await sendChatMessage(
      chatId,
      prompt,
      [documentId],
      mode: ChatMode.document,
    );
    final assistantMsg = res['assistant_message'];
    if (assistantMsg is Map && assistantMsg['content'] != null) {
      return assistantMsg['content'].toString();
    }
    return (res['answer'] ?? res['content'] ?? res['message'] ?? res['response'] ?? '').toString();
  }

  Map<String, dynamic> _extractJsonMap(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw Exception('AI response was not in valid JSON format.');
    }
    final slice = cleaned.substring(start, end + 1);
    return Map<String, dynamic>.from(jsonDecode(slice) as Map);
  }

  /// Loads all saved stories from local storage.
  Future<List<LearningStory>> loadSavedStories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSavedStoriesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((item) => LearningStory.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Saves or updates a story in local storage.
  Future<void> saveStory(LearningStory story) async {
    final stories = await loadSavedStories();
    final index = stories.indexWhere((s) => s.id == story.id);
    if (index >= 0) {
      stories[index] = story;
    } else {
      stories.insert(0, story);
    }
    await _persistStories(stories);
  }

  /// Updates reading progress for a saved story if it exists locally.
  Future<void> updateReadingProgress(String storyId, double progress) async {
    final stories = await loadSavedStories();
    final index = stories.indexWhere((s) => s.id == storyId);
    if (index < 0) return;
    stories[index] = stories[index].copyWith(readingProgress: progress.clamp(0.0, 1.0));
    await _persistStories(stories);
  }

  /// Deletes a saved story by ID.
  Future<void> deleteSavedStory(String storyId) async {
    final stories = await loadSavedStories();
    stories.removeWhere((s) => s.id == storyId);
    await _persistStories(stories);
  }

  Future<void> _persistStories(List<LearningStory> stories) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(stories.map((s) => s.toJson()).toList());
    await prefs.setString(_kSavedStoriesKey, encoded);
  }

  String _extractError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      return data['detail'].toString();
    }
    if (e.message != null && e.message!.isNotEmpty) {
      return '$fallback (${e.message})';
    }
    return fallback;
  }
}
