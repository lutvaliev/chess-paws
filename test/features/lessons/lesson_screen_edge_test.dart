// QA edge cases for the lesson screen with real content (board_t1):
// text scale 2.0 (en / ru / az), small phone, landscape, tablet,
// reduced motion, app lifecycle in every phase, double taps on
// Play / Next / Replay / Map, az with no voice.
import 'dart:io';

import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  final voiceLines = VoiceLines.parse(
    File(VoiceLines.bundleKey).readAsStringSync(),
  );
  Map<String, String> textsIn(String lang) => {
    for (final k in voiceLines.keys) k: ?voiceLines.text(k, lang),
  };

  Future<void> seconds(WidgetTester tester, double s) async {
    const step = Duration(milliseconds: 100);
    var left = Duration(milliseconds: (s * 1000).round());
    while (left > Duration.zero) {
      final d = left < step ? left : step;
      await tester.pump(d);
      left -= d;
    }
  }

  Future<void> openLesson(
    WidgetTester tester,
    String id, {
    AgeMode mode = AgeMode.toddler,
    bool audible = true,
    String lang = 'en',
    double textScale = 1,
    Size screen = const Size(375, 667),
  }) async {
    feedback = TestFeedback(
      voice: FakeVoice(audible: audible, texts: textsIn(lang)),
    );
    usePhoneScreen(tester, size: screen);
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(Locale(lang));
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

  String route() => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .toString();

  bool boardOpen(WidgetTester tester, String name) {
    if (inLesson(find.byKey(ValueKey('sem-$name'))).evaluate().isEmpty) {
      return false;
    }
    final boards = inLesson(find.byType(ChessBoard)).evaluate();
    return boards.isNotEmpty &&
        (boards.last.widget as ChessBoard).enabled &&
        !feedback.voice.isSpeaking;
  }

  Future<void> tapSquare(WidgetTester tester, String name) async {
    for (var i = 0; i < 150 && !boardOpen(tester, name); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tapAt(
      tester.getCenter(inLesson(find.byKey(ValueKey('sem-$name')))),
    );
    await tester.pump();
  }

  Future<void> tapPlay(WidgetTester tester) async {
    final play = inLesson(find.byKey(const ValueKey('lesson-play')));
    for (var i = 0; i < 60 && play.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await seconds(tester, 0.4); // Play scales in (300 ms).
    await tester.tap(play);
    await tester.pump();
  }

  /// Tap solutions per task of the tap-only lessons used here.
  const solutions = {
    'board_t1': [
      ['c3'],
      ['a1'],
      ['a3', 'b1', 'c2'],
    ],
    'board_j1': [
      ['h1'],
      ['a1', 'h1', 'a8', 'h8'],
      ['c3', 'e5', 'b6'],
    ],
  };

  /// Play → demo → every tap task → reward with its buttons.
  Future<void> playLesson(WidgetTester tester, String id) async {
    await tapPlay(tester);
    for (final task in solutions[id]!) {
      for (final s in task) {
        await tapSquare(tester, s);
      }
      await seconds(tester, 1.3);
    }
    final map = inLesson(find.byKey(const ValueKey('reward-map')));
    for (var i = 0; i < 50 && map.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(map, findsOneWidget);
  }

  Future<void> playBoardT1(WidgetTester tester) =>
      playLesson(tester, 'board_t1');

  group('large text, small and rotated screens: no overflow', () {
    // BUG (IntroView): the hero is clamped to ≥ 48 pt but the Play block
    // needs 16 + play + 20 pt, so an intro zone lower than 180 pt
    // (toddler) / 156 pt (junior) overflows — a toddler phone in
    // landscape: 1 px at 667×375, 56 px at 568×320.
    const introOverflow =
        'BUG: IntroView overflows in landscape (hero min 48 pt + Play block '
        '> zone height), lib/features/lessons/widgets/intro_view.dart:38';
    // BUG (RewardView): in landscape at text scale 2.0 the reward column is
    // taller than the zone, so Map / Replay / Next sit below the fold
    // (scrollable only) — a child does not know to scroll.
    const rewardFold =
        'BUG: junior reward buttons below the fold in landscape at text '
        'scale 2.0, lib/features/lessons/widgets/reward_view.dart:130';
    for (final (lang, mode, scale, size, skip) in [
      ('en', AgeMode.junior, 2.0, const Size(375, 667), null),
      ('ru', AgeMode.junior, 2.0, const Size(375, 667), null),
      ('az', AgeMode.junior, 2.0, const Size(375, 667), null),
      ('az', AgeMode.junior, 2.0, const Size(320, 568), null),
      ('ru', AgeMode.toddler, 2.0, const Size(320, 568), null),
      ('en', AgeMode.junior, 1.0, const Size(667, 375), null), // landscape
      ('az', AgeMode.junior, 2.0, const Size(667, 375), rewardFold),
      ('en', AgeMode.toddler, 1.0, const Size(667, 375), introOverflow),
      ('en', AgeMode.toddler, 1.0, const Size(568, 320), introOverflow),
      ('az', AgeMode.junior, 2.0, const Size(1024, 768), null), // tablet
      ('ru', AgeMode.toddler, 2.0, const Size(1024, 768), null), // tablet
    ]) {
      testWidgets(
        '$lang ${mode.name} ×$scale ${size.width.toInt()}×'
        '${size.height.toInt()}: intro → tasks → reward',
        (tester) async {
          final id = mode == AgeMode.toddler ? 'board_t1' : 'board_j1';
          await openLesson(
            tester,
            id,
            mode: mode,
            lang: lang,
            textScale: scale,
            screen: size,
          );
          await playLesson(tester, id);
          expect(tester.takeException(), isNull);
          // Reward buttons stay big enough and fully on screen.
          final screen = Offset.zero & size;
          for (final key in ['reward-map', 'reward-replay', 'reward-next']) {
            final f = inLesson(find.byKey(ValueKey(key)));
            expect(f, findsOneWidget, reason: key);
            final r = tester.getRect(f);
            expect(r.width, greaterThanOrEqualTo(48), reason: key);
            if (mode == AgeMode.toddler) {
              expect(r.width, greaterThanOrEqualTo(64), reason: key);
            }
            expect(
              r.left >= screen.left &&
                  r.top >= screen.top &&
                  r.right <= screen.right &&
                  r.bottom <= screen.bottom,
              isTrue,
              reason: '$key at $r is off screen',
            );
          }
          if (mode == AgeMode.junior) {
            expect(inLesson(find.byType(Text)), findsWidgets);
          }
        },
        skip: skip != null,
      );
    }

    testWidgets('junior no-voice in az at ×2.0: subtitles in az, no overflow', (
      tester,
    ) async {
      await openLesson(
        tester,
        'board_j1',
        mode: AgeMode.junior,
        lang: 'az',
        audible: false,
        textScale: 2,
        screen: const Size(320, 568),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final text = inLesson(find.byKey(const ValueKey('bubble-text')));
      expect(text, findsOneWidget);
      expect(
        find.descendant(
          of: text,
          matching: find.textContaining(
            voiceLines.text('uhu.lesson.board.j1.intro', 'az')!.substring(0, 8),
            findRichText: true,
          ),
        ),
        findsWidgets,
        reason: 'the az line text is shown, not another language',
      );
      await playLesson(tester, 'board_j1');
      expect(tester.takeException(), isNull);
    });

    testWidgets('toddler no-voice in az: pictograms only, never text', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1', lang: 'az', audible: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        inLesson(find.byKey(const ValueKey('bubble-pictogram'))),
        findsOneWidget,
      );
      expect(inLesson(find.byType(Text)), findsNothing);
      await playBoardT1(tester);
      expect(inLesson(find.byType(Text)), findsNothing);
    });
  });

  testWidgets('reduced motion, toddler: reward buttons still appear, the '
      'stars are all shown', (tester) async {
    useReducedMotion(tester);
    await openLesson(tester, 'board_t1');
    await playBoardT1(tester);
    expect(
      feedback.sfx.played.where(
        (s) =>
            s == Sfx.lessonStar1 ||
            s == Sfx.lessonStar2 ||
            s == Sfx.lessonStar3,
      ),
      hasLength(3),
    );
    expect(feedback.sfx.played, contains(Sfx.lessonComplete));
    expect(inLesson(find.byKey(const ValueKey('reward-next'))), findsOneWidget);
  });

  group('app lifecycle', () {
    void background(WidgetTester tester) {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    }

    void foreground(WidgetTester tester) {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    testWidgets('intro: silence in background, Play + intro on resume', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await tester.pump(const Duration(milliseconds: 300));
      expect(inLesson(find.byKey(const ValueKey('lesson-play'))), findsNothing);
      final stops = feedback.voice.stops;
      background(tester);
      await tester.pump();
      expect(feedback.voice.stops, greaterThan(stops));
      expect(feedback.voice.isSpeaking, isFalse);
      final said = feedback.voice.said.length;
      await seconds(tester, 30);
      expect(feedback.voice.said, hasLength(said));
      foreground(tester);
      await seconds(tester, 0.6);
      expect(feedback.voice.repeats, 1);
      expect(
        inLesson(find.byKey(const ValueKey('lesson-play'))),
        findsOneWidget,
      );
      await seconds(tester, 3);
    });

    testWidgets('inactive alone (a system sheet) does not pause', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await tester.pump(const Duration(milliseconds: 300));
      final stops = feedback.voice.stops;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(feedback.voice.stops, stops);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await seconds(tester, 3);
      expect(feedback.voice.repeats, 0);
    });

    testWidgets('reward: no "play again?" while away; saved result stays', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await playBoardT1(tester);
      background(tester);
      await seconds(tester, 30);
      expect(feedback.voice.keys, isNot(contains('uhu.common.lesson.again')));
      foreground(tester);
      await seconds(tester, 0.6);
      expect(
        inLesson(find.byKey(const ValueKey('reward-map'))),
        findsOneWidget,
      );
      final progress = await tester.runAsync(
        () =>
            container.read(progressRepositoryProvider).load(kDefaultProfileId),
      );
      expect(progress?['board_t1']?.bestStars, 3);
      expect(progress?['board_t1']?.attempts, 1, reason: 'saved once');
      await seconds(tester, 5);
    });
  });

  group('double taps', () {
    testWidgets('Play double tap: one task start', (tester) async {
      await openLesson(tester, 'board_t1', mode: AgeMode.junior);
      await seconds(tester, 0.5);
      final at = tester.getCenter(
        inLesson(find.byKey(const ValueKey('lesson-play'))),
      );
      await tester.tapAt(at);
      await tester.tapAt(at);
      await tester.pump();
      await tester.tapAt(at);
      await tester.pump();
      final demoStarts = feedback.voice.keys
          .where((k) => k == 'uhu.lesson.board.t1.look_1')
          .length;
      expect(demoStarts, 1);
      await seconds(tester, 3);
    });

    testWidgets('Next double tap: lands once on the next lesson', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await playBoardT1(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      final at = tester.getCenter(
        inLesson(find.byKey(const ValueKey('reward-next'))),
      );
      await tester.tapAt(at);
      await tester.tapAt(at);
      await tester.pump();
      await tester.tapAt(at);
      await seconds(tester, 1);
      expect(route(), AppRoutes.lesson('board_t2'));
      expect(find.byType(LessonScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      final progress = await tester.runAsync(
        () =>
            container.read(progressRepositoryProvider).load(kDefaultProfileId),
      );
      expect(progress?['board_t1']?.attempts, 1);
      expect(progress?.containsKey('board_t2'), isFalse);
      await seconds(tester, 3);
    });

    testWidgets('Replay double tap: one fresh intro, result kept', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await playBoardT1(tester);
      final at = tester.getCenter(
        inLesson(find.byKey(const ValueKey('reward-replay'))),
      );
      await tester.tapAt(at);
      await tester.tapAt(at);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(inLesson(find.byKey(const ValueKey('reward-map'))), findsNothing);
      expect(
        inLesson(find.byKey(const ValueKey('lesson-play'))),
        findsOneWidget,
        reason: 'a replay shows Play at once (toddler)',
      );
      final progress = await tester.runAsync(
        () =>
            container.read(progressRepositoryProvider).load(kDefaultProfileId),
      );
      expect(progress?['board_t1']?.bestStars, 3);
      await seconds(tester, 3);
    });

    testWidgets(
      'Map and Next in the same frame: ends on one screen, no crash',
      (tester) async {
        await openLesson(tester, 'board_t1');
        await playBoardT1(tester);
        await tester.tap(inLesson(find.byKey(const ValueKey('reward-next'))));
        await tester.tap(inLesson(find.byKey(const ValueKey('reward-map'))));
        await seconds(tester, 1);
        expect(tester.takeException(), isNull);
        expect(
          find.byType(LessonScreen).evaluate().length +
              find.byType(MapScreen).evaluate().length,
          greaterThanOrEqualTo(1),
        );
        await seconds(tester, 3);
      },
    );

    testWidgets('Home spam mid-task: back on the map, nothing saved', (
      tester,
    ) async {
      await openLesson(tester, 'board_t1');
      await tapPlay(tester);
      await seconds(tester, 3);
      final at = tester.getCenter(find.byTooltip('Home').last);
      await tester.tapAt(at);
      await tester.tapAt(at);
      await seconds(tester, 1);
      expect(find.byType(LessonScreen), findsNothing);
      final progress = await tester.runAsync(
        () =>
            container.read(progressRepositoryProvider).load(kDefaultProfileId),
      );
      expect(progress, isEmpty);
      await seconds(tester, 3);
    });
  });

  group('deep links', () {
    testWidgets('a sleeping lesson shows "oops" + Map, never the board', (
      tester,
    ) async {
      await openLesson(tester, 'board_t3');
      await seconds(tester, 0.5);
      expect(
        inLesson(find.byKey(const ValueKey('lesson-error-map'))),
        findsOneWidget,
      );
      expect(inLesson(find.byKey(const ValueKey('lesson-play'))), findsNothing);
      expect(feedback.voice.keys, contains('uhu.common.oops_map'));
      await tester.tap(
        inLesson(find.byKey(const ValueKey('lesson-error-map'))),
      );
      await seconds(tester, 1);
      expect(find.byType(MapScreen), findsOneWidget);
    });
  });
}
