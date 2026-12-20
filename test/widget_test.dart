import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:docmind_ai/api.dart';
import 'package:docmind_ai/main.dart';

void main() {
  testWidgets('DocuMindApp renders on phone and wide sizes without overflow', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentsProvider.overrideWith((ref) async => []),
          ],
          child: const DocuMindApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('DocuMind AI'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
    }
  });
}
