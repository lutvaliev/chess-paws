import 'dart:ui' show Tristate;

import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/lessons/widgets/reward_view.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_voice.dart';
import '../helpers/fakes.dart';

/// Answers with the given moves in order.
class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async =>
      Move.fromUci(replies.removeAt(0));
}

/// What TalkBack and VoiceOver find on a screen, in their order. This is the
/// semantics tree the phone gets: `find.bySemanticsLabel` looks at the
/// widgets and also finds nodes that are never sent, such as empty ones.
void main() {
  // Merged nodes keep the words of their children only in this data.
  List<SemanticsData> nodes(WidgetTester tester) => [
    for (final node in tester.semantics.simulatedAccessibilityTraversal())
      node.getSemanticsData(),
  ];

  List<String> stops(WidgetTester tester) => [
    for (final data in nodes(tester))
      // An icon button has a tooltip instead of a label.
      data.label.isEmpty ? data.tooltip : data.label,
  ];

  final square = RegExp('^[a-h][1-8], ');

  testWidgets('the map: Home is one stop, with its hint', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    final found = stops(tester);
    expect(found, isNot(contains('')), reason: 'a stop with nothing to say');
    final home = nodes(tester).where((n) => n.hint == 'Back to Uhu').toList();
    expect(home, hasLength(1));
    expect(home.single.tooltip, 'Home');
    expect(home.single.hasAction(SemanticsAction.tap), isTrue);
  });

  for (final mode in AgeMode.values) {
    testWidgets('a lesson: the words of Uhu can be read, ${mode.name}', (
      tester,
    ) async {
      // Not heard, as with a language the phone has no voice for.
      final app = AppHarness(
        tester,
        feedback: TestFeedback(voice: FakeVoice(audible: false)),
      );
      await app.boot(mode: mode);
      await app.go(
        AppRoutes.lesson(mode == AgeMode.toddler ? 'board_t1' : 'board_j1'),
        wait: 0.6,
      );
      final words = nodes(
        tester,
      ).where((n) => n.label.startsWith('Uhu says: ')).toList();
      expect(words, hasLength(1));
      expect(words.single.flagsCollection.isLiveRegion, isTrue);
    });
  }

  testWidgets('the end of a game: only the card, no board under it', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(
      overrides: [
        opponentFactoryProvider.overrideWithValue(
          (_) => _Scripted(['e7e5', 'd8h4']),
        ),
      ],
    );
    await app.go(AppRoutes.playAgainst('bear'));
    expect(stops(tester).where(square.hasMatch), hasLength(64));

    for (final move in ['f2f3', 'g2g4']) {
      tester.widget<ChessBoard>(find.byType(ChessBoard)).onMove!(
        Move.fromUci(move),
      );
      await app.advance(1.5);
    }
    expect(find.byType(GameEndOverlay), findsOneWidget);
    final found = stops(tester);
    expect(found.where(square.hasMatch), isEmpty);
    expect(found.where((l) => l.startsWith('Bear')), isEmpty);
    expect(found, contains(startsWith('Moon')), reason: 'who has won');

    // A new game gives the board back.
    await tester.tap(
      find.descendant(
        of: find.byType(GameEndOverlay),
        matching: find.byTooltip('Start again'),
      ),
    );
    await app.advance(1);
    expect(stops(tester).where(square.hasMatch), hasLength(64));
  });

  testWidgets('the mini-games say each name and level once', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: {'carrots_j1': 2});
    await app.go(AppRoutes.minigames);
    final found = stops(tester);
    expect(found.where((l) => l.contains('Collect the carrots!')), [
      'Collect the carrots!',
    ]);
    expect(found, contains('Level 1, 2 stars'));
    expect(found.where((l) => l.contains('\n')), isEmpty);
  });

  for (final mode in AgeMode.values) {
    testWidgets('bedtime: the heading first, nothing unnamed, ${mode.name}', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(mode: mode, limit: 15, playedSeconds: 20 * 60);
      await app.advance(3);
      expect(app.path, AppRoutes.bedtime);
      expect(stops(tester), [
        'The forest is resting. Uhu and the animals are asleep.',
        'For grown-ups',
        'Listen again',
      ]);
    });
  }

  testWidgets('bedtime: a double tap on the heading opens the new day', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(limit: 15, playedSeconds: 20 * 60);
    await app.advance(3);
    app.now = app.now.add(const Duration(days: 1));
    tester.semantics.tap(
      find.semantics.byLabel(RegExp('^The forest is resting')),
    );
    await app.advance(1);
    expect(app.path, AppRoutes.map);
  });

  /// "X, X", also "Uhu says: X, X".
  bool saysTwice(SemanticsData n) {
    final parts = [...n.label.split('\n'), n.tooltip, n.value]
      ..removeWhere((part) => part.isEmpty);
    return [
      for (final (i, part) in parts.indexed)
        for (final (j, other) in parts.indexed)
          if (i != j) part.endsWith(other),
    ].contains(true);
  }

  /// What is wrong with a screen, one line for each stop.
  List<String> defects(WidgetTester tester, String screen) {
    final found = nodes(tester);
    return [
      if (found.isEmpty) '$screen: nothing to read',
      for (final n in found)
        // A hint alone does not name anything either.
        if ('${n.label}${n.tooltip}${n.value}'.trim().isEmpty)
          '$screen: an empty stop, ${n.rect.size} ${n.hint}'
        else if (n.flagsCollection.isButton &&
            n.flagsCollection.isEnabled != Tristate.isFalse &&
            !n.hasAction(SemanticsAction.tap))
          '$screen: a button that does nothing, "${n.label}" ${n.tooltip}'
        else if (saysTwice(n))
          '$screen: said twice, "${n.label}" ${n.tooltip}',
    ];
  }

  // Lists build only what is near the screen: this one shows them whole.
  const tall = Size(375, 3200);

  for (final mode in AgeMode.values) {
    final toddler = mode == AgeMode.toddler;
    final t = toddler ? 't' : 'j';

    testWidgets('nothing empty or said twice: menus, ${mode.name}', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: mode,
        size: tall,
        daysDone: 3,
        done: {'board_${t}1': 3, 'bunny_${t}1': 2, 'carrots_${t}1': 2},
      );
      final wrong = defects(tester, AppRoutes.map);
      for (final route in [
        AppRoutes.minigames,
        AppRoutes.daily,
        AppRoutes.album,
        AppRoutes.sticker('bunny'),
        AppRoutes.wardrobe,
        AppRoutes.play,
      ]) {
        await app.go(route);
        expect(app.location, route);
        wrong.addAll(defects(tester, route));
      }
      expect(wrong, isEmpty);
    });

    testWidgets('nothing empty or said twice: parent zone, ${mode.name}', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: mode,
        size: tall,
        limit: 30,
        nickname: 'Mia',
        done: {'board_${t}1': 3},
      );
      await app.go(AppRoutes.grownUps);
      final wrong = defects(tester, 'the gate, hold');
      await app.holdGate();
      wrong.addAll(defects(tester, 'the gate, number'));
      await app.typeAtGate(app.gateNumber);
      for (final (route, open) in [
        (AppRoutes.grownUps, null),
        (AppRoutes.grownUpsProgress, null),
        (AppRoutes.grownUpsProfile, null),
        (AppRoutes.grownUpsSettings, null),
        (AppRoutes.grownUpsTime, null),
        (AppRoutes.grownUpsData, null),
        (AppRoutes.grownUpsData, 'data-delete'),
        (AppRoutes.grownUpsData, 'data-privacy'),
      ]) {
        await app.go(route);
        expect(app.location, route);
        if (open != null) await app.tap(open);
        wrong.addAll(defects(tester, open ?? route));
        if (open != null) {
          await tester.binding.handlePopRoute();
          await app.advance(0.5);
        }
      }
      expect(wrong, isEmpty);
    });

    for (final (name, route, taps, reward) in [
      (
        'mini-game',
        AppRoutes.minigame('carrots_${t}1'),
        toddler ? 'a1 a4' : 'a1 a4 a4 f4 f4 f1',
        find.byType(MinigameReward),
      ),
      (
        'daily quest',
        AppRoutes.dailyPlay,
        'a1 a4',
        find.byType(DailyReward),
      ),
      (
        'lesson',
        AppRoutes.lesson('board_${t}1'),
        toddler ? 'c3 a1 a3 b1 c2' : 'h1 a1 h1 a8 h8 c3 e5 b6',
        find.byType(RewardView),
      ),
    ]) {
      testWidgets('$name: the board, then only the reward, ${mode.name}', (
        tester,
      ) async {
        // Not heard: Uhu's words are also on the screen.
        final voice = FakeVoice(audible: false);
        final app = AppHarness(tester, feedback: TestFeedback(voice: voice));
        await app.boot(mode: mode, daysDone: 4);

        Future<void> until(bool Function() ready) async {
          for (var i = 0; i < 150 && !ready(); i++) {
            await app.advance(0.1);
          }
          expect(ready(), isTrue);
        }

        await app.go(route, wait: 0.5);
        final wrong = <String>[];
        if (name == 'lesson') {
          final play = find.byKey(const ValueKey('lesson-play'));
          await until(() => play.evaluate().isNotEmpty);
          await app.advance(0.4);
          wrong.addAll(defects(tester, '$name, start'));
          await tester.tap(play);
        }
        for (final (i, at) in taps.split(' ').indexed) {
          final target = find.byKey(ValueKey('sem-$at'));
          await until(() {
            final boards = tester.widgetList<ChessBoard>(
              find.byType(ChessBoard),
            );
            return boards.length == 1 &&
                boards.single.enabled &&
                !voice.isSpeaking &&
                target.evaluate().isNotEmpty;
          });
          if (i == 0) {
            wrong.addAll(defects(tester, '$name, board'));
            final found = stops(tester);
            expect(found.where(square.hasMatch), isNotEmpty);
            expect(
              found.where((l) => l.startsWith('Uhu says: ')),
              hasLength(1),
            );
          }
          await tester.tapAt(tester.getCenter(target));
          await app.advance(0.4);
        }
        await until(() => reward.evaluate().isNotEmpty);
        // Until the last button is there.
        await app.advance(4);
        wrong.addAll(defects(tester, '$name, reward'));
        expect(wrong, isEmpty);
        expect(stops(tester), contains('3 stars'));
        if (name == 'lesson') {
          expect(stops(tester), contains(startsWith('Uhu says: ')));
        }
        expect(stops(tester).where(square.hasMatch), isEmpty);
      });
    }
  }

  testWidgets('a carrot of a mini-game is named', (tester) async {
    final app = AppHarness(tester);
    await app.boot(mode: AgeMode.toddler);
    await app.go(AppRoutes.minigame('carrots_t1'), wait: 2);
    final a4 = nodes(tester).singleWhere((n) => n.label.startsWith('a4, '));
    expect('${a4.label} ${a4.hint}', contains('carrot'));
  });

  testWidgets('a lesson: what Uhu says to a miss can be read', (tester) async {
    final voice = FakeVoice(audible: false);
    final app = AppHarness(tester, feedback: TestFeedback(voice: voice));
    await app.boot();
    await app.go(AppRoutes.lesson('board_j1'), wait: 3);
    await tester.tap(find.byKey(const ValueKey('lesson-play')));
    for (var i = 0; i < 200; i++) {
      await app.advance(0.1);
      final boards = tester.widgetList<ChessBoard>(find.byType(ChessBoard));
      if (boards.length == 1 && boards.single.enabled && !voice.isSpeaking) {
        break;
      }
    }
    String words() => stops(
      tester,
    ).singleWhere((l) => l.startsWith('Uhu says: '), orElse: () => '');
    final question = words();
    expect(question, isNotEmpty);
    await tester.tapAt(
      tester.getCenter(find.byKey(const ValueKey('sem-d4'))),
    );
    await app.advance(0.4);
    expect(words(), isNotEmpty);
    expect(words(), isNot(question));
  });

  testWidgets('a Bunny becomes a Fox with double taps only', (tester) async {
    final app = AppHarness(tester);
    await app.boot(
      overrides: [
        opponentFactoryProvider.overrideWithValue(
          (_) => _Scripted(['b7b5', 'g8f6', 'f6g8', 'g8f6', 'a8b8']),
        ),
      ],
    );
    await app.go(AppRoutes.playAgainst('bear'));
    Future<void> doubleTap(Pattern label) async {
      tester.semantics.tap(find.semantics.byLabel(label));
      await app.advance(1.5);
    }

    for (final move in ['a2 a4', 'a4 b5', 'b5 b6', 'b6 a7', 'a7 b8']) {
      for (final at in move.split(' ')) {
        await doubleTap(RegExp('^$at, '));
      }
    }
    expect(stops(tester).where(square.hasMatch), isEmpty);
    expect(defects(tester, 'the choice'), isEmpty);
    await doubleTap('Fox');
    final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
    expect(board.lastMove, Move.fromUci('a8b8'), reason: 'the reply came');
  });

  testWidgets('the gate says which language is chosen', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await app.go(AppRoutes.grownUps);
    expect(
      [
        for (final n in nodes(tester))
          if (n.flagsCollection.isSelected == Tristate.isTrue) n.label,
      ],
      ['English'],
    );
  });
}
