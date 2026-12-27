import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/features/play_vs_ai/game_screen.dart';
import 'package:chess_paws/features/play_vs_ai/opponents_screen.dart';
import 'package:chess_paws/features/play_vs_ai/piece_set_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

/// Answers with the given moves in order.
class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async =>
      Move.fromUci(replies.removeAt(0));
}

void main() {
  late ProviderContainer container;
  late FakeVoice voice;

  Future<void> advance(WidgetTester tester, double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> boot(
    WidgetTester tester, {
    AgeMode mode = AgeMode.junior,
    bool unlockAll = true,
    List<String> replies = const [],
    Locale locale = const Locale('en'),
  }) async {
    voice = FakeVoice();
    usePhoneScreen(tester);
    useReducedMotion(tester);
    container = ProviderContainer(
      overrides: [
        ...TestFeedback(voice: voice).overrides,
        entitlementServiceProvider.overrideWithValue(
          EntitlementService(unlockAll: unlockAll),
        ),
        opponentFactoryProvider.overrideWithValue(
          (_) => _Scripted([...replies]),
        ),
        hintSourceProvider.overrideWithValue(
          (_) async => Move.fromUci('g1f3'),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, mode);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await advance(tester, 1);
  }

  Future<void> go(WidgetTester tester, String location) async {
    container.read(routerProvider).go(location);
    await advance(tester, 1);
  }

  ChessBoard board(WidgetTester tester) =>
      tester.widget<ChessBoard>(find.byType(ChessBoard));

  Future<void> play(WidgetTester tester, String uci) async {
    board(tester).onMove!(Move.fromUci(uci));
    await advance(tester, 1.5);
  }

  testWidgets('the map leads to the opponents and into a game', (tester) async {
    await boot(tester);
    await tester.tap(find.bySemanticsLabel('Play against a forest friend'));
    await advance(tester, 1);
    expect(find.byType(OpponentsScreen), findsOneWidget);
    expect(voice.keys.last, OpponentsScreen.chooseKey);
    for (final name in ['Hedgehog', 'Badger', 'Wolf', 'Bear']) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('Hedgehog'));
    await advance(tester, 1);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(voice.keys.last, ForestOpponent.hedgehog.introKey);
    expect(find.text('Your turn!'), findsOneWidget);
  });

  testWidgets('3–5 mode plays full games, with no words', (tester) async {
    await boot(tester, mode: AgeMode.toddler);
    await tester.tap(find.bySemanticsLabel('Play against a forest friend'));
    await advance(tester, 1);
    expect(find.byType(OpponentsScreen), findsOneWidget);
    expect(voice.keys.last, OpponentsScreen.chooseKey);
    expect(find.text('Hedgehog'), findsNothing);
    expect(find.text('Who do you want to play with?'), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp('^Hedgehog')));
    await advance(tester, 1);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(voice.keys.last, ForestOpponent.hedgehog.introKey);
    expect(find.text('Your turn!'), findsNothing);
    expect(find.bySemanticsLabel('Hedgehog. Your turn!'), findsOneWidget);
    final undo = tester.getSize(find.byTooltip('Take the move back'));
    expect(undo.width, greaterThanOrEqualTo(64));
  });

  testWidgets('without premium only the Hedgehog plays', (tester) async {
    await boot(tester, unlockAll: false);
    await go(tester, AppRoutes.playAgainst('bear'));
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(3));
    await tester.tap(find.text('Bear'));
    await advance(tester, 1);
    expect(find.byType(GameScreen), findsNothing);
    expect(voice.keys.last, OpponentsScreen.lockedKey);
    await go(tester, AppRoutes.playAgainst('hedgehog'));
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('an unknown opponent leads to the list', (tester) async {
    await boot(tester);
    await go(tester, AppRoutes.playAgainst('dragon'));
    expect(find.byType(OpponentsScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('reply, hint and take-back', (tester) async {
    await boot(tester, replies: ['e7e5']);
    await go(tester, AppRoutes.playAgainst('wolf'));
    board(tester).onMove!(Move.fromUci('e2e4'));
    await tester.pump();
    expect(find.text('Thinking…'), findsOneWidget);
    expect(board(tester).enabled, isFalse);
    await advance(tester, 1.5);
    expect(board(tester).lastMove, Move.fromUci('e7e5'));
    expect(board(tester).enabled, isTrue);

    await tester.tap(find.bySemanticsLabel('Ask Uhu for a hint'));
    await advance(tester, 0.5);
    expect(
      board(tester).glowSquares,
      {Square.parse('g1'), Square.parse('f3')},
    );
    expect(voice.keys.last, 'uhu.play.hint');

    await tester.tap(find.byTooltip('Take the move back'));
    await advance(tester, 0.5);
    expect(board(tester).position, Position.initial());
    expect(board(tester).glowSquares, isEmpty);
  });

  testWidgets('a win is celebrated and remembered', (tester) async {
    await boot(tester, replies: ['e7e5', 'b8c6', 'g8f6']);
    await go(tester, AppRoutes.playAgainst('badger'));
    for (final m in ['e2e4', 'd1h5', 'f1c4', 'h5f7']) {
      await play(tester, m);
    }
    expect(find.byType(GameEndOverlay), findsOneWidget);
    expect(voice.keys, contains('uhu.board.game_end.win'));
    // The badger's sticker and the first costume.
    expect(voice.keys.last, 'uhu.rewards.new.many');
    final saved = await container
        .read(progressRepositoryProvider)
        .load(kDefaultProfileId);
    expect(saved.keys, [ForestOpponent.badger.progressId]);
  });

  testWidgets('a loss is celebrated too but not recorded', (tester) async {
    await boot(tester, replies: ['e7e5', 'd8h4']);
    await go(tester, AppRoutes.playAgainst('bear'));
    await play(tester, 'f2f3');
    await play(tester, 'g2g4');
    expect(find.byType(GameEndOverlay), findsOneWidget);
    expect(voice.keys.last, 'uhu.board.game_end.win');
    expect(
      await container.read(progressRepositoryProvider).load(kDefaultProfileId),
      isEmpty,
    );
  });

  group('the game lesson', () {
    const lessonId = 'start_j4';

    /// Everything before the game lesson is completed, so its stone is
    /// the current one.
    Future<void> reachGameLesson() async {
      final catalog = await container.read(contentCatalogProvider.future);
      final before = catalog
          .lessonSequence(AgeMode.junior)
          .takeWhile(
            (id) => id != lessonId,
          );
      await container
          .read(progressRepositoryProvider)
          .completeAll(kDefaultProfileId, before);
    }

    Future<LessonProgress?> stored(String id) async => (await container
        .read(progressRepositoryProvider)
        .load(kDefaultProfileId))[id];

    testWidgets('opens the Hedgehog; a loss completes it too', (tester) async {
      await boot(tester, replies: ['e7e5', 'd8h4']);
      await reachGameLesson();
      await go(tester, AppRoutes.lesson(lessonId));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('Hedgehog'), findsOneWidget);
      expect(voice.keys.last, 'uhu.lesson.start.j4.intro');

      await play(tester, 'f2f3');
      await play(tester, 'g2g4');
      await advance(tester, 2);
      expect(find.byType(GameEndOverlay), findsOneWidget);
      final keys = voice.keys;
      expect(
        keys.indexOf('uhu.lesson.start.j4.outro'),
        greaterThan(keys.indexOf('uhu.board.game_end.win')),
      );
      expect((await stored(lessonId))?.bestStars, 3);
      expect(await stored(ForestOpponent.hedgehog.progressId), isNull);

      await tester.tap(find.byTooltip('Home').first);
      await advance(tester, 1);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.byType(OpponentsScreen), findsNothing);
    });

    testWidgets('a win completes it and beats the Hedgehog', (tester) async {
      await boot(tester, replies: ['e7e5', 'b8c6', 'g8f6']);
      await reachGameLesson();
      await go(tester, AppRoutes.lesson(lessonId));
      for (final m in ['e2e4', 'd1h5', 'f1c4', 'h5f7']) {
        await play(tester, m);
      }
      expect(find.byType(GameEndOverlay), findsOneWidget);
      expect((await stored(lessonId))?.bestStars, 3);
      expect(await stored(ForestOpponent.hedgehog.progressId), isNotNull);
    });

    testWidgets('a game left unfinished is not completed', (tester) async {
      await boot(tester, replies: ['e7e5']);
      await reachGameLesson();
      await go(tester, AppRoutes.lesson(lessonId));
      await play(tester, 'e2e4');
      await tester.tap(find.byTooltip('Home'));
      await advance(tester, 1);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(await stored(lessonId), isNull);
    });

    testWidgets('a sleeping game lesson does not open', (tester) async {
      await boot(tester);
      await go(tester, AppRoutes.lesson(lessonId));
      expect(find.byType(GameScreen), findsNothing);
    });

    testWidgets('a lesson id of another opponent is ignored', (tester) async {
      await boot(tester);
      await go(tester, AppRoutes.playAgainst('bear', lessonId: lessonId));
      expect(voice.keys.last, ForestOpponent.bear.introKey);
      await tester.tap(find.byTooltip('Home'));
      await advance(tester, 1);
      expect(find.byType(OpponentsScreen), findsOneWidget);
    });
  });

  testWidgets('a check on the child is announced', (tester) async {
    await boot(tester, replies: ['e7e5', 'd8h4']);
    await go(tester, AppRoutes.playAgainst('bear'));
    await play(tester, 'f2f4');
    await play(tester, 'a2a3');
    expect(find.byType(GameEndOverlay), findsNothing);
    expect(voice.keys.last, 'uhu.board.check');
  });

  testWidgets('leaving keeps the game and silences Uhu', (tester) async {
    await boot(tester, replies: ['e7e5']);
    await go(tester, AppRoutes.playAgainst('wolf'));
    await play(tester, 'e2e4');
    final position = board(tester).position;
    final stops = voice.stops;
    await tester.tap(find.byTooltip('Home'));
    await advance(tester, 1);
    expect(voice.stops, greaterThan(stops));
    expect(find.byType(GameScreen), findsNothing);
    await go(tester, AppRoutes.playAgainst('wolf'));
    expect(board(tester).position, position);
  });

  testWidgets('a reply after leaving stays silent', (tester) async {
    await boot(tester, replies: ['e7e5', 'd8h4']);
    await go(tester, AppRoutes.playAgainst('bear'));
    await play(tester, 'f2f4');
    board(tester).onMove!(Move.fromUci('a2a3'));
    // The check arrives during the route transition.
    await advance(tester, 0.65);
    await tester.tap(find.byTooltip('Home'));
    await advance(tester, 2);
    expect(find.byType(GameScreen), findsNothing);
    expect(voice.keys, isNot(contains('uhu.board.check')));
  });

  testWidgets('a failed reply offers a retry, not "your turn"', (tester) async {
    await boot(tester);
    await go(tester, AppRoutes.playAgainst('bear'));
    await play(tester, 'e2e4');
    expect(find.text('Your turn!'), findsNothing);
    expect(find.byTooltip('Ask for a move again'), findsOneWidget);
  });

  testWidgets('Repeat after a hint says the hint again', (tester) async {
    await boot(tester);
    await go(tester, AppRoutes.playAgainst('bear'));
    await tester.tap(find.bySemanticsLabel('Ask Uhu for a hint'));
    await advance(tester, 0.5);
    voice.said.clear();
    await tester.tap(find.byTooltip('Listen again'));
    await advance(tester, 0.5);
    expect(voice.keys, ['uhu.play.hint']);
  });

  testWidgets('goldens: opponents and game', (tester) async {
    await boot(tester, locale: const Locale('ru'), replies: ['e7e5']);
    await go(tester, AppRoutes.play);
    await expectLater(
      find.byType(OpponentsScreen),
      matchesGoldenFile('goldens/opponents.png'),
    );
    await go(tester, AppRoutes.playAgainst('wolf'));
    await play(tester, 'e2e4');
    await expectLater(
      find.byType(GameScreen),
      matchesGoldenFile('goldens/game_wolf.png'),
    );
  });

  testWidgets('no overflow with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester, locale: const Locale('ru'));
    await go(tester, AppRoutes.play);
    await go(tester, AppRoutes.playAgainst('bear'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a quick tap after leaving a game opens nothing', (
    tester,
  ) async {
    await boot(tester);
    await go(tester, AppRoutes.play);
    await go(tester, AppRoutes.playAgainst('bear'));
    expect(find.byType(GameScreen), findsOneWidget);
    // The second tap of a double tap on "back" lands on the list below.
    container.read(routerProvider).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(GameScreen), findsNothing);
    await tester.tap(find.text('Hedgehog'), warnIfMissed: false);
    await advance(tester, 1);
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(OpponentsScreen), findsOneWidget);
    // Once the pause is over the list answers again.
    await tester.tap(find.text('Hedgehog'));
    await advance(tester, 1);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  test('takenBy: what each side took, strongest first', () {
    final game = Game.fromUci(Position.initial(), [
      'e2e4',
      'd7d5',
      'e4d5',
      'd8d5',
      'b1c3',
      'd5a2',
      'b2b3',
      'a2a1',
    ]);
    expect(takenBy(game, Side.black), const [
      Piece.whiteRook,
      Piece.whitePawn,
      Piece.whitePawn,
    ]);
    expect(takenBy(game, Side.white), const [Piece.blackPawn]);
    expect(takenBy(Game(), Side.black), isEmpty);
  });

  for (final mode in AgeMode.values) {
    for (final (phone, size) in [
      ('', const Size(402, 874)),
      ('_small', const Size(320, 568)),
    ]) {
      testWidgets(
        'goldens: the opponent shows what it took (${mode.name}$phone)',
        (
          tester,
        ) async {
          await boot(
            tester,
            mode: mode,
            locale: const Locale('ru'),
            replies: ['d7d5', 'd8d5', 'd5a2', 'a2a1'],
          );
          // iPhone 17, where the gap above the board showed, and the smallest.
          tester.view.physicalSize = size * 3;
          tester.view.devicePixelRatio = 3;
          await go(tester, AppRoutes.playAgainst('hedgehog'));
          for (final uci in ['e2e4', 'e4d5', 'b1c3', 'b2b3']) {
            await play(tester, uci);
          }
          expect(find.byKey(const ValueKey('opponent-taken')), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(GameScreen),
            matchesGoldenFile('goldens/game_taken_${mode.name}$phone.png'),
          );
        },
      );
    }
  }

  group('real chess pieces (D-036)', () {
    Finder toClassic() => find.bySemanticsLabel('Show real chess pieces');
    Finder toAnimals() => find.bySemanticsLabel('Show the animals');

    PieceSet shown(WidgetTester tester) =>
        PieceSetScope.of(tester.element(find.byType(ChessBoard)));

    Future<PieceSet> saved() async =>
        (await container
                .read(settingsRepositoryProvider)
                .load(kDefaultProfileId))
            .pieces;

    testWidgets('the switch changes the board, speaks and is kept', (
      tester,
    ) async {
      await boot(tester);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      expect(shown(tester), PieceSet.animals);
      expect(tester.getSize(toClassic()).height, greaterThanOrEqualTo(48));

      await tester.tap(toClassic());
      await advance(tester, 1);
      expect(shown(tester), PieceSet.classic);
      expect(find.bySemanticsLabel('a1, Sun rook'), findsOneWidget);
      expect(voice.keys.last, 'uhu.play.pieces.classic');
      expect(await saved(), PieceSet.classic);

      // The next game opens the same way, and back again.
      await go(tester, AppRoutes.playAgainst('wolf'));
      expect(shown(tester), PieceSet.classic);
      await tester.tap(toAnimals());
      await advance(tester, 1);
      expect(shown(tester), PieceSet.animals);
      expect(voice.keys.last, 'uhu.play.pieces.animals');
      expect(await saved(), PieceSet.animals);
    });

    testWidgets('switching in the middle of a game keeps the game', (
      tester,
    ) async {
      await boot(tester, replies: ['e7e5']);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      await play(tester, 'e2e4');
      final position = board(tester).position;
      await tester.tap(toClassic());
      await advance(tester, 1);
      expect(board(tester).position, position);
      expect(board(tester).enabled, isTrue);
    });

    testWidgets('in check Uhu names the king, not the Lion', (tester) async {
      await boot(tester, replies: ['e7e5', 'd8h4']);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      await tester.tap(toClassic());
      await play(tester, 'f2f4');
      await play(tester, 'a2a3');
      expect(voice.keys.last, 'uhu.board.check.classic');
      voice.said.clear();
      await tester.tap(find.byTooltip('Listen again'));
      await advance(tester, 0.5);
      expect(voice.keys, ['uhu.board.check.classic']);
    });

    testWidgets('3–5: no switch, animals even if the setting is on', (
      tester,
    ) async {
      await boot(tester, mode: AgeMode.toddler);
      await container
          .read(settingsRepositoryProvider)
          .setPieces(kDefaultProfileId, PieceSet.classic);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      expect(shown(tester), PieceSet.animals);
      expect(find.byType(PieceSetSwitch), findsNothing);
    });

    testWidgets('the game lesson opens with real pieces and does not change '
        'the other games', (tester) async {
      await boot(tester);
      final catalog = await container.read(contentCatalogProvider.future);
      await container
          .read(progressRepositoryProvider)
          .completeAll(
            kDefaultProfileId,
            catalog
                .lessonSequence(AgeMode.junior)
                .takeWhile((id) => id != 'classic_j4'),
          );
      await go(tester, AppRoutes.lesson('classic_j4'));
      expect(shown(tester), PieceSet.classic);
      expect(voice.keys, contains('uhu.lesson.classic.j4.intro'));
      expect(await saved(), PieceSet.animals);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      expect(shown(tester), PieceSet.animals);
    });

    testWidgets('Repeat does not talk about a look that is gone', (
      tester,
    ) async {
      await boot(tester);
      final catalog = await container.read(contentCatalogProvider.future);
      await container
          .read(progressRepositoryProvider)
          .completeAll(
            kDefaultProfileId,
            catalog
                .lessonSequence(AgeMode.junior)
                .takeWhile((id) => id != 'classic_j4'),
          );
      await go(tester, AppRoutes.lesson('classic_j4'));
      Future<List<String>> repeat() async {
        voice.said.clear();
        await tester.tap(find.byTooltip('Listen again'));
        await advance(tester, 0.5);
        return voice.keys;
      }

      expect(await repeat(), contains('uhu.lesson.classic.j4.intro'));
      await tester.tap(toAnimals());
      await advance(tester, 1);
      expect(await repeat(), [ForestOpponent.hedgehog.introKey]);
    });

    testWidgets('the switch after the end does not interrupt the praise', (
      tester,
    ) async {
      await boot(tester, replies: ['e7e5', 'b8c6', 'g8f6']);
      await go(tester, AppRoutes.playAgainst('hedgehog'));
      for (final m in ['e2e4', 'd1h5', 'f1c4', 'h5f7']) {
        await play(tester, m);
      }
      expect(find.byType(GameEndOverlay), findsOneWidget);
      voice.said.clear();
      await tester.tap(toClassic());
      await advance(tester, 1);
      expect(shown(tester), PieceSet.classic);
      expect(voice.keys, isNot(contains('uhu.play.pieces.classic')));
    });

    for (final (name, size) in [
      ('', const Size(402, 874)),
      ('_small', const Size(320, 568)),
    ]) {
      testWidgets('goldens: a game with real pieces$name', (tester) async {
        await boot(
          tester,
          locale: const Locale('ru'),
          replies: ['d7d5', 'd8d5', 'd5a2'],
        );
        tester.view.physicalSize = size * 3;
        tester.view.devicePixelRatio = 3;
        await go(tester, AppRoutes.playAgainst('hedgehog'));
        for (final uci in ['e2e4', 'e4d5', 'b1c3']) {
          await play(tester, uci);
        }
        await tester.tap(find.byType(PieceSetSwitch));
        await advance(tester, 1);
        // The restart question makes the bottom row its widest.
        await tester.tap(find.byIcon(Icons.replay_rounded));
        await advance(tester, 0.5);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(GameScreen),
          matchesGoldenFile('goldens/game_classic$name.png'),
        );
      });
    }
  });
}
