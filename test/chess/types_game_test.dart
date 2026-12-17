import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  group('types', () {
    test('Side', () {
      expect(Side.white.opposite, Side.black);
      expect(Side.black.opposite, Side.white);
    });

    test('PieceType and Piece', () {
      expect(PieceType.fromLetter('N'), PieceType.knight);
      expect(PieceType.fromLetter('x'), isNull);
      expect(Piece.fromFenChar('Q'), Piece.whiteQueen);
      expect(Piece.fromFenChar('k'), Piece.blackKing);
      expect(Piece.fromFenChar('kk'), isNull);
      expect(Piece.fromFenChar('?'), isNull);
      expect(Piece.blackBishop.fenChar, 'b');
      expect(Piece.whiteRook.toString(), 'Piece(R)');
      final pawn = Piece.fromFenChar('P')!;
      expect(pawn, Piece.whitePawn);
      expect(pawn.hashCode, Piece.whitePawn.hashCode);
      final all = {
        Piece.whitePawn,
        Piece.whiteKnight,
        Piece.whiteBishop,
        Piece.whiteRook,
        Piece.whiteQueen,
        Piece.whiteKing,
        Piece.blackPawn,
        Piece.blackKnight,
        Piece.blackBishop,
        Piece.blackRook,
        Piece.blackQueen,
        Piece.blackKing,
      };
      expect(all.length, 12);
    });

    test('Square', () {
      final e4 = Square.parse('e4');
      expect(e4.file, 4);
      expect(e4.rank, 3);
      expect(e4.name, 'e4');
      expect(e4.toString(), 'e4');
      expect(sq('a1').isDark, isTrue);
      expect(sq('h1').isDark, isFalse);
      expect(sq('a1').compareTo(sq('b1')), lessThan(0));
      expect(sq('a2').compareTo(sq('h1')), greaterThan(0));
      expect(Square.tryParse('e44'), isNull);
      expect(Square.tryParse('z1'), isNull);
      expect(() => Square.parse('i9'), throwsFormatException);
      expect(const Square(4, 3), e4);
      expect(const Square(4, 3).hashCode, e4.hashCode);
    });

    test('BoardSize', () {
      final size = BoardSize(4, 6);
      expect(size.squareCount, 24);
      expect(size.isStandard, isFalse);
      expect(BoardSize.standard.isStandard, isTrue);
      expect(BoardSize(8, 8), BoardSize.standard);
      expect(BoardSize(8, 8).hashCode, BoardSize.standard.hashCode);
      expect(size.toString(), '4x6');
      expect(size.contains(sq('d6')), isTrue);
      expect(size.contains(sq('e1')), isFalse);
      expect(size.contains(sq('a7')), isFalse);
      expect(size.squares.length, 24);
      expect(size.squares.first, sq('a1'));
      expect(size.squares.last, sq('d6'));
      expect(() => BoardSize(2, 5), throwsArgumentError);
      expect(() => BoardSize(5, 9), throwsArgumentError);
    });

    test('RuleSet', () {
      expect(RuleSet.defaultFor(BoardSize.standard), RuleSet.standard);
      expect(RuleSet.defaultFor(BoardSize(5, 5)), RuleSet.small);
      final custom = RuleSet.small.copyWith(allowPawnDoubleStep: true);
      expect(custom.allowPawnDoubleStep, isTrue);
      expect(custom.allowCastling, isFalse);
      expect(custom == RuleSet.small, isFalse);
      expect(RuleSet.standard.copyWith(), RuleSet.standard);
      expect(
        RuleSet.standard.copyWith().hashCode,
        RuleSet.standard.hashCode,
      );
      expect(custom.toString(), contains('doubleStep: true'));
    });

    test('CastlingRights', () {
      expect(CastlingRights.all.fen, 'KQkq');
      expect(CastlingRights.none.fen, '-');
      expect(
        const CastlingRights(whiteKingSide: true, blackKingSide: true).fen,
        'Kk',
      );
      expect(
        const CastlingRights(whiteQueenSide: true),
        const CastlingRights(whiteQueenSide: true),
      );
      expect(
        const CastlingRights(whiteQueenSide: true).hashCode,
        const CastlingRights(whiteQueenSide: true).hashCode,
      );
      expect(CastlingRights.all == CastlingRights.none, isFalse);
      expect(CastlingRights.all.toString(), 'CastlingRights(KQkq)');
    });

    test('exceptions', () {
      expect(const PositionException('bad').toString(), contains('bad'));
      expect(const PositionException('bad').message, 'bad');
    });
  });

  group('Position', () {
    test('value equality and hash', () {
      final a = Position.initial().playUci('g1f3').playUci('g8f6');
      final b = Position.initial().playUci('g1f3').playUci('g8f6');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == Position.initial(), isFalse);
      final back = a.playUci('f3g1').playUci('f6g8');
      // Same placement, different clocks: not equal but same repetition key.
      expect(back == Position.initial(), isFalse);
      expect(back.repetitionKey, Position.initial().repetitionKey);
      expect(
        Position.fromFen('3/1R1/3 w - - 0 1') ==
            Position.fromFen(
              '3/1R1/3 w - - 0 1',
              rules: RuleSet.small.copyWith(allowPawnDoubleStep: true),
            ),
        isFalse,
      );
      expect(
        Position.fromFen('3/1R1/3 w - - 0 1') ==
            Position.fromFen('3/1r1/3 w - - 0 1'),
        isFalse,
      );
    });

    test('play does not mutate the original', () {
      final start = Position.initial();
      final after = start.playUci('e2e4');
      expect(start.pieceAt(sq('e2')), Piece.whitePawn);
      expect(after.pieceAt(sq('e4')), Piece.whitePawn);
      expect(after.sideToMove, Side.black);
      expect(after.enPassantSquare, sq('e3'));
      expect(after.fullmoveNumber, 1);
      expect(after.playUci('e7e5').fullmoveNumber, 2);
      expect(start.toFen(), Position.standardFen);
    });

    test('legalMoves list is unmodifiable', () {
      expect(
        () => Position.initial().legalMoves.add(Move.fromUci('a2a3')),
        throwsUnsupportedError,
      );
    });

    test('fromPieces', () {
      final p = Position.fromPieces(
        size: BoardSize(5, 5),
        pieces: {sq('a1'): Piece.whiteKing, sq('e5'): Piece.blackKing},
        sideToMove: Side.black,
        halfmoveClock: 3,
        fullmoveNumber: 9,
      );
      expect(p.toFen(), '4k/5/5/5/K4 b - - 3 9');
      expect(p.hasKing(Side.white), isTrue);
      expect(p.kingOf(Side.white), sq('a1'));
      expect(p.pieceAt(sq('c3')), isNull);
    });

    test('fromPieces validation', () {
      void bad(Map<Square, Piece> pieces, {int half = 0, int full = 1}) =>
          expect(
            () => Position.fromPieces(
              size: BoardSize(4, 4),
              pieces: pieces,
              halfmoveClock: half,
              fullmoveNumber: full,
            ),
            throwsA(isA<PositionException>()),
          );
      bad({sq('e1'): Piece.whiteRook});
      bad({sq('a1'): Piece.whiteKing, sq('d4'): Piece.whiteKing});
      bad({sq('a1'): Piece.blackKing, sq('d4'): Piece.blackKing});
      bad({sq('a4'): Piece.whitePawn});
      bad({sq('a1'): Piece.blackPawn});
      bad({sq('a1'): Piece.whiteRook, sq('a4'): Piece.blackKing});
      bad({}, half: -1);
      bad({}, full: 0);
    });
  });

  group('Game', () {
    test('UCI export and rebuild', () {
      final moves = ['e2e4', 'e7e5', 'g1f3', 'b8c6', 'f1c4', 'g8f6', 'e1g1'];
      final game = Game.fromUci(Position.initial(), moves);
      expect(game.uciMoves, moves);
      expect(game.moves.length, 7);
      expect(game.positions.length, 8);
      expect(game.start, Position.initial());
      expect(Game.fromUci(game.start, game.uciMoves).position, game.position);
      expect(
        game.position.toFen(),
        'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQ1RK1 b kq - 5 4',
      );
    });

    test('rebuild rejects malformed or illegal moves', () {
      expect(
        () => Game.fromUci(Position.initial(), ['e2e4', 'oops']),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        () => Game.fromUci(Position.initial(), ['e2e4', 'e2e4']),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        () => Game().playUci('???'),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('undo', () {
      final game = Game();
      expect(game.canUndo, isFalse);
      expect(game.undo, throwsStateError);
      final g1 = game.playUci('e2e4');
      final g2 = g1.playUci('e7e5');
      expect(g2.canUndo, isTrue);
      final back = g2.undo();
      expect(back.position, g1.position);
      expect(back.uciMoves, ['e2e4']);
      expect(back.undo().position, Position.initial());
      // The original game is untouched.
      expect(g2.uciMoves, ['e2e4', 'e7e5']);
    });

    test('game on a small board without kings', () {
      final game = Game(
        Position.fromFen('n3/4/1R2/4 w - - 0 1'),
      ).playUci('b2b4');
      expect(game.outcome, isNull);
      expect(game.position.sideToMove, Side.black);
      // A side left with nothing to move counts as stalemate.
      final lone = Game(
        Position.fromFen('4/4/1R2/4 w - - 0 1'),
      ).playUci('b2b4');
      expect(lone.outcome!.reason, GameEndReason.stalemate);
    });

    test('GameOutcome', () {
      const outcome = GameOutcome(GameResult.draw, GameEndReason.stalemate);
      expect(outcome.winner, isNull);
      expect(outcome.toString(), 'GameOutcome(draw, stalemate)');
      expect(
        outcome.hashCode,
        const GameOutcome(GameResult.draw, GameEndReason.stalemate).hashCode,
      );
    });
  });
}
