import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_voice.dart';
import '../helpers/fakes.dart';

/// Screen goldens that guard layering and clipping (Stage 3 fixes S1, S2):
/// the path must stay under the stones, stars and the glade sign; Uhu's
/// bubble must show a whole 3-line subtitle; the reward must render.
/// Text uses the test font (boxes); what matters is size and stacking.
void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> advance(WidgetTester tester, double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required AgeMode mode,
    Locale locale = const Locale('ru'),
    Map<String, int> done = const {},
    FakeVoice? voice,
  }) async {
    feedback = TestFeedback(voice: voice);
    usePhoneScreen(tester);
    useReducedMotion(tester);
    container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, mode);
    for (final MapEntry(key: id, value: stars) in done.entries) {
      await container
          .read(progressRepositoryProvider)
          .recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: id,
            stars: stars,
          );
    }
    // voice_lines.json is big: rootBundle decodes it on an isolate, which
    // needs real time (chapter titles on the signs come from it).
    await tester.runAsync(() => container.read(voiceLinesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await advance(tester, 1.5);
  }

  testWidgets('map: lesson 1 done, 2 current, 3 sleeping (junior, ru)', (
    tester,
  ) async {
    await pumpApp(tester, mode: AgeMode.junior, done: {'board_j1': 2});
    expect(find.bySemanticsLabel(RegExp('Урок 2')), findsWidgets);
    // Scroll down to the glade so its sign is in the picture too.
    await tester.drag(
      find.byKey(const ValueKey('map-list')),
      const Offset(0, -500),
    );
    await advance(tester, 0.5);
    expect(find.byKey(const ValueKey('glade-sign-text')), findsWidgets);
    await expectLater(
      find.byType(MapScreen),
      matchesGoldenFile('goldens/map_chapter1_junior.png'),
    );
  });

  testWidgets('map: toddler, lesson 1 done', (tester) async {
    await pumpApp(tester, mode: AgeMode.toddler, done: {'board_t1': 3});
    await expectLater(
      find.byType(MapScreen),
      matchesGoldenFile('goldens/map_chapter1_toddler.png'),
    );
  });

  testWidgets('lesson: a long Uhu line fits the bubble (3 lines)', (
    tester,
  ) async {
    const long =
        'Это доска. На ней светлые и тёмные клетки, как у '
        'шахматной доски в лесу. Найди светлую клетку!';
    await pumpApp(
      tester,
      mode: AgeMode.junior,
      voice: FakeVoice(
        lineDuration: const Duration(seconds: 30),
        texts: const {'uhu.lesson.board.j1.intro': long},
      ),
    );
    container.read(routerProvider).go(AppRoutes.lesson('board_j1'));
    await advance(tester, 1);
    final text = tester.widget<Text>(find.byKey(const ValueKey('bubble-text')));
    expect(text.data, long);
    await expectLater(
      find.byType(LessonScreen),
      matchesGoldenFile('goldens/lesson_long_bubble_junior.png'),
    );
  });

  Future<void> playBoardT1(WidgetTester tester) async {
    container.read(routerProvider).go(AppRoutes.lesson('board_t1'));
    await advance(tester, 0.5);
    await advance(tester, 2.5); // toddler: Play after the intro
    await tester.tap(find.byKey(const ValueKey('lesson-play')));
    await advance(tester, 5);
    Future<void> tap(String name) async {
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('sem-$name')).last),
      );
      await tester.pump();
    }

    await tap('c3');
    await advance(tester, 2.5);
    await tap('a1');
    await advance(tester, 2.5);
    for (final s in ['a3', 'b1', 'c2']) {
      await tap(s);
    }
  }

  testWidgets('reward: 3 stars, Map / Replay / Next (toddler)', (
    tester,
  ) async {
    // Played before: nothing new is earned, so only stars and buttons.
    await pumpApp(tester, mode: AgeMode.toddler, done: {'board_t1': 3});
    await playBoardT1(tester);
    await advance(tester, 4);
    expect(find.byKey(const ValueKey('reward-next')), findsOneWidget);
    await expectLater(
      find.byType(LessonScreen),
      matchesGoldenFile('goldens/reward_toddler.png'),
    );
  });

  testWidgets('reward: the first three stars bring a costume', (tester) async {
    await pumpApp(tester, mode: AgeMode.junior);
    await playBoardT1(tester);
    await advance(tester, 4);
    expect(find.byKey(const ValueKey('reward-card-0')), findsOneWidget);
    await expectLater(
      find.byType(LessonScreen),
      matchesGoldenFile('goldens/reward_new_junior.png'),
    );
  });

  testWidgets('reward: junior bubble keeps a side margin (V2)', (
    tester,
  ) async {
    // The longest real reward line (ru `uhu.common.lesson.stars`).
    const long = 'Посмотри на свои звёздочки! Теперь ты знаешь больше.';
    await pumpApp(
      tester,
      mode: AgeMode.junior,
      done: {'board_t1': 3},
      voice: FakeVoice(texts: const {'uhu.common.lesson.to_map': long}),
    );
    await playBoardT1(tester);
    // Wait for Uhu's "to the map" line in the reward bubble.
    for (var i = 0; i < 100; i++) {
      final text = find.byKey(const ValueKey('bubble-text'));
      if (text.evaluate().isNotEmpty &&
          tester.widget<Text>(text).data == long) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('reward-map')), findsOneWidget);
    final bubble = tester.getRect(find.byKey(const ValueKey('bubble-text')));
    expect(bubble.right, lessThanOrEqualTo(375 - 16));
    await expectLater(
      find.byType(LessonScreen),
      matchesGoldenFile('goldens/reward_junior.png'),
    );
  });
}
