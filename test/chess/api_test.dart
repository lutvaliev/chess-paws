import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

Square sq(String name) => Square.parse(name);

Move uci(String s) => Move.fromUci(s);

void main() {
  group('Position.describe', () {
    test('quiet pawn move', () {
      final info = Position.initial().describe(uci('e2e4'));
      expect(info.move, uci('e2e4'));
      expect(info.piece, Piece.whitePawn);
      expect(info.capturedPiece, isNull);
      expect(info.capturedSquare, isNull);
      expect(info.isCapture, isFalse);
      expect(info.isCastling, isFalse);
      expect(info.rookFrom, isNull);
      expect(info.rookTo, isNull);
      expect(info.isEnPassant, isFalse);
      expect(info.isPromotion, isFalse);
      expect(info.givesCheck, isFalse);
    });

    test('castling both ways', () {
      final p = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
      final short = p.describe(uci('e1g1'));
      expect(short.isCastling, isTrue);
      expect(short.piece, Piece.whiteKing);
      expect(short.rookFrom, sq('h1'));
      expect(short.rookTo, sq('f1'));
      final long = p.withSideToMove(Side.black).describe(uci('e8c8'));
      expect(long.rookFrom, sq('a8'));
      expect(long.rookTo, sq('d8'));
    });

    test('en passant reports the captured pawn square', () {
      final p = Position.fromFen('4k3/8/8/8/3pP3/8/8/4K3 b - e3 0 1');
      final info = p.describe(uci('d4e3'));
      expect(info.isEnPassant, isTrue);
      expect(info.capturedPiece, Piece.whitePawn);
      expect(info.capturedSquare, sq('e4'));
      expect(info.isCapture, isTrue);
    });

    test('capture-promotion', () {
      final p = Position.fromFen('1r6/P7/8/8/8/8/8/k6K w - - 0 1');
      final info = p.describe(uci('a7b8q'));
      expect(info.isPromotion, isTrue);
      expect(info.piece, Piece.whitePawn);
      expect(info.capturedPiece, Piece.blackRook);
      expect(info.capturedSquare, sq('b8'));
    });

    test('givesCheck: direct, discovered, and by a kingless side', () {
      final fools = Game.fromUci(Position.initial(), ['f2f3', 'e7e5', 'g2g4']);
      expect(fools.position.describe(uci('d8h4')).givesCheck, isTrue);
      final discovered = Position.fromFen('3r4/8/8/8/3pP3/8/8/3K3k b - e3 0 1');
      expect(discovered.describe(uci('d4e3')).givesCheck, isTrue);
      final small = Position.fromFen('k3/4/4/1R2 w - - 0 1');
      expect(small.describe(uci('b1a1')).givesCheck, isTrue);
      expect(small.describe(uci('b1c1')).givesCheck, isFalse);
    });

    test('illegal move throws', () {
      expect(
        () => Position.initial().describe(uci('e2e5')),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        () => Position.fromFen('3/1R1/3 w - - 0 1').describe(uci('b2b5')),
        throwsA(isA<IllegalMoveException>()),
      );
    });
  });

  group('needsPromotionChoice', () {
    final p = Position.fromFen('1r6/P7/8/8/8/8/8/k6K w - - 0 1');

    test('true for promotion pushes and captures', () {
      expect(p.needsPromotionChoice(sq('a7'), sq('a8')), isTrue);
      expect(p.needsPromotionChoice(sq('a7'), sq('b8')), isTrue);
    });

    test('false for other or illegal moves and off-board squares', () {
      expect(p.needsPromotionChoice(sq('h1'), sq('h2')), isFalse);
      expect(p.needsPromotionChoice(sq('a7'), sq('a6')), isFalse);
      final small = Position.fromFen('5/P4/5/5/5 w - - 0 1');
      expect(small.needsPromotionChoice(sq('a4'), sq('a5')), isTrue);
      expect(small.needsPromotionChoice(sq('a4'), sq('h8')), isFalse);
      expect(small.needsPromotionChoice(sq('h8'), sq('a5')), isFalse);
    });
  });

  group('playKeepingTurn', () {
    test('same side keeps moving; clocks advance', () {
      final p = Position.fromFen('5/5/5/5/R4 w - - 0 1');
      final a = p.playKeepingTurn(uci('a1a3'));
      expect(a.sideToMove, Side.white);
      expect(a.halfmoveClock, 1);
      expect(a.fullmoveNumber, 2);
      final b = a.playKeepingTurn(uci('a3c3'));
      expect(b.fullmoveNumber, 3);
      expect(b.pieceAt(sq('c3')), Piece.whiteRook);
      expect(Position.fromFen(b.toFen()), b);
      final black = Position.fromFen(
        '5/5/2n2/5/5 b - - 0 1',
      ).playKeepingTurn(uci('c3e4'));
      expect(black.sideToMove, Side.black);
      expect(black.fullmoveNumber, 2);
    });

    test('pawn move resets the halfmove clock; no en-passant square', () {
      final p = Position.fromFen('4k3/8/8/8/8/8/4P3/4K3 w - - 7 1');
      final after = p.playKeepingTurn(uci('e2e4'));
      expect(after.halfmoveClock, 0);
      expect(after.enPassantSquare, isNull);
      expect(after.sideToMove, Side.white);
    });

    test('castling rights are updated', () {
      final p = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
      final after = p.playKeepingTurn(uci('e1g1'));
      expect(after.castlingRights.fen, 'kq');
      expect(after.pieceAt(sq('f1')), Piece.whiteRook);
    });

    test('opponent may be left in check, but its king is never captured', () {
      final p = Position.fromFen('k4/5/5/5/1R3 w - - 0 1');
      final after = p.playKeepingTurn(uci('b1a1'));
      expect(after.isAttacked(sq('a5'), Side.white), isTrue);
      expect(after.reachableSquares(sq('a1')), isNot(contains(sq('a5'))));
      expect(after.reachableSquares(sq('a1')), contains(sq('a4')));
    });

    test('illegal moves throw', () {
      expect(
        () => Position.initial().playKeepingTurn(uci('e7e5')),
        throwsA(isA<IllegalMoveException>()),
      );
    });
  });

  group('squares and validation', () {
    test('Square.tryCreate', () {
      expect(Square.tryCreate(0, 0), sq('a1'));
      expect(Square.tryCreate(7, 7), sq('h8'));
      expect(Square.tryCreate(-1, 0), isNull);
      expect(Square.tryCreate(0, -1), isNull);
      expect(Square.tryCreate(8, 0), isNull);
      expect(Square.tryCreate(0, 8), isNull);
    });

    test('off-board squares: ArgumentError for queries', () {
      final p = Position.fromFen('3/1R1/3 w - - 0 1');
      final off = sq('a4');
      expect(() => p.legalMovesFrom(off), throwsArgumentError);
      expect(() => p.movesForPieceAt(off), throwsArgumentError);
      expect(() => p.reachableSquares(off), throwsArgumentError);
      expect(() => p.attackersOf(off, Side.white), throwsArgumentError);
      expect(() => p.isAttacked(off, Side.white), throwsArgumentError);
      expect(() => p.attacksFrom(off), throwsArgumentError);
    });

    test('fromPieces rejects clocks above the maximum', () {
      expect(
        () => Position.fromPieces(
          size: BoardSize(3, 3),
          pieces: const {},
          fullmoveNumber: Position.maxClockValue + 1,
        ),
        throwsA(isA<PositionException>()),
      );
      expect(
        () => Position.fromPieces(
          size: BoardSize(3, 3),
          pieces: const {},
          halfmoveClock: Position.maxClockValue + 1,
        ),
        throwsA(isA<PositionException>()),
      );
    });

    test('pinned en-passant capture is not part of the repetition key', () {
      final p = Position.fromFen('8/8/8/KPp4r/8/8/8/4k3 w - c6 0 1');
      expect(p.enPassantSquare, sq('c6'));
      expect(p.isLegal(uci('b5c6')), isFalse);
      expect(p.repetitionKey, isNot(contains('c6')));
      expect(p.repetitionKey, endsWith(' -'));
    });

    test('Game.fromUci rejects moves after the game ended', () {
      final shuffle = ['g1f3', 'g8f6', 'f3g1', 'f6g8'];
      final drawn = Game.fromUci(Position.initial(), [...shuffle, ...shuffle]);
      expect(drawn.isThreefoldRepetition, isTrue);
      expect(
        () =>
            Game.fromUci(Position.initial(), [...shuffle, ...shuffle, 'e2e4']),
        throwsA(isA<IllegalMoveException>()),
      );
    });
  });
}
