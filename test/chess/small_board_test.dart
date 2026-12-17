import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

Set<String> ucis(Position p) => {for (final m in p.legalMoves) m.uci};

Square sq(String name) => Square.parse(name);

Set<Square> squares(String names) => {
  for (final n in names.split(' ')) sq(n),
};

void main() {
  group('single piece, no kings', () {
    test('rook on 3x3', () {
      final p = Position.fromFen('3/1R1/3 w - - 0 1');
      expect(p.size, BoardSize(3, 3));
      expect(p.rules, RuleSet.small);
      expect(p.hasKing(Side.white), isFalse);
      expect(p.isCheck, isFalse);
      expect(ucis(p), {'b2a2', 'b2c2', 'b2b1', 'b2b3'});
    });

    test('knight on 4x4', () {
      final p = Position.fromFen('4/4/4/N3 w - - 0 1');
      expect(p.reachableSquares(sq('a1')), squares('b3 c2'));
    });

    test('bishop on 5x5', () {
      final p = Position.fromFen('5/5/2B2/5/5 w - - 0 1');
      expect(
        p.reachableSquares(sq('c3')),
        squares('a1 b2 d4 e5 a5 b4 d2 e1'),
      );
    });

    test('rook on 4 files x 6 ranks', () {
      final p = Position.fromFen('4/4/4/4/4/R3 w - - 0 1');
      expect(p.size.files, 4);
      expect(p.size.ranks, 6);
      expect(p.reachableSquares(sq('a1')), squares('b1 c1 d1 a2 a3 a4 a5 a6'));
      expect(p.toFen(), '4/4/4/4/4/R3 w - - 0 1');
    });

    test('queen and king on 3x5 via fromPieces', () {
      final p = Position.fromPieces(
        size: BoardSize(3, 5),
        pieces: {sq('b3'): Piece.whiteQueen},
      );
      expect(p.reachableSquares(sq('b3')).length, 4 + 2 + 4);
      expect(p.toFen(), '3/3/1Q1/3/3 w - - 0 1');
    });

    test('a kingless side may leave pieces hanging and capture freely', () {
      final p = Position.fromFen('n2/3/1R1 w - - 0 1');
      expect(ucis(p), {'b1a1', 'b1c1', 'b1b2', 'b1b3'});
      final black = p.withSideToMove(Side.black);
      expect(ucis(black), {'a3b1', 'a3c2'});
      final after = black.playUci('a3b1');
      expect(after.pieces, {sq('b1'): Piece.blackKnight});
      expect(after.isStalemate, isTrue);
    });

    test('"where can it go" works for the side not to move', () {
      final p = Position.fromFen('4/1n2/4/R3 w - - 0 1');
      expect(p.legalMovesFrom(sq('b3')), isEmpty);
      expect(p.reachableSquares(sq('b3')), squares('a1 c1 d2 d4'));
      expect(p.movesForPieceAt(sq('c3')), isEmpty);
      expect(p.withSideToMove(Side.white), same(p));
    });
  });

  group('pawns on small boards', () {
    test('pawn promotes on the last rank of 5x5', () {
      final p = Position.fromFen('5/P4/5/5/5 w - - 0 1');
      expect(ucis(p), {'a4a5q', 'a4a5r', 'a4a5b', 'a4a5n'});
      final after = p.playUci('a4a5q');
      expect(after.pieceAt(sq('a5')), Piece.whiteQueen);
      expect(after.toFen(), 'Q4/5/5/5/5 b - - 0 1');
    });

    test('black pawn promotes on rank 1 of 4x4', () {
      final p = Position.fromFen('4/4/1p2/4 b - - 0 1');
      expect(ucis(p), {'b2b1q', 'b2b1r', 'b2b1b', 'b2b1n'});
    });

    test('no double step by default; allowed when enabled', () {
      const fen = '5/5/5/P4/5 w - - 0 1';
      expect(ucis(Position.fromFen(fen)), {'a2a3'});
      final p = Position.fromFen(
        fen,
        rules: RuleSet.small.copyWith(allowPawnDoubleStep: true),
      );
      expect(ucis(p), {'a2a3', 'a2a4'});
      // Never en passant off 8x8, even if enabled.
      final after = Position.fromFen(
        '5/1p3/5/P4/5 w - - 0 1',
        rules: RuleSet.standard,
      ).playUci('a2a4');
      expect(after.enPassantSquare, isNull);
      expect(ucis(after), isNot(contains('b4a3')));
    });

    test('double step never lands on the promotion rank (4 ranks)', () {
      final p = Position.fromFen(
        '4/4/P3/4 w - - 0 1',
        rules: RuleSet.small.copyWith(allowPawnDoubleStep: true),
      );
      expect(ucis(p), {'a2a3'});
    });

    test('pawn on its own first rank is allowed on small boards', () {
      final p = Position.fromFen('4/4/4/P3 w - - 0 1');
      expect(ucis(p), {'a1a2'});
    });
  });

  group('one king', () {
    test('only the side with a king obeys check rules', () {
      final quiet = Position.fromFen('4k/R4/5/5/5 b - - 0 1');
      expect(quiet.isCheck, isFalse);
      expect(ucis(quiet), {'e5d5'});
      final check = Position.fromFen('R3k/5/5/5/5 b - - 0 1');
      expect(check.isCheck, isTrue);
      expect(ucis(check), {'e5d4', 'e5e4'});
      expect(check.withSideToMove(Side.white).isCheck, isFalse);
    });

    test('kings are never capturable, even in sandbox positions', () {
      final white = Position.fromFen(
        'k2/3/R2 b - - 0 1',
      ).withSideToMove(Side.white);
      expect(white.isLegal(Move.fromUci('a1a3')), isFalse);
      expect(white.reachableSquares(sq('a1')), squares('a2 b1 c1'));
      final black = Position.fromFen(
        'K2/3/r2 w - - 0 1',
      ).withSideToMove(Side.black);
      expect(black.reachableSquares(sq('a1')), squares('a2 b1 c1'));
      // Knight and pawn targets, too.
      final p = Position.fromFen('4/1k2/4/N1P1 b - - 0 1');
      expect(p.reachableSquares(sq('a1')), squares('c2'));
      final q = Position.fromFen('4/4/1k2/N1P1 b - - 0 1');
      expect(q.reachableSquares(sq('a1')), squares('b3 c2'));
      expect(q.reachableSquares(sq('c1')), squares('c2'));
    });

    test('checkmate by a kingless side on 3x3', () {
      final p = Position.fromFen('k1R/2R/3 b - - 0 1');
      expect(p.isCheckmate, isTrue);
      expect(
        Game(p).outcome,
        const GameOutcome(GameResult.whiteWins, GameEndReason.checkmate),
      );
    });

    test('stalemate on 3x3', () {
      final p = Position.fromFen('k2/2R/1R1 b - - 0 1');
      expect(p.isStalemate, isTrue);
    });

    test('kingless side never gets mated; no moves = stalemate', () {
      final p = Position.fromFen('3/1p1/1K1 b - - 0 1');
      expect(p.isCheck, isFalse);
      expect(p.legalMoves, isEmpty);
      expect(p.isStalemate, isTrue);
    });
  });

  group('helpers', () {
    test('attackersOf counts threats', () {
      final p = Position.fromFen('4B/5/2n2/1P3/2R2 w - - 0 1');
      expect(p.attackersOf(sq('c3'), Side.white), [
        sq('c1'),
        sq('b2'),
        sq('e5'),
      ]);
      expect(p.attackersOf(sq('c3'), Side.black), isEmpty);
      expect(p.isAttacked(sq('a4'), Side.black), isTrue);
      expect(p.isAttacked(sq('a3'), Side.black), isFalse);
    });

    test('attackersOf finds every piece kind', () {
      final p = Position.fromFen('4k3/8/8/2n5/3Pp3/2KQ4/8/3r1b2 w - - 0 1');
      expect(
        p.attackersOf(sq('d3'), Side.black).map((s) => s.name).toSet(),
        {'d1', 'e4', 'c5', 'f1'},
      );
      expect(
        p.attackersOf(sq('d4'), Side.white).map((s) => s.name).toSet(),
        {'c3', 'd3'},
      );
      final q = Position.fromFen('4k3/8/8/8/8/2qK4/8/8 w - - 0 1');
      expect(q.attackersOf(sq('d3'), Side.black), [sq('c3')]);
      expect(q.attackersOf(sq('c3'), Side.white), [sq('d3')]);
    });

    test('attacksFrom', () {
      final p = Position.initial();
      expect(p.attacksFrom(sq('a1')), squares('a2 b1'));
      expect(p.attacksFrom(sq('e2')), squares('d3 f3'));
      expect(p.attacksFrom(sq('e7')), squares('d6 f6'));
      expect(p.attacksFrom(sq('c1')), squares('b2 d2'));
      expect(p.attacksFrom(sq('g1')), squares('e2 f3 h3'));
      expect(p.attacksFrom(sq('e1')), squares('d1 d2 e2 f2 f1'));
      expect(p.attacksFrom(sq('d1')), squares('c1 c2 d2 e2 e1'));
      expect(p.attacksFrom(sq('e4')), isEmpty);
    });

    test('squares outside the board are rejected', () {
      final p = Position.fromFen('3/1R1/3 w - - 0 1');
      expect(() => p.pieceAt(sq('d4')), throwsArgumentError);
      expect(p.isLegal(Move(sq('b2'), sq('b4'))), isFalse);
    });
  });
}
