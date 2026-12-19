import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/status_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_scene.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_voice.dart';
import '../helpers/fakes.dart';

/// Answers with the given moves in order, then never again.
class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async => replies.isEmpty
      ? await Future<Move>.delayed(const Duration(days: 1))
      : Move.fromUci(replies.removeAt(0));
}

List<Override> scripted(List<String> replies) => [
  entitlementServiceProvider.overrideWithValue(
    const EntitlementService(),
  ),
  opponentFactoryProvider.overrideWithValue((_) => _Scripted([...replies])),
];

/// The daily limit meets the child's screens (docs/ux/parent_zone.md §9-10).
void main() {
  late AppHarness app;

  const limit = 15;
  const reached = limit * 60 + 1;

  Future<void> boot(
    WidgetTester tester, {
    AgeMode mode = AgeMode.junior,
    int playedSeconds = 0,
    bool reduced = true,
    Map<String, int> done = const {},
    List<Override> overrides = const [],
  }) async {
    app = AppHarness(
      tester,
      feedback: TestFeedback(
        voice: FakeVoice(lineDuration: const Duration(milliseconds: 300)),
      ),
    );
    await app.boot(
      mode: mode,
      reduced: reduced,
      limit: limit,
      playedSeconds: playedSeconds,
      done: done,
      overrides: overrides,
    );
  }

  List<String> said() => app.feedback.voice.keys;

  /// Pumps frame by frame until bedtime is there; the map must not be seen.
  Future<void> expectBedtimeWithoutMap(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(MapScreen), findsNothing);
    }
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(app.path, AppRoutes.bedtime);
  }

  ChessBoard board(WidgetTester tester) =>
      tester.widget<ChessBoard>(find.byType(ChessBoard));

  Future<void> move(WidgetTester tester, String uci) async {
    board(tester).onMove!(Move.fromUci(uci));
    await app.advance(1.6);
  }

  group('menus', () {
    for (final route in [
      AppRoutes.map,
      AppRoutes.minigames,
      AppRoutes.play,
      AppRoutes.album,
      AppRoutes.wardrobe,
      AppRoutes.sticker('bunny'),
      AppRoutes.daily,
    ]) {
      testWidgets('$route closes at the limit', (tester) async {
        await boot(tester, playedSeconds: 14 * 60);
        await app.go(route);
        expect(app.path, isNot(AppRoutes.bedtime));
        await app.play(minutes: 1);
        await app.advance(1);
        expect(find.byType(BedtimeScreen), findsOneWidget);
        expect(said().last, BedtimeScreen.sleepyKey);
      });
    }

    testWidgets('not while a finger is down', (tester) async {
      await boot(tester, playedSeconds: 14 * 60);
      final finger = await tester.startGesture(const Offset(180, 300));
      await app.play(minutes: 2);
      expect(find.byType(BedtimeScreen), findsNothing);
      await finger.up();
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
    });

    testWidgets('every child route leads to bedtime', (tester) async {
      await boot(tester, playedSeconds: reached);
      for (final route in [
        AppRoutes.map,
        AppRoutes.lesson('board_j1'),
        AppRoutes.minigame('x'),
        AppRoutes.playAgainst('hedgehog'),
        AppRoutes.dailyPlay,
        AppRoutes.album,
      ]) {
        await app.go(route);
        expect(app.path, AppRoutes.bedtime, reason: route);
      }
    });

    testWidgets('without a limit /bedtime is the map', (tester) async {
      await boot(tester);
      await app.go(AppRoutes.bedtime);
      expect(app.path, AppRoutes.map);
    });
  });

  group('cold start', () {
    testWidgets('bedtime first, the map is not seen', (tester) async {
      final app = AppHarness(tester);
      await app.boot(
        limit: limit,
        overrides: [
          bootSettingsProvider.overrideWithValue(
            const StoredSettings(onboarded: true, dailyLimitMinutes: limit),
          ),
          bootUsageProvider.overrideWithValue(
            const DayUsage(day: '2026-12-18', secondsUsed: reached),
          ),
        ],
        playedSeconds: reached,
      );
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(find.byType(MapScreen, skipOffstage: false), findsNothing);
    });
  });

  group('bedtime screen', () {
    testWidgets('3-5: no letter, big targets, picture instead of voice', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: reached);
      app.feedback.voice.audible = false;
      expect(visibleText(tester), isEmpty);
      for (final button in tester.widgetList<IconButton>(
        find.byType(IconButton),
      )) {
        final size = tester.getSize(find.byWidget(button));
        expect(size.shortestSide, greaterThanOrEqualTo(64));
      }
      expect(
        tester.getSize(find.byKey(const ValueKey('bedtime-uhu'))).shortestSide,
        greaterThanOrEqualTo(64),
      );
      expect(find.byTooltip('Home'), findsNothing);
      expect(
        find.bySemanticsLabel(
          'The forest is resting. Uhu and the animals are asleep.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('says its line once, the ear repeats it', (tester) async {
      await boot(tester, playedSeconds: reached);
      await app.advance(40);
      expect(said().where((k) => k.startsWith('uhu.bedtime')), [
        BedtimeScreen.sleepyKey,
      ]);
      await tester.tap(find.byTooltip('Listen again'));
      await app.advance(1);
      expect(said().last, BedtimeScreen.sleepyKey);
      expect(
        said().where((k) => k == BedtimeScreen.sleepyKey),
        hasLength(2),
      );
    });

    testWidgets('hidden and opened again: the line once more', (tester) async {
      await boot(tester, playedSeconds: reached);
      app.feedback.voice.said.clear();
      await app.hideAndReturn();
      await app.advance(2);
      expect(said(), [BedtimeScreen.sleepyKey]);
    });

    testWidgets('a new day while it is open: the next touch opens the map', (
      tester,
    ) async {
      await boot(tester, playedSeconds: reached);
      app.now = DateTime(2026, 12, 19, 0, 1);
      app.feedback.voice.said.clear();
      await app.advance(40);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(said(), isEmpty);
      await tester.tapAt(const Offset(180, 400));
      await app.advance(1.5);
      expect(app.path, AppRoutes.map);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(said(), isNotEmpty);
    });

    testWidgets('a new day while it is hidden: the map at once', (
      tester,
    ) async {
      await boot(tester, playedSeconds: reached);
      app.feedback.voice.said.clear();
      await app.hideAndReturn(
        () async => app.now = DateTime(2026, 12, 19, 8),
      );
      await app.advance(1.5);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.byType(BedtimeScreen), findsNothing);
      expect(said(), isNot(contains(BedtimeScreen.sleepyKey)));
    });

    testWidgets('its gate leads back to it, silently; more time to the map', (
      tester,
    ) async {
      await boot(tester, playedSeconds: 23 * 60);
      app.feedback.voice.said.clear();
      await app.tap('bedtime-grown-ups');
      expect(app.path, AppRoutes.grownUps);
      await tester.tap(find.byTooltip('Back to the map'));
      await expectBedtimeWithoutMap(tester);
      expect(said(), ['uhu.gate.grown_up']);

      await app.openZone();
      expect(find.byKey(const ValueKey('today-card')), findsOneWidget);
      await app.tap('time-add');
      expect(find.text('15 minutes left today'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to the map'));
      await app.advance(1);
      expect(find.byType(MapScreen), findsOneWidget);
      await app.play(minutes: 14);
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.play(minutes: 1);
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
    });

    testWidgets('6-10: the nickname is shown and never spoken', (tester) async {
      final app = AppHarness(tester);
      await app.boot(limit: limit, playedSeconds: reached, nickname: 'Nika');
      expect(find.text('See you soon, Nika!'), findsOneWidget);
      expect(
        app.feedback.voice.keys.where((k) => k.contains('Nika')),
        isEmpty,
      );
    });
  });

  group('lesson', () {
    Future<void> solve(WidgetTester tester, String square) async {
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('sem-$square')).last),
      );
      await tester.pump();
    }

    Future<void> begin(WidgetTester tester) async {
      await app.go(AppRoutes.lesson('board_t1'));
      await app.advance(2);
      await tester.tap(find.byKey(const ValueKey('lesson-play')));
      await app.advance(4.5);
    }

    Future<void> finish(WidgetTester tester) async {
      await solve(tester, 'c3');
      await app.advance(2.5);
      await solve(tester, 'a1');
      await app.advance(2.5);
      for (final s in ['a3', 'b1', 'c2']) {
        await solve(tester, s);
      }
      await app.advance(5);
    }

    testWidgets('goes on past the limit; the reward has only the house', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: 14 * 60);
      await begin(tester);
      await app.play(minutes: 2);
      expect(find.byType(BedtimeScreen), findsNothing);
      await finish(tester);
      expect(find.byKey(const ValueKey('reward-map')), findsOneWidget);
      expect(find.byKey(const ValueKey('reward-replay')), findsNothing);
      expect(
        tester
            .widget<RoundButton>(find.byKey(const ValueKey('reward-map')))
            .fill,
        ForestPalette.playGreen,
        reason: 'the main button',
      );
      expect(find.byKey(const ValueKey('reward-next')), findsNothing);
      await app.advance(15);
      expect(
        said().where((k) => k.startsWith('uhu.common.lesson.')),
        everyElement(isNot(anyOf(contains('choose'), contains('again')))),
      );
      expect(said(), isNot(contains('uhu.common.lesson.to_map')));
      await tester.tap(find.byKey(const ValueKey('reward-map')));
      await expectBedtimeWithoutMap(tester);
      expect(said().last, BedtimeScreen.sleepyKey);
    });

    for (final button in ['reward-replay', 'reward-next']) {
      testWidgets('limit after the buttons: $button leads to bedtime', (
        tester,
      ) async {
        await boot(tester, mode: AgeMode.toddler, playedSeconds: 13 * 60);
        await begin(tester);
        await finish(tester);
        await app.play(minutes: 2);
        await tester.tap(find.byKey(ValueKey(button)));
        await expectBedtimeWithoutMap(tester);
      });
    }

    testWidgets('house and back during the lesson lead to bedtime', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: 14 * 60);
      await begin(tester);
      await app.play(minutes: 2);
      await tester.binding.handlePopRoute();
      await expectBedtimeWithoutMap(tester);
    });

    testWidgets('minute 9: ends between two tasks', (tester) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: 14 * 60);
      await begin(tester);
      await app.play(minutes: 10);
      expect(find.byType(BedtimeScreen), findsNothing, reason: 'no idle end');
      await solve(tester, 'c3');
      await app.advance(0.5);
      expect(find.byType(BedtimeScreen), findsNothing, reason: 'praise first');
      await app.advance(2);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(said().last, BedtimeScreen.playedKey);
      expect(
        await app.container
            .read(progressRepositoryProvider)
            .load(kDefaultProfileId),
        isEmpty,
      );
    });

    testWidgets('minute 10: ends in any case, a drag is no mistake', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: 14 * 60);
      await begin(tester);
      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('sem-c3')).last),
      );
      app.feedback.sfx.played.clear();
      await app.play(minutes: 12);
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      await finger.up();
      await app.advance(1);
      expect(said().last, BedtimeScreen.playedKey);
      expect(find.byType(BedtimeScreen), findsOneWidget);
    });

    testWidgets('minute 10 right after the win: the reward first', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler, playedSeconds: 14 * 60);
      await begin(tester);
      await solve(tester, 'c3');
      await app.advance(2.5);
      await solve(tester, 'a1');
      await app.advance(2.5);
      for (final s in ['a3', 'b1', 'c2']) {
        await solve(tester, s);
      }
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.advance(4);
      expect(find.byKey(const ValueKey('reward-map')), findsOneWidget);
      await app.play(minutes: 12);
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(
        await app.container
            .read(progressRepositoryProvider)
            .load(kDefaultProfileId),
        hasLength(1),
      );
    });
  });

  group('daily quest', () {
    testWidgets('reached before the win: only the house', (tester) async {
      await boot(tester, playedSeconds: 14 * 60);
      await app.go(AppRoutes.dailyPlay);
      await app.play(minutes: 2);
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.winDaily();
      expect(find.byKey(const ValueKey('daily-map')), findsOneWidget);
      expect(find.byKey(const ValueKey('daily-replay')), findsNothing);
      expect(find.byKey(const ValueKey('daily-album')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('daily-map')));
      await expectBedtimeWithoutMap(tester);
    });

    for (final button in ['daily-map', 'daily-replay', 'daily-album']) {
      testWidgets('reached after the win: $button leads to bedtime', (
        tester,
      ) async {
        await boot(tester, playedSeconds: 14 * 60);
        await app.go(AppRoutes.dailyPlay);
        await app.winDaily();
        await app.play(minutes: 2);
        await tester.tap(find.byKey(ValueKey(button)));
        await expectBedtimeWithoutMap(tester);
      });
    }

    testWidgets('minute 9: ends after 3 quiet seconds, not before', (
      tester,
    ) async {
      await boot(tester, playedSeconds: 14 * 60);
      await app.go(AppRoutes.dailyPlay);
      await app.play(minutes: 9);
      await tester.pump(const Duration(seconds: 50));
      // Minute 24 has come; a touch every two seconds keeps it going.
      for (var i = 0; i < 6; i++) {
        await tester.tapAt(const Offset(10, 660));
        await app.advance(2);
        expect(find.byType(BedtimeScreen), findsNothing);
      }
      await app.advance(2);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(said().last, BedtimeScreen.playedKey);
    });
  });

  group('game against the computer', () {
    Future<void> begin(WidgetTester tester) =>
        app.go(AppRoutes.playAgainst('wolf'));

    Future<Game?> stored() => app.container
        .read(savedGamesRepositoryProvider)
        .load(kDefaultProfileId, 'wolf');

    testWidgets('minute 9: ends after the reply; the game is stored', (
      tester,
    ) async {
      await boot(
        tester,
        playedSeconds: 14 * 60,
        overrides: scripted(['e7e5']),
      );
      await begin(tester);
      // 3 quiet seconds would end it as well: the reply comes sooner.
      await app.play(minutes: 9);
      await tester.pump(const Duration(seconds: 56));
      board(tester).onMove!(Move.fromUci('e2e4'));
      await app.advance(0.5);
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.advance(5);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(said().last, BedtimeScreen.gameWaitsKey);
      expect((await stored())!.uciMoves, ['e2e4', 'e7e5']);
    });

    testWidgets('minute 10 while the opponent thinks: no reply any more', (
      tester,
    ) async {
      await boot(tester, playedSeconds: 14 * 60, overrides: scripted([]));
      await begin(tester);
      await move(tester, 'e2e4');
      await app.play(minutes: 10);
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.play(minutes: 1);
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect((await stored())!.uciMoves, ['e2e4']);
    });

    testWidgets('a held piece goes home and no move is made', (tester) async {
      await boot(tester, playedSeconds: 14 * 60, overrides: scripted([]));
      await begin(tester);
      final from = tester.getCenter(find.byKey(const ValueKey('sem-e2')).last);
      final to = tester.getCenter(find.byKey(const ValueKey('sem-e4')).last);
      final finger = await tester.startGesture(from);
      await finger.moveTo(Offset.lerp(from, to, 0.5)!);
      await finger.moveTo(to);
      await app.play(minutes: 10);
      expect(find.byType(BedtimeScreen), findsNothing);
      app.feedback.sfx.played.clear();
      bool open() => tester
          .widgetList<BoardInputGate>(find.byType(BoardInputGate))
          .every((gate) => gate.enabled);
      for (var i = 0; i < 700 && open(); i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(open(), isFalse);
      expect(find.byType(BedtimeScreen), findsNothing);
      await finger.up();
      await app.advance(1.5);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(await stored(), isNull);
      expect(said().last, BedtimeScreen.playedKey, reason: 'nothing to wait');
    });

    testWidgets('after the end only the house, and bedtime behind it', (
      tester,
    ) async {
      await boot(
        tester,
        playedSeconds: 14 * 60,
        overrides: scripted(['e7e5', 'b8c6', 'g8f6']),
      );
      await begin(tester);
      for (final m in ['e2e4', 'd1h5', 'f1c4']) {
        await move(tester, m);
      }
      await app.play(minutes: 2);
      await move(tester, 'h5f7');
      expect(find.byType(GameEndOverlay), findsOneWidget);
      expect(find.byTooltip('Start again').hitTestable(), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(GameEndOverlay),
          matching: find.byTooltip('Home'),
        ),
      );
      await expectBedtimeWithoutMap(tester);
      expect(await stored(), isNull);
    });

    testWidgets('a confirmed restart ends it, the question does not', (
      tester,
    ) async {
      await boot(
        tester,
        playedSeconds: 14 * 60,
        overrides: scripted(['e7e5']),
      );
      await begin(tester);
      await move(tester, 'e2e4');
      await app.play(minutes: 2);
      await tester.tap(find.byIcon(Icons.replay_rounded));
      await app.advance(0.3);
      expect(find.byType(BedtimeScreen), findsNothing);
      expect(await stored(), isNotNull);
      await tester.tap(find.byIcon(Icons.check_rounded));
      await expectBedtimeWithoutMap(tester);
      expect(await stored(), isNull);
    });
  });

  for (final mode in AgeMode.values) {
    testWidgets('mini-game reward with only the house, ${mode.name}', (
      tester,
    ) async {
      usePhoneScreen(tester);
      var left = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: TestFeedback().overrides,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MinigameReward(
                stars: 3,
                mode: mode,
                onHub: () => left++,
                onReplay: null,
                onRepeat: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byIcon(Icons.replay_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.home_rounded));
      expect(left, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  group('hidden, the timers stand still', () {
    testWidgets('3 quiet seconds', (tester) async {
      await boot(tester, playedSeconds: 14 * 60);
      await app.go(AppRoutes.dailyPlay);
      final finger = await tester.startGesture(const Offset(10, 660));
      await app.play(minutes: 10);
      await finger.up();
      await app.advance(1);
      await app.hideAndReturn(() => tester.pump(const Duration(minutes: 30)));
      expect(app.path, AppRoutes.dailyPlay);
      await app.advance(1.5);
      expect(app.path, AppRoutes.dailyPlay);
      await app.advance(1);
      expect(app.path, AppRoutes.bedtime);
    });

    testWidgets('a reward at the latest end', (tester) async {
      await boot(tester, playedSeconds: 14 * 60);
      await app.go(AppRoutes.dailyPlay);
      final finger = await tester.startGesture(const Offset(10, 660));
      await app.play(minutes: 10);
      await tester.pump(const Duration(seconds: 50));
      await finger.up();
      await app.winDaily();
      await app.hideAndReturn(() => tester.pump(const Duration(hours: 1)));
      expect(app.path, AppRoutes.dailyPlay);
      await app.advance(3);
      expect(find.byKey(const ValueKey('daily-map')), findsOneWidget);
      await app.advance(20);
      expect(app.path, AppRoutes.bedtime);
    });
  });

  for (final reduced in [true, false]) {
    testWidgets('a lesson left with the house does not cut the next line, '
        'reduced: $reduced', (tester) async {
      await boot(
        tester,
        mode: AgeMode.toddler,
        playedSeconds: 14 * 60,
        reduced: reduced,
      );
      await app.go(AppRoutes.lesson('board_t1'));
      await app.advance(2);
      await app.play(minutes: 2);
      await tester.tap(find.byTooltip('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(said().last, BedtimeScreen.sleepyKey);
      final stops = app.feedback.voice.stops;
      await app.advance(2);
      expect(app.feedback.voice.stops, stops);
    });
  }

  testWidgets('light status bar at bedtime, dark everywhere else', (
    tester,
  ) async {
    await boot(tester, playedSeconds: 14 * 60);
    expect(SystemChrome.latestStyle, StatusBar.onLight);
    await app.play(minutes: 2);
    await app.advance(1);
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(SystemChrome.latestStyle, StatusBar.onDark);
    await app.go(AppRoutes.grownUps);
    expect(SystemChrome.latestStyle, StatusBar.onLight);
  });

  test('asleep, nobody lies over another one or over the Zzz', () {
    for (final mode in AgeMode.values) {
      for (final screen in const [
        Size(320, 568),
        Size(375, 667),
        Size(402, 874),
        Size(820, 1180),
      ]) {
        for (final scene in [BedtimeScene.leastScene, 300.0, 700.0]) {
          final layout = BedtimeLayout(
            screen: screen,
            width: screen.width,
            scene: scene,
            mode: mode,
          );
          final all = [
            layout.frontRect,
            ...layout.otherRects,
            layout.zzzRect,
          ];
          for (final (i, a) in all.indexed) {
            expect(a.left >= 0 && a.right <= screen.width, isTrue);
            for (final b in all.skip(i + 1)) {
              expect(
                a.deflate(0.1).overlaps(b.deflate(0.1)),
                isFalse,
                reason: '$screen $scene: $a $b',
              );
            }
          }
          expect(layout.zzzRect.height, greaterThan(10));
        }
      }
    }
  });

  testWidgets('midnight during an activity: the map follows it', (
    tester,
  ) async {
    await boot(tester, playedSeconds: 14 * 60);
    await app.go(AppRoutes.dailyPlay);
    await app.play(minutes: 2);
    app.now = DateTime(2026, 12, 19, 0, 1);
    await app.play(minutes: 1);
    expect(
      app.container.read(screenTimeProvider).phase,
      ScreenTimePhase.open,
    );
    await tester.tap(find.byTooltip('Home'));
    await app.advance(1);
    expect(find.byType(MapScreen), findsOneWidget);
  });

  testWidgets('a finished activity leaves nothing behind', (tester) async {
    await boot(tester);
    final activities = app.container.read(playActivitiesProvider);
    await app.go(AppRoutes.dailyPlay);
    expect(activities.isRunning, isTrue);
    await app.go(AppRoutes.map);
    expect(activities.isRunning, isFalse);
  });
}
