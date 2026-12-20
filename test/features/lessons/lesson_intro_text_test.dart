// Uhu's longest lines in the real font: the intro bubble may grow, because
// there is no board yet, and no bubble ever breaks a word.
import 'dart:io';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';

void main() {
  setUpAll(loadRealFont);

  for (final lang in ['az', 'ru', 'en']) {
    testWidgets('a long intro stays readable on a phone ($lang)', (
      tester,
    ) async {
      final app = AppHarness(
        tester,
        feedback: TestFeedback(
          voice: FakeVoice(
            lineDuration: const Duration(seconds: 30),
            texts: voiceTexts(lang),
          ),
        ),
      );
      // Everything else is done, so the lesson is open.
      await app.boot(
        locale: Locale(lang),
        done: {
          for (final file in Directory('assets/content/lessons').listSync())
            file.uri.pathSegments.last.replaceAll('.json', ''): 3,
        }..remove('checkmate_j1'),
      );
      await app.go(AppRoutes.lesson('checkmate_j1'));
      final text = find.byKey(const ValueKey('bubble-text'));
      expect(
        tester.widget<Text>(text).data,
        voiceTexts(lang)['uhu.lesson.checkmate.j1.intro'],
      );
      expect(
        tester.widget<Text>(text).style!.fontSize,
        greaterThanOrEqualTo(16),
      );
      expect(textProblems(tester), isEmpty);
    });
  }

  test('a bubble font never breaks a word', () {
    const style = TextStyle(fontFamily: 'Nunito');
    const word = 'вернуться';
    final size = fitBubbleFont(
      word,
      TextScaler.noScaling,
      style: style,
      width: 70,
      height: 200,
      largest: 18,
    );
    expect(size, inInclusiveRange(bubbleMinFontSize, 17));
  });
}
