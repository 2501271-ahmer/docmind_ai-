import 'package:docmind_ai/models/chat_mode_models.dart';
import 'package:docmind_ai/services/voice_services.dart';
import 'package:docmind_ai/widgets/chat_mode_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AskQuestionRequest JSON contract', () {
    test('document mode + 1 doc', () {
      const req = AskQuestionRequest(
        question: 'Summarize',
        mode: ChatMode.document,
        documentIds: ['doc1'],
      );
      expect(req.toJson(), {
        'question': 'Summarize',
        'mode': 'document',
        'document_ids': ['doc1'],
        'search_library': false,
      });
    });

    test('anything mode, switch OFF', () {
      const req = AskQuestionRequest(
        question: 'Explain gravity',
        mode: ChatMode.anything,
      );
      expect(req.toJson(), {
        'question': 'Explain gravity',
        'mode': 'anything',
        'search_library': false,
      });
    });

    test('anything mode, switch ON', () {
      const req = AskQuestionRequest(
        question: 'What did my report say?',
        mode: ChatMode.anything,
        searchLibrary: true,
      );
      expect(req.toJson(), {
        'question': 'What did my report say?',
        'mode': 'anything',
        'search_library': true,
      });
    });
  });

  group('AskQuestionResponse parsing', () {
    test('handles missing citations & source_type', () {
      final res = AskQuestionResponse.fromJson({'answer': 'Hello'});
      expect(res.answer, 'Hello');
      expect(res.citations, isEmpty);
      expect(res.isFromDocuments, isFalse);
    });

    test('decides badge from citations when source_type omitted', () {
      final res = AskQuestionResponse.fromJson({
        'answer': 'Found it [1]',
        'citations': [
          {'n': 1, 'doc_name': 'a.pdf', 'location': 'Page 1', 'excerpt': 'x'}
        ],
      });
      expect(res.isFromDocuments, isTrue);
    });
  });

  group('Voice helpers', () {
    test('stripForSpeech removes citations and markdown', () {
      final cleaned =
          FlutterTtsService.stripForSpeech('**Hello** [1] #world [2]');
      expect(cleaned, 'Hello world');
    });
  });

  group('Widget tests', () {
    testWidgets('ChatModeToggle shows library switch only in Ask Anything',
        (tester) async {
      var mode = ChatMode.document;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => ChatModeToggle(
                mode: mode,
                searchLibrary: false,
                onModeChanged: (m) => setState(() => mode = m),
                onSearchLibraryChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Also search my library'), findsNothing);
      await tester.tap(find.text('Ask Anything'));
      await tester.pumpAndSettle();
      expect(find.text('Also search my library'), findsOneWidget);
    });
  });
}
