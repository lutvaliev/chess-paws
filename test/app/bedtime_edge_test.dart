import 'dart:async';

import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_voice.dart';
import '../helpers/fakes.dart';

/// Remembers how every line ended.
class _Voice extends FakeVoice {
  _Voice({super.lineDuration});

  final ended = <(String, VoiceOutcome)>[];

  @override
  Future<VoiceOutcome> say(
    List<String> keys, {
    VoiceLineKind kind = VoiceLineKind.instruction,
    bool remember = true,
  }) async {
    final outcome = await super.say(keys, kind: kind, remember: remember);
    ended.add((keys.first, outcome));
    return outcome;
  }
}

class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async => replies.isEmpty
      ? await Completer<Move>().future
      : Move.fromUci(replies.removeAt(0));
}

/// Every activity at every moment of docs/ux/parent_zone.md §10, with the
/// normal transitions (not "reduce motion").
void main() {
  late AppHarness app;
  late _Voice voice;

  Future<void> boot(
    WidgetTester tester, {
    AgeMode mode = AgeMode.junior,
    int minutes = 14,
    Duration line = const Duration(seconds: 2),
    List<String> replies = const [],
    List<Override> overrides = const [],
  }) async {
    voice = _Voice(lineDuration: line);
    app = AppHarness(tester, feedback: TestFeedback(voice: voice));
    await app.boot(
      mode: mode,
      reduced: false,
      limit: 15,
      playedSeconds: minutes * 60,
      overrides: [
        entitlementServiceProvider.overrideWithValue(
          const EntitlementService(),
        ),
        opponentFactoryProvider.overrideWithValue(
          (_) => _Scripted([...replies]),
        ),
        ...overrides,
      ],
    );
  }

  Finder key(String name) => find.byKey(ValueKey(name));
  Finder square(String name) => find.byKey(ValueKey('sem-$name')).last;

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(square(name)));
    await tester.pump();
  }

  Future<void> expectBedtime(WidgetTester tester, String line) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(MapScreen), findsNothing, reason: 'the map flashed');
    }
    await app.advance(4);
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(app.path, AppRoutes.bedtime);
    expect(
      voice.ended.where((l) => l.$1.startsWith('uhu.bedtime')),
      [
        (line, VoiceOutcome.played),
      ],
      reason: 'said once and to the end',
    );
  }

  Future<Map<String, Object?>> results() =>
      app.container.read(progressRepositoryProvider).load(kDefaultProfileId);

  Future<void> beginLesson(WidgetTester tester) async {
    await app.go(AppRoutes.lesson('board_t1'));
    await app.advance(6);
    await tester.tap(key('lesson-play'));
    // Uhu shows the board first.
    await app.advance(12);
  }

  Future<void> solveLesson(WidgetTester tester) async {
    await tapSquare(tester, 'c3');
    await app.advance(6);
    await tapSquare(tester, 'a1');
    await app.advance(6);
    for (final s in ['a3', 'b1', 'c2']) {
      await tapSquare(tester, s);
    }
  }

  Future<void> beginCarrots(WidgetTester tester) async {
    await app.go(AppRoutes.minigame('carrots_t1'));
    await app.advance(4);
  }

  Future<void> winCarrots(WidgetTester tester) async {
    await tapSquare(tester, 'a1');
    await tapSquare(tester, 'a4');
    await app.advance(0.5);
  }

  Future<void> move(WidgetTester tester, String uci) async {
    tester.widget<ChessBoard>(find.byType(ChessBoard)).onMove!(
      Move.fromUci(uci),
    );
    await app.advance(1.8);
  }

  group('the line is heard to its end', () {
    for (final route in [
      AppRoutes.map,
      AppRoutes.minigames,
      AppRoutes.play,
      AppRoutes.album,
      AppRoutes.wardrobe,
      AppRoutes.sticker('bunny'),
      AppRoutes.daily,
    ]) {
      testWidgets('from $route', (tester) async {
        await boot(tester);
        await app.go(route);
        await app.play(minutes: 1);
        await app.advance(5);
        expect(find.byType(BedtimeScreen), findsOneWidget);
        expect(
          voice.ended.where((l) => l.$1.startsWith('uhu.bedtime')),
          [(BedtimeScreen.sleepyKey, VoiceOutcome.played)],
        );
      });
    }

    testWidgets('lesson left with the house', (tester) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginLesson(tester);
      await app.play(minutes: 2);
      await tester.tap(find.byTooltip('Home'));
      await expectBedtime(tester, BedtimeScreen.sleepyKey);
    });

    testWidgets('lesson left with the system back', (tester) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginLesson(tester);
      await app.play(minutes: 2);
      await tester.binding.handlePopRoute();
      await expectBedtime(tester, BedtimeScreen.sleepyKey);
    });

    for (final button in ['reward-map', 'reward-replay', 'reward-next']) {
      testWidgets('lesson: $button, limit after the reward', (tester) async {
        await boot(tester, mode: AgeMode.toddler, minutes: 13);
        await beginLesson(tester);
        await solveLesson(tester);
        await app.advance(12);
        expect(key('reward-replay'), findsOneWidget);
        await app.play(minutes: 2);
        await tester.tap(key(button));
        await expectBedtime(tester, BedtimeScreen.sleepyKey);
      });
    }

    testWidgets('mini-game left with the house', (tester) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginCarrots(tester);
      await app.play(minutes: 2);
      await tester.tap(find.byTooltip('Home'));
      await expectBedtime(tester, BedtimeScreen.sleepyKey);
    });

    testWidgets('game left with the house and with back', (tester) async {
      for (final back in [true, false]) {
        await boot(tester);
        await app.go(AppRoutes.playAgainst('hedgehog'));
        await app.play(minutes: 2);
        back
            ? await tester.binding.handlePopRoute()
            : await tester.tap(find.byTooltip('Home'));
        await expectBedtime(tester, BedtimeScreen.sleepyKey);
        await tester.pumpWidget(const SizedBox());
        await app.advance(1);
      }
    });
  });

  group('mini-game', () {
    testWidgets('limit before the win: only the house, bedtime behind it', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginCarrots(tester);
      await app.play(minutes: 2);
      await winCarrots(tester);
      await app.advance(8);
      expect(find.byIcon(Icons.home_rounded).hitTestable(), findsOneWidget);
      expect(find.byIcon(Icons.replay_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.home_rounded));
      await expectBedtime(tester, BedtimeScreen.sleepyKey);
      expect((await results()).keys, ['carrots_t1']);
    });

    for (final icon in [Icons.home_rounded, Icons.replay_rounded]) {
      testWidgets('limit after the win: $icon leads to bedtime', (
        tester,
      ) async {
        await boot(tester, mode: AgeMode.toddler);
        await beginCarrots(tester);
        await winCarrots(tester);
        await app.play(minutes: 2);
        await tester.tap(find.byIcon(icon).hitTestable());
        await expectBedtime(tester, BedtimeScreen.sleepyKey);
      });
    }

    testWidgets('minute 9: after 3 quiet seconds; nothing is stored', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginCarrots(tester);
      await app.play(minutes: 9);
      expect(find.byType(BedtimeScreen), findsNothing);
      await tester.pump(const Duration(seconds: 59));
      await expectBedtime(tester, BedtimeScreen.playedKey);
      expect(await results(), isEmpty);
    });

    testWidgets('minute 10 during a drag: no move, no miss', (tester) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginCarrots(tester);
      final from = tester.getCenter(square('a1'));
      final finger = await tester.startGesture(from);
      await finger.moveTo(tester.getCenter(square('a4')));
      await app.play(minutes: 10);
      expect(find.byType(BedtimeScreen), findsNothing);
      app.feedback.sfx.played.clear();
      await app.play(minutes: 1);
      await finger.up();
      await expectBedtime(tester, BedtimeScreen.playedKey);
      expect(await results(), isEmpty);
      expect(
        app.feedback.sfx.played,
        isNot(anyOf(contains(Sfx.wiggle), contains(Sfx.move))),
      );
    });

    testWidgets('a win right before minute 10: its reward is seen and then '
        'bedtime comes by itself, within 20 s', (tester) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginCarrots(tester);
      // Keep a finger down so minute 9 finds no quiet moment.
      final finger = await tester.startGesture(const Offset(5, 660));
      await app.play(minutes: 10);
      // ~14:06 + 10:00 -> a little before 25:00.
      await tester.pump(const Duration(seconds: 46));
      await finger.up();
      await tester.pump();
      expect(find.byType(BedtimeScreen), findsNothing);
      await winCarrots(tester);
      for (var i = 0; i < 4; i++) {
        await app.advance(1);
        expect(find.byType(BedtimeScreen), findsNothing, reason: 'praise');
      }
      var waited = 4;
      while (find.byType(BedtimeScreen).evaluate().isEmpty && waited < 40) {
        await app.advance(1);
        waited++;
      }
      expect(waited, lessThanOrEqualTo(22));
      await app.advance(4);
      expect((await results()).keys, ['carrots_t1']);
    });
  });

  group('lesson', () {
    testWidgets('minute 10 during the praise of a task', (tester) async {
      await boot(
        tester,
        mode: AgeMode.toddler,
        line: const Duration(milliseconds: 300),
      );
      await beginLesson(tester);
      await app.play(minutes: 10);
      expect(find.byType(BedtimeScreen), findsNothing);
      voice.ended.clear();
      await tapSquare(tester, 'c3');
      await tester.pump(const Duration(seconds: 50));
      await app.advance(4);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(await results(), isEmpty);
    });

    testWidgets('the app is hidden in the grace: the child may still finish', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginLesson(tester);
      await app.play(minutes: 5);
      await app.hideAndReturn(
        () => tester.pump(const Duration(hours: 3)),
      );
      await app.advance(3);
      expect(find.byType(BedtimeScreen), findsNothing);
      await solveLesson(tester);
      await app.advance(12);
      expect(key('reward-map'), findsOneWidget);
      expect(key('reward-replay'), findsNothing);
      expect((await results()).keys, ['board_t1']);
    });

    testWidgets('hidden while the reward of the last minute is told', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler);
      await beginLesson(tester);
      await solveLesson(tester);
      await app.advance(4);
      await app.play(minutes: 11);
      await app.hideAndReturn();
      await app.advance(26);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect((await results()).keys, ['board_t1']);
    });
  });

  group('game against the computer', () {
    testWidgets('a mate right before minute 10: the overlay, then bedtime', (
      tester,
    ) async {
      await boot(tester, replies: ['e7e5', 'b8c6', 'g8f6']);
      await app.go(AppRoutes.playAgainst('hedgehog'));
      for (final m in ['e2e4', 'd1h5', 'f1c4']) {
        await move(tester, m);
      }
      final finger = await tester.startGesture(const Offset(5, 660));
      await app.play(minutes: 10);
      await tester.pump(const Duration(seconds: 44));
      await finger.up();
      await tester.pump();
      expect(find.byType(BedtimeScreen), findsNothing);
      await move(tester, 'h5f7');
      expect(find.byType(BedtimeScreen), findsNothing);
      await app.advance(24);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect((await results()).keys, ['play_hedgehog']);
      expect(
        await app.container
            .read(savedGamesRepositoryProvider)
            .load(kDefaultProfileId, 'hedgehog'),
        isNull,
      );
    });
  });

  testWidgets('more time given from bedtime: the map below the zone stays '
      'silent', (tester) async {
    await boot(tester, minutes: 16);
    await app.advance(4);
    await app.openZone();
    voice.said.clear();
    await app.tap('time-add');
    await app.advance(40);
    expect(voice.keys, isEmpty);
    await app.tap('zone-home', wait: 2);
    expect(find.byType(MapScreen), findsOneWidget);
  });

  testWidgets('a new day while the zone is open: its house leads to the map', (
    tester,
  ) async {
    await boot(tester, minutes: 16);
    await app.advance(4);
    await app.openZone();
    app.now = DateTime(2026, 12, 19, 0, 1);
    await app.advance(1);
    await app.tap('zone-home', wait: 2);
    expect(app.path, AppRoutes.map);
  });

  testWidgets('system back on bedtime does not open the map', (tester) async {
    await boot(tester, minutes: 16);
    await app.advance(4);
    await tester.binding.handlePopRoute();
    await app.advance(1);
    expect(app.path, AppRoutes.bedtime);
    expect(find.byType(MapScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('the back gesture at the gate returns to bedtime', (
    tester,
  ) async {
    await boot(tester, minutes: 16);
    await app.advance(4);
    await app.tap('bedtime-grown-ups');
    await tester.binding.handlePopRoute();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(MapScreen), findsNothing);
    }
    expect(app.path, AppRoutes.bedtime);
  });
}
