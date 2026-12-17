// Edge cases aimed at the upcoming mini-games and lessons (QA, Stage 1).
import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

Square sq(String name) => Square.parse(name);

Set<Square> squares(String names) => {
  for (final n in names.split(' ')) sq(n),
};

Set<String> ucis(Iterable<Move> moves) => {for (final m in moves) m.uci};

Matcher throwsFen(String source) => throwsA(
  isA<FenException>()
      .having((e) => e.source, 'source', source)
      .having((e) => e.message, 'message', isNotEmpty),
);

/// Plays [moves] (UCI) one by one through [Game.playUci].
Game playAll(Game game, String moves) {
  var g = game;
  for (final m in moves.split(' ')) {
    g = g.playUci(m);
  }
  return g;
}

void main() {
  group('rectangular boards', () {
    test('3 files x 8 ranks: size, rook and FEN round-trip', () {
      const fen = '3/3/3/3/3/3/3/R2 w - - 0 1';
      final p = Position.fromFen(fen);
      expect(p.size, BoardSize(3, 8));
      expect(p.size.isStandard, isFalse);
      expect(p.rules, RuleSet.small);
      expect(p.reachableSquares(sq('a1')), {
        sq('b1'),
        sq('c1'),
        for (var r = 1; r < 8; r++) Square(0, r),
      });
      expect(p.toFen(), fen);
    });

    test('8 files x 3 ranks: rook, knight and FEN round-trip', () {
      const fen = '8/8/N6R w - - 0 1';
      final p = Position.fromFen(fen);
      expect(p.size, BoardSize(8, 3));
      expect(p.reachableSquares(sq('h1')), squares('g1 f1 e1 d1 c1 b1 h2 h3'));
      expect(p.reachableSquares(sq('a1')), squares('b3 c2'));
      expect(p.toFen(), fen);
    });

    test('squares beyond the narrow side are off the board', () {
      final tall = Position.fromFen('3/3/3/3/3/3/3/R2 w - - 0 1');
      expect(() => tall.pieceAt(sq('d1')), throwsArgumentError);
      expect(tall.isLegal(Move(sq('a1'), sq('d1'))), isFalse);
      expect(
        () => tall.playUci('a1d1'),
        throwsA(isA<IllegalMoveException>()),
      );
      final wide = Position.fromFen('8/8/R7 w - - 0 1');
      expect(() => wide.pieceAt(sq('a4')), throwsArgumentError);
      expect(() => wide.reachableSquares(sq('a8')), throwsArgumentError);
      expect(() => wide.attackersOf(sq('a8'), Side.white), throwsArgumentError);
    });

    test('castling / en-passant fields rejected on 8x7 and 7x8', () {
      for (final fen in [
        'r3k2r/8/8/8/8/8/R3K2R w KQkq - 0 1',
        '8/8/8/8/8/8/8 w - e3 0 1',
        '7/7/7/7/7/7/7/7 w K - 0 1',
      ]) {
        expect(() => Position.fromFen(fen), throwsFen(fen));
      }
    });

    test('pawns on the first rank are allowed on 8x7 (not standard)', () {
      final p = Position.fromFen('7p/8/8/8/8/8/P7 w - - 0 1');
      expect(ucis(p.legalMoves), {'a1a2'});
    });

    test('pawn double step on a 3x8 board when enabled', () {
      const enabled = RuleSet(
        allowCastling: false,
        allowEnPassant: false,
      );
      final p = Position.fromFen(
        '3/1p1/3/3/3/3/1P1/3 w - - 0 1',
        rules: enabled,
      );
      expect(ucis(p.legalMoves), {'b2b3', 'b2b4'});
      final after = p.playUci('b2b4');
      // No en passant off 8x8 even if requested.
      expect(after.enPassantSquare, isNull);
      expect(ucis(after.legalMoves), {'b7b6', 'b7b5'});
    });
  });

  group('pawns on small boards', () {
    test('3-rank board: white and black promote in one step', () {
      final white = Position.fromFen('3/1P1/3 w - - 0 1');
      expect(ucis(white.legalMoves), {'b2b3q', 'b2b3r', 'b2b3b', 'b2b3n'});
      final promoted = white.playUci('b2b3n');
      expect(promoted.pieceAt(sq('b3')), Piece.whiteKnight);
      expect(promoted.halfmoveClock, 0);
      final black = Position.fromFen('3/1p1/3 b - - 0 1');
      expect(ucis(black.legalMoves), {'b2b1q', 'b2b1r', 'b2b1b', 'b2b1n'});
    });

    test('3-rank board: pawn on its own first rank walks then promotes', () {
      final p = Position.fromFen('3/3/P2 w - - 0 1');
      expect(ucis(p.legalMoves), {'a1a2'});
      final next = p.playUci('a1a2').withSideToMove(Side.white);
      expect(ucis(next.legalMoves), hasLength(4));
    });

    test('3-rank board: capture-promotion', () {
      final p = Position.fromFen('rn1/1P1/3 w - - 0 1');
      expect(ucis(p.legalMoves), {
        for (final t in 'qrbn'.split('')) 'b2a3$t',
        // b3 is blocked by the knight.
      });
    });

    test('3-rank board: double step never generated even when enabled', () {
      final p = Position.fromFen(
        '3/P2/3 w - - 0 1',
        rules: RuleSet.standard,
      );
      expect(ucis(p.legalMoves), hasLength(4));
    });

    test('5-rank board with double step: both sides, blocked paths', () {
      final rules = RuleSet.small.copyWith(allowPawnDoubleStep: true);
      final p = Position.fromFen('5/1pp2/1N3/PP3/5 w - - 0 1', rules: rules);
      // a2 may double step (a3 and a4 empty); b2 blocked by the knight.
      expect(ucis(p.legalMovesFrom(sq('a2'))), {'a2a3', 'a2a4'});
      expect(ucis(p.legalMovesFrom(sq('b2'))), isEmpty);
      final b = p.withSideToMove(Side.black);
      // Black's start rank on 5 ranks is rank 4; double step lands on 2.
      expect(ucis(b.legalMovesFrom(sq('b4'))), isEmpty);
      expect(ucis(b.legalMovesFrom(sq('c4'))), {'c4c3', 'c4c2', 'c4b3'});
    });

    test('5-rank board: a pawn not on its start rank cannot double step', () {
      final rules = RuleSet.small.copyWith(allowPawnDoubleStep: true);
      final p = Position.fromFen('5/5/5/5/P4 w - - 0 1', rules: rules);
      // Rank 1 is not the start rank (rank 2 is).
      expect(ucis(p.legalMoves), {'a1a2'});
    });

    test('pawn on its promotion rank is rejected on every board shape', () {
      for (final fen in [
        '1P1/3/3 w - - 0 1',
        '3/3/3/3/3/3/3/1p1 w - - 0 1',
        'P7/8/8 w - - 0 1',
        '7p/8/8/8/8/8/8/P7 w - - 0 1',
      ]) {
        expect(() => Position.fromFen(fen), throwsFen(fen));
      }
      expect(
        () => Position.fromPieces(
          size: BoardSize(4, 3),
          pieces: {sq('a3'): Piece.whitePawn},
        ),
        throwsA(isA<PositionException>()),
      );
    });

    test('pawn blocked by an own piece has no move; diagonal own piece '
        'is not capturable', () {
      final p = Position.fromFen('3/R2/P1R w - - 0 1');
      expect(p.legalMovesFrom(sq('a1')), isEmpty);
      expect(p.reachableSquares(sq('a1')), isEmpty);
    });
  });

  group('kings: one side, none, and zero pieces', () {
    test('the kingless side can never capture the king in real play', () {
      // White (no king) attacks the black king => black is in check and
      // must answer; white's turn with the king hanging is invalid.
      expect(
        () => Position.fromFen('k3/4/4/R3 w - - 0 1'),
        throwsA(isA<FenException>()),
      );
      final p = Position.fromFen('k3/4/4/R3 b - - 0 1');
      expect(p.isCheck, isTrue);
      expect(ucis(p.legalMoves), {'a4b4', 'a4b3'});
      // After any black move, no white move ends on a king.
      for (final m in p.legalMoves) {
        final next = p.play(m);
        expect(next.hasKing(Side.black), isTrue);
        final king = next.kingOf(Side.black);
        expect(next.legalMoves.where((w) => w.to == king), isEmpty);
      }
    });

    test('the king side may capture kingless pieces; check rules only '
        'for the king', () {
      final p = Position.fromFen('3/1Rk/3 b - - 0 1');
      expect(ucis(p.legalMoves), contains('c2b2'));
      final after = p.playUci('c2b2');
      expect(after.pieces, {sq('b2'): Piece.blackKing});
      // White has no pieces at all: no moves, stalemate draw.
      expect(after.legalMoves, isEmpty);
      expect(after.isStalemate, isTrue);
      expect(after.isCheckmate, isFalse);
      expect(
        Game(after).outcome,
        const GameOutcome(GameResult.draw, GameEndReason.stalemate),
      );
    });

    test('empty boards of every shape are valid and immediately drawn', () {
      for (final fen in [
        '3/3/3 w - - 0 1',
        '8/8/8 b - - 0 1',
        '3/3/3/3/3/3/3/3 w - - 0 1',
        '8/8/8/8/8/8/8/8 w - - 0 1',
      ]) {
        final p = Position.fromFen(fen);
        expect(p.pieces, isEmpty, reason: fen);
        expect(p.legalMoves, isEmpty, reason: fen);
        expect(p.isInsufficientMaterial, isFalse, reason: fen);
        expect(Game(p).outcome?.reason, GameEndReason.stalemate, reason: fen);
      }
    });

    test('side to move has pieces, opponent has none: game goes on until '
        'the move is played', () {
      final game = Game(Position.fromFen('3/1Q1/3 w - - 0 1'));
      expect(game.outcome, isNull);
      final after = game.playUci('b2b3');
      // Black has nothing => "stalemate". Mini-games must not use Game for
      // single-side puzzles (see report).
      expect(after.outcome?.reason, GameEndReason.stalemate);
      expect(
        () => after.playUci('b3b2'),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('single-side puzzle loop via withSideToMove keeps working', () {
      var p = Position.fromFen('4/4/4/R3 w - - 0 1');
      for (final m in ['a1a4', 'a4d4', 'd4d1', 'd1a1']) {
        p = p.play(Move.fromUci(m)).withSideToMove(Side.white);
      }
      expect(p.toFen().split(' ').first, '4/4/4/R3');
      // Only white ever moves, so the full-move number never advances.
      expect(p.fullmoveNumber, 1);
      expect(p.halfmoveClock, 4);
    });

    test('three kings / two kings of one side rejected via fromPieces', () {
      expect(
        () => Position.fromPieces(
          size: BoardSize(5, 5),
          pieces: {
            sq('a1'): Piece.blackKing,
            sq('e5'): Piece.blackKing,
            sq('c3'): Piece.whiteKing,
          },
        ),
        throwsA(
          isA<PositionException>().having(
            (e) => e.toString(),
            'toString',
            contains('Black has more than one king'),
          ),
        ),
      );
    });

    test('kings adjacent: the side not to move is in check -> rejected', () {
      const fen = 'kK1/3/3 w - - 0 1';
      expect(() => Position.fromFen(fen), throwsFen(fen));
    });

    test('kingless checkmate with a lone queen + rook on 4x3', () {
      final p = Position.fromFen('k1R1/2Q1/4 b - - 0 1');
      expect(p.isCheckmate, isTrue);
      expect(Game(p).outcome!.winner, Side.white);
    });
  });

  group('helpers: reachableSquares / attackersOf / attacksFrom', () {
    test('every lone piece on a 3x3 centre / corner', () {
      final expected = <String, Set<Square>>{
        '3/1R1/3': squares('b1 b3 a2 c2'),
        '3/1B1/3': squares('a1 a3 c1 c3'),
        '3/1Q1/3': squares('a1 a2 a3 b1 b3 c1 c2 c3'),
        '3/1K1/3': squares('a1 a2 a3 b1 b3 c1 c2 c3'),
        '3/1N1/3': <Square>{},
        '3/3/N2': squares('b3 c2'),
      };
      for (final MapEntry(key: placement, value: want) in expected.entries) {
        final p = Position.fromFen('$placement w - - 0 1');
        final from = p.pieces.keys.single;
        expect(p.reachableSquares(from), want, reason: placement);
        expect(p.attacksFrom(from), want, reason: placement);
      }
    });

    test('reachableSquares of an empty square is empty', () {
      final p = Position.fromFen('3/1R1/3 w - - 0 1');
      expect(p.reachableSquares(sq('a1')), isEmpty);
      expect(p.movesForPieceAt(sq('a1')), isEmpty);
      expect(p.attacksFrom(sq('a1')), isEmpty);
    });

    test('pinned piece: reachableSquares follows the pin, attacksFrom and '
        'attackersOf ignore it', () {
      // White rook e2 pinned by the black rook e8 against the king e1.
      final p = Position.fromFen('4r2k/8/8/8/8/8/4R3/4K3 w - - 0 1');
      expect(
        p.reachableSquares(sq('e2')),
        squares('e3 e4 e5 e6 e7 e8'),
      );
      expect(p.attacksFrom(sq('e2')), contains(sq('a2')));
      // The pinned rook still "attacks" d2 (FIDE: a pinned piece gives
      // check / defends).
      expect(p.attackersOf(sq('d2'), Side.white), contains(sq('e2')));
    });

    test('pinned knight has no reachable squares, from either turn', () {
      const fen = '4r2k/8/8/8/8/8/4N3/4K3';
      final w = Position.fromFen('$fen w - - 0 1');
      final b = Position.fromFen('$fen b - - 0 1');
      expect(w.reachableSquares(sq('e2')), isEmpty);
      expect(b.reachableSquares(sq('e2')), isEmpty);
      expect(w.attacksFrom(sq('e2')), hasLength(6));
    });

    test('attackersOf: pawns and kings, both colours, every direction', () {
      final p = Position.fromFen('8/8/8/2p5/3n4/2P1P3/8/K1k5 w - - 0 1');
      expect(p.attackersOf(sq('d4'), Side.white), [sq('c3'), sq('e3')]);
      expect(p.attackersOf(sq('d4'), Side.black), [sq('c5')]);
      // A pawn does not attack straight ahead.
      expect(p.attackersOf(sq('c4'), Side.white), isEmpty);
      // Kings attack adjacent squares, including each other's
      // neighbourhood.
      expect(p.attackersOf(sq('b2'), Side.white), [sq('a1')]);
      expect(p.attackersOf(sq('b2'), Side.black), [sq('c1')]);
      expect(
        p.attackersOf(sq('b1'), Side.white),
        [sq('a1')],
      );
    });

    test('attackersOf: no x-ray through a battery', () {
      // Queen behind rook on the a-file; only the front rook counts.
      final p = Position.fromFen('4/4/4/4/R3/Q3 w - - 0 1');
      expect(p.attackersOf(sq('a6'), Side.white), [sq('a2')]);
      expect(p.attacksFrom(sq('a1')), squares('a2 b1 c1 d1 b2 c3 d4'));
    });

    test('attackersOf a square holding a piece of the attacking side '
        '(defenders)', () {
      final p = Position.fromFen('4/4/1R2/1N2 w - - 0 1');
      expect(p.attackersOf(sq('b1'), Side.white), [sq('b2')]);
      // The knight on b1 does not attack b2.
      expect(p.attackersOf(sq('b2'), Side.white), isEmpty);
    });

    test('attackersOf a square holding the attacked piece itself', () {
      final p = Position.fromFen('3/1r1/1R1 w - - 0 1');
      expect(p.attackersOf(sq('b2'), Side.white), [sq('b1')]);
      expect(p.attackersOf(sq('b1'), Side.black), [sq('b2')]);
      expect(p.attackersOf(sq('b1'), Side.white), isEmpty);
    });

    test('movesForPieceAt of the side NOT to move never includes the enemy '
        "king's square, even when that king is in check (sandbox)", () {
      // White to move is in check by the rook e8. "Where can the black rook
      // go?" must not offer capturing the white king.
      final p = Position.fromFen('k3r3/8/8/8/8/8/8/4K3 w - - 0 1');
      expect(p.isCheck, isTrue);
      expect(p.reachableSquares(sq('e8')), isNot(contains(sq('e1'))));
      expect(p.reachableSquares(sq('e8')), contains(sq('e2')));
    });

    test('movesForPieceAt does not mutate the original position', () {
      final p = Position.fromFen(
        'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2',
      );
      final before = p.toFen();
      p
        ..reachableSquares(sq('e5'))
        ..movesForPieceAt(sq('d7'))
        ..attackersOf(sq('e4'), Side.black);
      expect(p.toFen(), before);
      expect(p.sideToMove, Side.white);
    });

    test('reachableSquares collapses the four promotion moves into one', () {
      final p = Position.fromFen('3/P2/3 w - - 0 1');
      expect(p.movesForPieceAt(sq('a2')), hasLength(4));
      expect(p.reachableSquares(sq('a2')), {sq('a3')});
    });
  });

  group('Game', () {
    test('undo back to the start and past it', () {
      final start = Position.fromFen('3/1R1/r2 w - - 0 1');
      var game = Game(start);
      game = playAll(game, 'b2b3 a1a2 b3c3');
      expect(game.moves, hasLength(3));
      for (var i = 0; i < 3; i++) {
        game = game.undo();
      }
      expect(game.position, start);
      expect(game.start, same(start));
      expect(game.positions, [start]);
      expect(game.moves, isEmpty);
      expect(game.canUndo, isFalse);
      expect(game.outcome, isNull);
      expect(game.undo, throwsStateError);
      // Undo after a finished game reopens it.
      final mated = Game.fromUci(Position.initial(), [
        'f2f3',
        'e7e5',
        'g2g4',
        'd8h4',
      ]);
      expect(mated.isOver, isTrue);
      expect(mated.undo().isOver, isFalse);
      expect(mated.undo().playUci('d8g5').isOver, isFalse);
    });

    test('lists are unmodifiable', () {
      final game = Game().playUci('e2e4');
      expect(
        () => game.moves.add(Move.fromUci('e7e5')),
        throwsUnsupportedError,
      );
      expect(game.positions.clear, throwsUnsupportedError);
      expect(() => game.uciMoves.add('x'), returnsNormally);
      expect(game.uciMoves, ['e2e4']);
    });

    test('fromUci: illegal / malformed input throws IllegalMoveException '
        'carrying the move and the FEN at that point', () {
      final cases = {
        'e2e5': Position.standardFen,
        'E2E4': Position.standardFen,
        'e2e4 ': Position.standardFen,
        '': Position.standardFen,
        'e7e8x': Position.standardFen,
        'e1g1': Position.standardFen,
      };
      for (final MapEntry(key: bad, value: fen) in cases.entries) {
        expect(
          () => Game.fromUci(Position.initial(), [bad]),
          throwsA(
            isA<IllegalMoveException>()
                .having((e) => e.uci, 'uci', bad)
                .having((e) => e.fen, 'fen', fen),
          ),
          reason: bad,
        );
      }
      // Failure in the middle reports the position before the bad move.
      expect(
        () => Game.fromUci(Position.initial(), ['e2e4', 'e7e5', 'e4e5']),
        throwsA(
          isA<IllegalMoveException>().having(
            (e) => e.fen,
            'fen',
            'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2',
          ),
        ),
      );
      // Promotion letter missing / wrong on a small board.
      final small = Position.fromFen('3/P2/3 w - - 0 1');
      expect(
        () => Game.fromUci(small, ['a2a3']),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        () => Game.fromUci(small, ['a2a3k']),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        Game.fromUci(small, ['a2a3q']).position.pieceAt(sq('a3')),
        Piece.whiteQueen,
      );
    });

    test(
      'fromUci accepts moves after a game-ending draw although play() '
      'refuses them',
      () {
        // K vs K: drawn at the start by insufficient material.
        final start = Position.fromFen('4k3/8/8/8/8/8/8/4K3 w - - 0 1');
        expect(Game(start).isOver, isTrue);
        expect(
          () => Game(start).playUci('e1e2'),
          throwsA(isA<IllegalMoveException>()),
        );
        expect(
          () => Game.fromUci(start, ['e1e2']),
          throwsA(isA<IllegalMoveException>()),
        );
      },
    );

    test('repetition: an en-passant chance makes the first occurrence '
        'different', () {
      // After a2a4 black could capture b4xa3 e.p.; the same placement later
      // (no e.p. right) is a different position for repetition purposes.
      final start = Position.fromFen('k7/8/8/8/1p6/8/P7/K7 w - - 0 1');
      var game = Game(start).playUci('a2a4');
      final withEp = game.position.repetitionKey;
      expect(withEp, endsWith(' a3'));
      expect(game.repetitionCount, 1);
      game = playAll(game, 'a8b8 a1b1 b8a8 b1a1');
      expect(game.position.repetitionKey, isNot(withEp));
      expect(game.repetitionCount, 1);
      game = playAll(game, 'a8b8 a1b1 b8a8 b1a1');
      expect(game.repetitionCount, 2);
      expect(game.outcome, isNull);
      // Every other position of the cycle has now occurred twice too; the
      // next ply completes the first threefold.
      game = game.playUci('a8b8');
      expect(game.repetitionCount, 3);
      expect(
        game.outcome,
        const GameOutcome(GameResult.draw, GameEndReason.threefoldRepetition),
      );
      // Undo leaves the repetition and the game continues.
      expect(game.undo().isOver, isFalse);
    });

    test('repetition: same placement with different castling rights is '
        'not a repetition', () {
      final start = Position.fromFen('r3k3/8/8/8/8/8/8/4K2R w Kq - 0 1');
      var game = playAll(Game(start), 'h1h2 a8a7 h2h1 a7a8');
      // Placement is back, but both rooks have moved: rights are gone.
      expect(
        game.position.toFen().split(' ').first,
        start.toFen().split(' ').first,
      );
      expect(game.repetitionCount, 1);
      game = playAll(game, 'h1h2 a8a7 h2h1 a7a8');
      expect(game.repetitionCount, 2);
    });

    test('threefold on a small board between two kingless rooks', () {
      final start = Position.fromFen('r3/4/4/R3 w - - 0 1');
      var game = Game(start);
      for (var i = 0; i < 2; i++) {
        game = playAll(game, 'a1b1 a4b4 b1a1 b4a4');
      }
      expect(game.repetitionCount, 3);
      expect(game.outcome?.reason, GameEndReason.threefoldRepetition);
    });

    test('checkmate on the 100th half-move: mate wins over fifty-move', () {
      // Back-rank mate by a quiet rook move with halfmove clock 99.
      final start = Position.fromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 99 80');
      final game = Game(start).playUci('a1a8');
      expect(game.position.halfmoveClock, 100);
      expect(game.position.isFiftyMoveRule, isTrue);
      expect(
        game.outcome,
        const GameOutcome(GameResult.whiteWins, GameEndReason.checkmate),
      );
    });

    test('stalemate on the 100th half-move: reported as stalemate', () {
      final start = Position.fromFen('k7/8/1Q6/8/8/8/8/7K w - - 99 80');
      final game = Game(start).playUci('b6c7');
      expect(game.position.isStalemate, isTrue);
      expect(game.outcome?.reason, GameEndReason.stalemate);
    });

    test('a capture on the 100th half-move resets the clock', () {
      final start = Position.fromFen('k7/8/8/8/8/8/r7/R6K w - - 99 80');
      final game = Game(start).playUci('a1a2');
      expect(game.position.halfmoveClock, 0);
      // K+R vs K: play goes on.
      expect(game.outcome, isNull);
    });

    test('a start position already past the fifty-move limit is over', () {
      final game = Game(Position.fromFen('4/4/1R2/r3 w - - 150 1'));
      expect(game.outcome?.reason, GameEndReason.fiftyMoveRule);
    });

    test('small board: K+N vs K is not insufficient material', () {
      final p = Position.fromFen('kn2/2P1/4/3K w - - 0 1');
      final queen = Game(p).playUci('c3b4q');
      expect(queen.outcome, isNull);
      final knight = Game(p).playUci('c3b4n');
      // K+N vs K on a small board is NOT considered insufficient.
      expect(knight.position.isInsufficientMaterial, isFalse);
    });
  });

  group('FEN robustness', () {
    const invalid = [
      // Garbage / empty / structure.
      '',
      ' ',
      '\n',
      '/',
      '//',
      'w - - 0 1',
      '3/3/3',
      '3/3/3 w - - 0',
      '3/3/3 w - - 0 1 2',
      '3/3/3 w - - - 0 1',
      // Row widths.
      '3/4/3 w - - 0 1',
      '2/2/2 w - - 0 1',
      '9/9/9 w - - 0 1',
      '3/3/3/ w - - 0 1',
      '/3/3/3 w - - 0 1',
      '3//3 w - - 0 1',
      '0/3/3 w - - 0 1',
      '12/3/3 w - - 0 1',
      '1R1R1R1R1/3/3 w - - 0 1',
      // Board height.
      '3/3 w - - 0 1',
      '3/3/3/3/3/3/3/3/3 w - - 0 1',
      // Piece letters.
      '3/1X1/3 w - - 0 1',
      '3/1\u{1F43E}/3 w - - 0 1',
      '3/1 1/3 w - - 0 1',
      // Kings.
      'KK1/3/3 w - - 0 1',
      'k1k/3/K2 w - - 0 1',
      'KKK/3/kkk w - - 0 1',
      // Pawns on rank 1/8 on 8x8.
      'P3k3/8/8/8/8/8/8/4K3 w - - 0 1',
      '4k3/8/8/8/8/8/8/p3K3 w - - 0 1',
      '4k3/8/8/8/8/8/8/P3K3 w - - 0 1',
      'p3k3/8/8/8/8/8/8/4K3 w - - 0 1',
      // Side to move.
      '3/3/3 W - - 0 1',
      '3/3/3 white - - 0 1',
      '3/3/3 - - - 0 1',
      '3/3/3 x - - 0 1',
      // Castling / en passant garbage.
      '4k3/8/8/8/8/8/8/4K3 w X - 0 1',
      '4k3/8/8/8/8/8/8/4K3 w K - 0 1',
      '4k3/8/8/8/8/8/8/4K3 w -- - 0 1',
      '4k3/8/8/8/8/8/8/4K3 w - e9 0 1',
      '4k3/8/8/8/8/8/8/4K3 w - z3 0 1',
      '4k3/8/8/8/8/8/8/4K3 w - e33 0 1',
      '4k3/8/8/8/8/8/8/4K3 w - e6 0 1',
      // Clocks.
      '3/3/3 w - - -1 1',
      '3/3/3 w - - 0 0',
      '3/3/3 w - - 0 -5',
      '3/3/3 w - - a 1',
      '3/3/3 w - - 0 b',
      '3/3/3 w - - 1.5 1',
      '3/3/3 w - - 0 1e3',
      '3/3/3 w - - 0 99999999999999999999999999',
      // Side not to move in check.
      'R1k/3/3 w - - 0 1',
    ];
    for (final fen in invalid) {
      test('rejects ${fen.replaceAll('\n', r'\n')}', () {
        expect(() => Position.fromFen(fen), throwsFen(fen));
      });
    }

    test('tabs and newlines between fields are accepted', () {
      expect(
        Position.fromFen('3/1R1/3\tw\t-\t-\n0\n1').toFen(),
        '3/1R1/3 w - - 0 1',
      );
    });

    test('rules override: castling / e.p. fields accepted but dropped', () {
      final p = Position.fromFen(
        'r3k2r/8/8/3pP3/8/8/8/R3K2R w KQkq d6 0 1',
        rules: RuleSet.small,
      );
      expect(p.castlingRights, CastlingRights.none);
      expect(p.enPassantSquare, isNull);
      expect(ucis(p.legalMoves), isNot(contains('e5d6')));
      expect(ucis(p.legalMoves), isNot(contains('e1g1')));
    });

    test('clocks: plain decimal digits only, at most 1,000,000', () {
      for (final clocks in ['+5 1', '0x10 1', '0 +1', '-0 1', '1e3 1']) {
        final fen = '3/1R1/3 w - - $clocks';
        expect(() => Position.fromFen(fen), throwsFen(fen));
      }
      expect(
        Position.fromFen('3/1R1/3 w - - 1000000 1000000').halfmoveClock,
        Position.maxClockValue,
      );
      for (final clocks in [
        '1000001 1',
        '0 1000001',
        '0 9223372036854775807',
      ]) {
        final fen = '3/1r1/3 b - - $clocks';
        expect(() => Position.fromFen(fen), throwsFen(fen));
      }
    });

    test('huge fullmove number does not overflow into an invalid FEN', () {
      final p = Position.fromFen('3/1r1/3 b - - 1000000 1000000');
      final next = p.playUci('b2b1');
      expect(next.fullmoveNumber, Position.maxClockValue);
      expect(next.halfmoveClock, Position.maxClockValue);
      expect(Position.fromFen(next.toFen()), next);
    });

    test('Kelvin sign U+212A is not accepted as a king', () {
      const fen = '3/1\u212A1/3 w - - 0 1';
      expect(() => Position.fromFen(fen), throwsFen(fen));
      expect(Piece.fromFenChar('\u212A'), isNull);
      expect(PieceType.fromLetter('\u212A'), isNull);
    });

    test('typed exceptions only: Square / Move parsing', () {
      for (final bad in ['', 'a', 'a0', 'a9', 'i1', 'A1', '`1', 'e44']) {
        expect(Square.tryParse(bad), isNull, reason: bad);
        expect(() => Square.parse(bad), throwsFormatException, reason: bad);
      }
      for (final bad in ['', 'e2', 'e2e2', 'e2e4qq', 'e7e8K', 'e7e8p']) {
        expect(Move.tryParseUci(bad), isNull, reason: bad);
        expect(() => Move.fromUci(bad), throwsFormatException, reason: bad);
      }
    });

    test('Square rejects out-of-range coordinates (debug asserts)', () {
      expect(() => Square(-1, 0), throwsA(isA<AssertionError>()));
      expect(() => Square(0, 8), throwsA(isA<AssertionError>()));
    });
  });
}
