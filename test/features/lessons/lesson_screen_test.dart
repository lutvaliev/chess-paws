import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/lessons/widgets/progress_paws.dart';
import 'package:chess_paws/features/map/map_guide.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/map/widgets/map_stone.dart';
import 'package:chess_paws/features/map/widgets/map_uhu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

/// Widget tests of the lesson screen with the real content of `board_t1`
/// (toddler): intro → watch → 3 tap tasks → reward (docs/ux/lesson.md).
/// FakeVoice "speaks" every key for 1 s.
void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> advance(WidgetTester tester, Duration d) async {
    const step = Duration(milliseconds: 100);
    var left = d;
    while (left > Duration.zero) {
      final s = left < step ? left : step;
      await tester.pump(s);
      left -= s;
    }
  }

  Future<void> seconds(WidgetTester tester, double s) =>
      advance(tester, Duration(milliseconds: (s * 1000).round()));

  Future<void> openLesson(
    WidgetTester tester,
    String id, {
    AgeMode mode = AgeMode.toddler,
    bool audible = true,
  }) async {
    feedback = TestFeedback(voice: FakeVoice(audible: audible));
    usePhoneScreen(tester);
    container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('en'));
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, mode);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await seconds(tester, 1);
    container.read(routerProvider).go(AppRoutes.lesson(id));
    await seconds(tester, 0.5);
    expect(find.byType(LessonScreen), findsOneWidget);
  }

  Finder inLesson(Finder f) =>
      find.descendant(of: find.byType(LessonScreen), matching: f);

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(
      tester.getCenter(inLesson(find.byKey(ValueKey('sem-$name')))),
    );
    await tester.pump();
  }

  ProgressPaws paws(WidgetTester tester) =>
      tester.widget<ProgressPaws>(inLesson(find.byType(ProgressPaws)));

  ChessBoard board(WidgetTester tester) =>
      tester.widget<ChessBoard>(inLesson(find.byType(ChessBoard)).last);

  /// Pumps until Uhu is quiet (the instruction ended; the toddler board
  /// is open and the idle timers start now).
  Future<void> waitInstruction(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 200 && feedback.voice.isSpeaking; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
  }

  /// After a task's success: praise + 1.2 s hold, then the next
  /// instruction ends.
  Future<void> nextTask(WidgetTester tester) async {
    await seconds(tester, 1.3);
    await waitInstruction(tester);
  }

  /// Intro (2 lines) → Play → watch demo (2 lines + 0.8 s + "your turn").
  Future<void> playThroughIntroAndDemo(WidgetTester tester) async {
    expect(
      inLesson(find.byKey(const ValueKey('lesson-play'))),
      findsNothing,
      reason: 'toddler, first play: Play waits for the intro',
    );
    await seconds(tester, 2.2);
    final play = inLesson(find.byKey(const ValueKey('lesson-play')));
    expect(play, findsOneWidget);
    await tester.tap(play);
    await tester.pump();
    expect(feedback.sfx.played, contains(Sfx.lessonPlay));
    // Demo: two narrated steps, auto-advance, "Now it's your turn!".
    await seconds(tester, 2.9);
    await waitInstruction(tester);
    expect(feedback.voice.keys, contains('uhu.common.watch.your_turn'));
  }

  testWidgets('complete a toddler lesson → reward → saved → next unlocked', (
    tester,
  ) async {
    await openLesson(tester, 'board_t1');
    await playThroughIntroAndDemo(tester);

    // Task 2: find the carrot.
    await waitInstruction(tester);
    expect(feedback.voice.keys.last, 'uhu.lesson.board.t1.find_carrot');
    expect(board(tester).enabled, isTrue);
    await tapSquare(tester, 'c3');
    expect(feedback.sfx.played, contains(Sfx.lessonTaskDone));
    await nextTask(tester);

    // Task 3: find the Bunny. Paws: the demo and task 2 are stamped.
    expect(paws(tester).done, 2);
    expect(paws(tester).current, 2);
    await tapSquare(tester, 'a1');
    expect(paws(tester).done, 3, reason: 'stamped on success, not later');
    await nextTask(tester);

    // Task 4: all three carrots.
    for (final s in ['a3', 'b1', 'c2']) {
      await tapSquare(tester, s);
    }
    await seconds(tester, 1.3);

    // Reward: saved on open, before any animation (lesson.md §2).
    await tester.pump();
    await tester.pump();
    // The reward has its own buttons: no Home, no progress paws on top.
    expect(inLesson(find.byType(ProgressPaws)), findsNothing);
    expect(inLesson(find.byTooltip('Home')), findsNothing);
    expect(inLesson(find.byTooltip('Listen again')), findsOneWidget);
    final progress = await tester.runAsync(
      () => container.read(progressRepositoryProvider).load(kDefaultProfileId),
    );
    expect(progress?['board_t1']?.bestStars, 3, reason: 'toddler: always 3');

    await seconds(tester, 2.5);
    expect(
      feedback.sfx.played.where(
        (s) =>
            s == Sfx.lessonStar1 ||
            s == Sfx.lessonStar2 ||
            s == Sfx.lessonStar3,
      ),
      hasLength(3),
    );
    expect(feedback.voice.keys, contains('uhu.common.lesson.stars'));
    expect(feedback.voice.keys, contains('uhu.lesson.board.t1.outro'));
    final next = inLesson(find.byKey(const ValueKey('reward-next')));
    expect(next, findsOneWidget, reason: 'board_t2 is in the same chapter');
    expect(tester.getSize(next).width, greaterThanOrEqualTo(96));
    final map = inLesson(find.byKey(const ValueKey('reward-map')));
    expect(tester.getSize(map).width, greaterThanOrEqualTo(64));

    // Next → the next lesson's intro. (Drift notifies its watchers in
    // real time; the app sees the new progress before the tap.)
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.tap(next);
    await seconds(tester, 1);
    expect(
      container
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .toString(),
      AppRoutes.lesson('board_t2'),
    );
    expect(inLesson(find.byKey(const ValueKey('lesson-hero'))), findsWidgets);

    // Home → the map, nothing saved for the half-done board_t2.
    await tester.tap(find.byTooltip('Home').last);
    await seconds(tester, 1);
    expect(find.byType(LessonScreen), findsNothing);
    expect(find.byType(MapScreen), findsOneWidget);
    final after = await tester.runAsync(
      () => container.read(progressRepositoryProvider).load(kDefaultProfileId),
    );
    expect(after?.containsKey('board_t2'), isFalse);

    // The map shows the stars and board_t2 as the bouncing (current) stone.
    // Drift notifies its watchers on real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await seconds(tester, 1);
    final lessonMap = container
        .read(lessonMapProvider(AgeMode.toddler))
        .requireValue;
    expect(lessonMap.node('board_t1')?.status, LessonStatus.completed);
    expect(lessonMap.currentLessonId, 'board_t2');
    expect(find.bySemanticsLabel('Lesson 1, 3 stars'), findsOneWidget);
    expect(find.bySemanticsLabel('Lesson 2, play now'), findsOneWidget);
  });

  testWidgets('mistakes: 1st → hint line, 2nd → glow + glow line', (
    tester,
  ) async {
    await openLesson(tester, 'board_t1');
    await playThroughIntroAndDemo(tester);
    await waitInstruction(tester);

    await tapSquare(tester, 'a1');
    expect(feedback.voice.keys.last, 'uhu.lesson.board.t1.find_carrot_hint');
    expect(board(tester).glowSquares, isEmpty);
    await seconds(tester, 1.1);

    await tapSquare(tester, 'b2');
    expect(feedback.voice.keys.last, 'uhu.common.hint.glow');
    expect(board(tester).glowSquares.map((s) => s.name), ['c3']);

    // A correct tap still solves it; the lesson goes on.
    await seconds(tester, 1.1);
    await tapSquare(tester, 'c3');
    expect(feedback.sfx.played, contains(Sfx.lessonTaskDone));
    await seconds(tester, 1.3);
  });

  testWidgets('idle help (D-018): replay at 12 s, glow 20 s later, silence', (
    tester,
  ) async {
    await openLesson(tester, 'board_t1');
    await playThroughIntroAndDemo(tester);
    await waitInstruction(tester);
    const instruction = 'uhu.lesson.board.t1.find_carrot';
    int count(String key) => feedback.voice.keys.where((k) => k == key).length;
    expect(count(instruction), 1);

    await seconds(tester, 11.8);
    expect(count(instruction), 1, reason: 'not before 12 s');
    await seconds(tester, 0.4);
    expect(count(instruction), 2, reason: 'replayed after 12 s idle');
    final replay = feedback.voice.said.last;
    expect(replay.remember, isFalse, reason: 'idle replay is not Repeat');

    // The replay lasts 1 s; the glow comes 20 s after it ends.
    await waitInstruction(tester);
    await seconds(tester, 19.8);
    expect(board(tester).glowSquares, isEmpty);
    expect(feedback.voice.keys, isNot(contains('uhu.common.hint.glow')));
    await seconds(tester, 0.4);
    expect(board(tester).glowSquares.map((s) => s.name), ['c3']);
    expect(feedback.voice.keys.last, 'uhu.common.hint.glow');

    // Then silence: nothing more, however long the child waits.
    final said = feedback.voice.said.length;
    await seconds(tester, 60);
    expect(feedback.voice.said.length, said);

    // A touch wakes Uhu and restarts the idle timers.
    await tapSquare(tester, 'b2');
    await waitInstruction(tester);
    await seconds(tester, 12.2);
    expect(count(instruction), 3);
  });

  testWidgets('Repeat replays the current instruction', (tester) async {
    await openLesson(tester, 'board_t1');
    await playThroughIntroAndDemo(tester);
    await waitInstruction(tester);
    await tester.tap(find.byTooltip('Listen again').last);
    await tester.pump();
    expect(feedback.voice.repeats, 1);
    expect(feedback.voice.keys.last, 'uhu.lesson.board.t1.find_carrot');
    await seconds(tester, 1.1);
  });

  testWidgets('toddler mode shows no text; targets ≥ 64 pt', (tester) async {
    await openLesson(tester, 'board_t1');
    expect(inLesson(find.byType(Text)), findsNothing, reason: 'intro');
    await seconds(tester, 2.2);
    final play = inLesson(find.byKey(const ValueKey('lesson-play')));
    expect(tester.getSize(play).width, greaterThanOrEqualTo(96));
    for (final b in tester.widgetList<IconButton>(
      inLesson(find.byType(IconButton)),
    )) {
      expect(b.style?.fixedSize?.resolve({})?.width, greaterThanOrEqualTo(64));
    }
    await tester.tap(play);
    await tester.pump();
    await seconds(tester, 2.9);
    await waitInstruction(tester);
    await waitInstruction(tester);
    expect(inLesson(find.byType(Text)), findsNothing, reason: 'task');

    await tapSquare(tester, 'c3');
    await nextTask(tester);
    await tapSquare(tester, 'a1');
    await nextTask(tester);
    for (final s in ['a3', 'b1', 'c2']) {
      await tapSquare(tester, s);
    }
    await seconds(tester, 1.3 + 2.5);
    expect(inLesson(find.byKey(const ValueKey('reward-map'))), findsOneWidget);
    expect(inLesson(find.byType(Text)), findsNothing, reason: 'reward');
  });

  testWidgets('junior reward shows its title; reduced motion still works', (
    tester,
  ) async {
    useReducedMotion(tester);
    await openLesson(tester, 'board_t1', mode: AgeMode.junior);
    // A toddler lesson played in junior mode (debug switch) is allowed;
    // juniors see Play at once and may skip the intro.
    expect(inLesson(find.byKey(const ValueKey('lesson-play'))), findsOneWidget);
    await tester.tap(inLesson(find.byKey(const ValueKey('lesson-play'))));
    await tester.pump();
    await seconds(tester, 2.9);
    await waitInstruction(tester);
    await waitInstruction(tester);
    await tapSquare(tester, 'c3');
    await nextTask(tester);
    await tapSquare(tester, 'a1');
    await nextTask(tester);
    for (final s in ['a3', 'b1', 'c2']) {
      await tapSquare(tester, s);
    }
    await seconds(tester, 1.3 + 2);
    expect(inLesson(find.text('Lesson complete!')), findsOneWidget);
    await tester.tap(inLesson(find.byKey(const ValueKey('reward-map'))));
    await seconds(tester, 1);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(LessonScreen), findsNothing);
  });

  testWidgets('no voice, toddler: pictogram bubble, never text', (
    tester,
  ) async {
    await openLesson(tester, 'board_t1', audible: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      inLesson(find.byKey(const ValueKey('bubble-pictogram'))),
      findsOneWidget,
    );
    expect(inLesson(find.byKey(const ValueKey('bubble-text'))), findsNothing);
    expect(inLesson(find.byType(Text)), findsNothing);
    // Repeat still works without a voice.
    await tester.tap(find.byTooltip('Listen again').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(feedback.voice.repeats, 1);
    expect(
      inLesson(find.byKey(const ValueKey('bubble-pictogram'))),
      findsOneWidget,
    );
    await seconds(tester, 3);
  });

  testWidgets('no voice, junior: the bubble shows the line text too', (
    tester,
  ) async {
    await openLesson(
      tester,
      'board_t1',
      mode: AgeMode.junior,
      audible: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      inLesson(find.byKey(const ValueKey('bubble-pictogram'))),
      findsOneWidget,
    );
    expect(inLesson(find.byKey(const ValueKey('bubble-text'))), findsOneWidget);
    await seconds(tester, 3);
  });

  testWidgets('back on the map after a lesson: stars pop, Uhu hops, "next"', (
    tester,
  ) async {
    await openLesson(tester, 'board_t1');
    await playThroughIntroAndDemo(tester);
    await waitInstruction(tester);
    await tapSquare(tester, 'c3');
    await nextTask(tester);
    await tapSquare(tester, 'a1');
    await nextTask(tester);
    for (final s in ['a3', 'b1', 'c2']) {
      await tapSquare(tester, s);
    }
    await seconds(tester, 1.3 + 2.5);
    await tester.tap(inLesson(find.byKey(const ValueKey('reward-map'))));
    // Let Drift notify the map's (resumed) providers in real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await seconds(tester, 0.4);

    final stone = tester.widget<MapStone>(
      find.byKey(const ValueKey('stone-board_t1')),
    );
    expect(stone.popStars, isTrue, reason: 'the played stone pops its stars');
    expect(stone.node.stars, 3);

    await seconds(tester, 2.5);
    expect(find.byType(LessonScreen), findsNothing);
    expect(feedback.voice.keys.last, MapVoiceKeys.next);
    expect(feedback.voice.keys, isNot(contains(MapVoiceKeys.greetingBack)));
    expect(feedback.sfx.played, contains(Sfx.mapHop));

    // Uhu sits by the new current stone (bottom-aligned with it).
    final uhu = tester.getRect(find.byType(MapUhu));
    final next = tester.getRect(find.byKey(const ValueKey('stone-board_t2')));
    final played = tester.getRect(
      find.byKey(const ValueKey('stone-board_t1')),
    );
    expect(
      (uhu.bottom - next.bottom).abs(),
      lessThan((uhu.bottom - played.bottom).abs()),
    );
    expect(find.bySemanticsLabel('Lesson 2, play now'), findsOneWidget);
  });
}
