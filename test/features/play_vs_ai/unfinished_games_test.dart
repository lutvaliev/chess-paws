import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

class _Replies implements Opponent {
  _Replies(this.moves);

  final List<String> moves;

  @override
  Future<Move> requestMove(Game game) async => Move.fromUci(moves.removeAt(0));
}

class _Broken implements SavedGamesRepository {
  @override
  Future<Game?> load(String profileId, String opponentId) =>
      Future.error(StateError('x'));

  @override
  Future<void> save(String profileId, String opponentId, Game game) =>
      Future.error(StateError('x'));

  @override
  Future<void> clear(String profileId, String opponentId) =>
      Future.error(StateError('x'));
}

/// "Our game will wait for you", also after the app was closed.
void main() {
  late AppHarness app;

  Future<void> boot(
    WidgetTester tester, {
    List<String> replies = const [],
    List<Override> overrides = const [],
  }) async {
    app = AppHarness(tester);
    await app.boot(
      overrides: [
        opponentFactoryProvider.overrideWithValue(
          (_) => _Replies([...replies]),
        ),
        ...overrides,
      ],
    );
  }

  Future<Game?> stored() => app.container
      .read(savedGamesRepositoryProvider)
      .load(kDefaultProfileId, 'hedgehog');

  ChessBoard board(WidgetTester tester) =>
      tester.widget<ChessBoard>(find.byType(ChessBoard));

  Future<void> move(WidgetTester tester, String uci) async {
    board(tester).onMove!(Move.fromUci(uci));
    await app.advance(1.6);
  }

  testWidgets('a stored game goes on without a flash of a new one', (
    tester,
  ) async {
    await boot(tester, replies: ['g8f6']);
    await app.container
        .read(savedGamesRepositoryProvider)
        .save(
          kDefaultProfileId,
          'hedgehog',
          Game.fromUci(Position.initial(), ['e2e4', 'e7e5']),
        );
    app.container.read(routerProvider).go(AppRoutes.playAgainst('hedgehog'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byType(ChessBoard).evaluate().isEmpty) continue;
      expect(
        board(tester).position.pieceAt(Square.parse('e4')),
        isNotNull,
      );
    }
    expect(find.byType(ChessBoard), findsOneWidget);
    await app.advance(1);
    await move(tester, 'g1f3');
    expect((await stored())!.uciMoves, ['e2e4', 'e7e5', 'g1f3', 'g8f6']);
  });

  testWidgets('every move is stored; a restart clears it', (tester) async {
    await boot(tester, replies: ['e7e5']);
    await app.go(AppRoutes.playAgainst('hedgehog'));
    expect(await stored(), isNull);
    await move(tester, 'e2e4');
    expect((await stored())!.uciMoves, ['e2e4', 'e7e5']);
    await tester.tap(find.byIcon(Icons.replay_rounded));
    await app.advance(0.3);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await app.advance(0.5);
    expect(await stored(), isNull);
  });

  testWidgets('a finished game is not kept', (tester) async {
    await boot(tester, replies: ['e7e5', 'b8c6', 'g8f6']);
    await app.go(AppRoutes.playAgainst('hedgehog'));
    for (final m in ['e2e4', 'd1h5', 'f1c4', 'h5f7']) {
      await move(tester, m);
    }
    expect(await stored(), isNull);
    await app.advance(4);
    await app.go(AppRoutes.play);
    await app.go(AppRoutes.playAgainst('hedgehog'));
    expect(board(tester).position, Position.initial());
  });

  testWidgets('a broken storage does not stop the game', (tester) async {
    await boot(
      tester,
      replies: ['e7e5'],
      overrides: [savedGamesRepositoryProvider.overrideWithValue(_Broken())],
    );
    await app.go(AppRoutes.playAgainst('hedgehog'));
    await move(tester, 'e2e4');
    await app.go(AppRoutes.play);
    await app.go(AppRoutes.playAgainst('hedgehog'));
    expect(board(tester).position.pieceAt(Square.parse('e4')), isNotNull);
  });
}
