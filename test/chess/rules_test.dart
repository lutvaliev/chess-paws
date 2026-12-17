import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

Set<String> ucis(Position p) => {for (final m in p.legalMoves) m.uci};

Square sq(String name) => Square.parse(name);

void main() {
  group('castling', () {
    const both = 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1';

    test('both sides available when path is clear and safe', () {
      final p = Position.fromFen(both);
      expect(ucis(p), containsAll(['e1g1', 'e1c1']));
      final black = Position.fromFen(both.replaceFirst(' w ', ' b '));
      expect(ucis(black), containsAll(['e8g8', 'e8c8']));
    });

    test('castling moves the rook and clears rights', () {
      final p = Position.fromFen(both).playUci('e1g1');
      expect(p.pieceAt(sq('g1')), Piece.whiteKing);
      expect(p.pieceAt(sq('f1')), Piece.whiteRook);
      expect(p.pieceAt(sq('h1')), isNull);
      expect(p.castlingRights.fen, 'kq');
      final q = p.playUci('e8c8');
      expect(q.pieceAt(sq('c8')), Piece.blackKing);
      expect(q.pieceAt(sq('d8')), Piece.blackRook);
      expect(q.pieceAt(sq('a8')), isNull);
      expect(q.castlingRights, CastlingRights.none);
      expect(q.toFen(), '2kr3r/8/8/8/8/8/8/R4RK1 w - - 2 2');
    });

    test('capturing a rook removes the matching right', () {
      final p = Position.fromFen(
        'r3k2r/8/8/8/8/8/6b1/R3K2R b KQkq - 0 1',
      ).playUci('g2h1');
      expect(p.castlingRights.fen, 'Qkq');
      expect(ucis(p), isNot(contains('e1g1')));
      expect(ucis(p), contains('e1c1'));
      // Rook-takes-rook: the mover loses Q, the victim loses q.
      final q = Position.fromFen(both).playUci('a1a8');
      expect(q.castlingRights.fen, 'Kk');
    });

    test('rook move removes only its side', () {
      final p = Position.fromFen(both).playUci('h1h2');
      expect(p.castlingRights.fen, 'Qkq');
    });

    test('king move removes both rights, even after returning', () {
      final p = Position.fromFen(
        both,
      ).playUci('e1f1').playUci('a8b8').playUci('f1e1').playUci('b8a8');
      expect(p.castlingRights.fen, 'k');
      expect(ucis(p), isNot(contains('e1g1')));
      expect(ucis(p), isNot(contains('e1c1')));
    });

    test('not through an attacked square', () {
      final p = Position.fromFen('r3k2r/8/8/8/8/8/5r2/R3K2R w KQkq - 0 1');
      expect(p.isCheck, isFalse);
      expect(ucis(p), isNot(contains('e1g1')));
      expect(ucis(p), contains('e1c1'));
    });

    test('not into check', () {
      final p = Position.fromFen('r3k2r/8/8/8/8/8/6r1/R3K2R w KQkq - 0 1');
      expect(ucis(p), isNot(contains('e1g1')));
      expect(ucis(p), contains('e1c1'));
    });

    test('not out of check', () {
      final p = Position.fromFen('r3k2r/8/8/8/4r3/8/8/R3K2R w KQkq - 0 1');
      expect(p.isCheck, isTrue);
      expect(ucis(p), isNot(contains('e1g1')));
      expect(ucis(p), isNot(contains('e1c1')));
    });

    test('queen side: attacked b1 is fine, occupied b1 is not', () {
      final attacked = Position.fromFen(
        'r3k2r/8/8/8/8/8/1r6/R3K2R w KQkq - 0 1',
      );
      expect(ucis(attacked), contains('e1c1'));
      final blocked = Position.fromFen('r3k2r/8/8/8/8/8/8/RN2K2R w KQkq - 0 1');
      expect(ucis(blocked), isNot(contains('e1c1')));
      expect(ucis(blocked), contains('e1g1'));
    });

    test('disabled by the rule set', () {
      final p = Position.fromFen(
        both,
        rules: RuleSet.standard.copyWith(allowCastling: false),
      );
      expect(p.castlingRights, CastlingRights.none);
      expect(ucis(p), isNot(contains('e1g1')));
    });
  });

  group('en passant', () {
    test('available right after a double step, then expires', () {
      final start = Position.fromFen('4k3/8/8/8/3p4/8/4P3/4K3 w - - 0 1');
      final p = start.playUci('e2e4');
      expect(p.enPassantSquare, sq('e3'));
      expect(ucis(p), contains('d4e3'));
      final captured = p.playUci('d4e3');
      expect(captured.pieceAt(sq('e4')), isNull);
      expect(captured.pieceAt(sq('e3')), Piece.blackPawn);
      expect(captured.halfmoveClock, 0);
      final later = p.playUci('e8d8').playUci('e1d1');
      expect(ucis(later), isNot(contains('d4e3')));
      expect(later.enPassantSquare, isNull);
    });

    test('horizontal pin: capture would expose the king', () {
      final p = Position.fromFen('8/8/8/K2pP2q/8/8/8/7k w - d6 0 1');
      expect(ucis(p), isNot(contains('e5d6')));
      expect(ucis(p), contains('e5e6'));
      final black = Position.fromFen('8/8/8/8/k2pP2R/8/8/7K b - e3 0 1');
      expect(ucis(black), isNot(contains('d4e3')));
    });

    test('capturing the checking pawn en passant', () {
      final p = Position.fromFen('8/8/8/5k2/3pP3/8/8/4K3 b - e3 0 1');
      expect(p.isCheck, isTrue);
      expect(ucis(p), contains('d4e3'));
    });

    test('en passant delivering a discovered check', () {
      final p = Position.fromFen('3r4/8/8/8/3pP3/8/8/3K3k b - e3 0 1');
      final after = p.playUci('d4e3');
      expect(after.isCheck, isTrue);
    });

    test('disabled by the rule set', () {
      final rules = RuleSet.standard.copyWith(allowEnPassant: false);
      final p = Position.fromFen(
        '4k3/8/8/8/3p4/8/4P3/4K3 w - - 0 1',
        rules: rules,
      ).playUci('e2e4');
      expect(p.enPassantSquare, isNull);
      expect(ucis(p), isNot(contains('d4e3')));
      final parsed = Position.fromFen(
        '8/8/8/5k2/3pP3/8/8/4K3 b - e3 0 1',
        rules: rules,
      );
      expect(parsed.enPassantSquare, isNull);
    });
  });

  group('promotion', () {
    const fen = '1r6/P7/8/8/8/8/8/k6K w - - 0 1';

    test('push and capture to every piece', () {
      final p = Position.fromFen(fen);
      final pawnMoves = {for (final m in p.legalMovesFrom(sq('a7'))) m.uci};
      expect(pawnMoves, {
        for (final to in ['a8', 'b8'])
          for (final piece in 'qrbn'.split('')) 'a7$to$piece',
      });
      for (final type in PieceType.promotionTypes) {
        final after = p.play(Move(sq('a7'), sq('b8'), promotion: type));
        expect(after.pieceAt(sq('b8')), Piece(Side.white, type));
        expect(after.pieceAt(sq('a7')), isNull);
      }
    });

    test('promotion piece is required and only on the last rank', () {
      final p = Position.fromFen(fen);
      expect(p.isLegal(Move(sq('a7'), sq('a8'))), isFalse);
      expect(
        () => p.play(Move(sq('a7'), sq('a8'))),
        throwsA(isA<IllegalMoveException>()),
      );
      expect(
        p.isLegal(Move(sq('h1'), sq('h2'), promotion: PieceType.queen)),
        isFalse,
      );
    });

    test('black promotes on rank 1', () {
      final p = Position.fromFen('7k/8/8/8/8/8/p7/7K b - - 0 1');
      final after = p.playUci('a2a1n');
      expect(after.pieceAt(sq('a1')), Piece.blackKnight);
    });
  });

  group('game end', () {
    test("checkmate (fool's mate)", () {
      final game = Game.fromUci(Position.initial(), [
        'f2f3',
        'e7e5',
        'g2g4',
        'd8h4',
      ]);
      expect(game.position.isCheck, isTrue);
      expect(game.position.isCheckmate, isTrue);
      expect(game.position.isStalemate, isFalse);
      expect(
        game.outcome,
        const GameOutcome(GameResult.blackWins, GameEndReason.checkmate),
      );
      expect(game.outcome!.winner, Side.black);
      expect(game.isOver, isTrue);
      expect(
        () => game.playUci('a2a3'),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('white checkmates', () {
      final game = Game(
        Position.fromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1'),
      ).playUci('a1a8');
      expect(game.outcome!.result, GameResult.whiteWins);
      expect(game.outcome!.winner, Side.white);
    });

    test('stalemate', () {
      final p = Position.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1');
      expect(p.isStalemate, isTrue);
      expect(p.isCheckmate, isFalse);
      expect(
        Game(p).outcome,
        const GameOutcome(GameResult.draw, GameEndReason.stalemate),
      );
    });

    test('insufficient material on 8x8', () {
      bool insufficient(String placement) =>
          Position.fromFen('$placement w - - 0 1').isInsufficientMaterial;
      expect(insufficient('4k3/8/8/8/8/8/8/4K3'), isTrue);
      expect(insufficient('4k3/8/8/8/8/8/8/4KB2'), isTrue);
      expect(insufficient('4k3/8/8/8/8/8/8/4KN2'), isTrue);
      // Bishops all on dark squares (c1 and h6).
      expect(insufficient('4k3/8/7b/8/8/8/8/2B1K3'), isTrue);
      expect(insufficient('4k1b1/8/8/8/8/8/8/2B1K3'), isFalse);
      expect(insufficient('4k3/8/8/8/8/8/8/3NKN2'), isFalse);
      expect(insufficient('4k3/8/8/8/8/8/8/3BKN2'), isFalse);
      expect(insufficient('4k3/8/8/8/8/8/4P3/4K3'), isFalse);
      expect(insufficient('4k3/8/8/8/8/8/8/R3K3'), isFalse);
      expect(insufficient('4k3/8/8/8/8/8/8/3QK3'), isFalse);
      // No kings: not defined, never insufficient.
      expect(insufficient('8/8/8/8/8/8/8/2B5'), isFalse);
      expect(
        Game(Position.fromFen('4k3/8/8/8/8/8/8/4K3 w - - 0 1')).outcome,
        const GameOutcome(GameResult.draw, GameEndReason.insufficientMaterial),
      );
    });

    test('insufficient material on small boards: kings only', () {
      expect(
        Position.fromFen('k3/4/4/3K w - - 0 1').isInsufficientMaterial,
        isTrue,
      );
      expect(
        Position.fromFen('k3/4/4/2NK w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
      expect(
        Position.fromFen('k3/4/4/3R w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
    });

    test('threefold repetition', () {
      final shuffle = ['g1f3', 'g8f6', 'f3g1', 'f6g8'];
      var game = Game();
      for (final uci in [...shuffle, ...shuffle.take(3)]) {
        game = game.playUci(uci);
      }
      expect(game.isThreefoldRepetition, isFalse);
      expect(game.outcome, isNull);
      game = game.playUci('f6g8');
      expect(game.repetitionCount, 3);
      expect(game.isThreefoldRepetition, isTrue);
      expect(
        game.outcome,
        const GameOutcome(GameResult.draw, GameEndReason.threefoldRepetition),
      );
    });

    test('repetition ignores an en-passant square nobody can use', () {
      final a = Position.fromFen(
        'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1',
      );
      final b = Position.fromFen(
        'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
      );
      expect(a == b, isFalse);
      expect(a.repetitionKey, b.repetitionKey);
      final usable = Position.fromFen('4k3/8/8/8/3pP3/8/8/4K3 b - e3 0 1');
      expect(usable.repetitionKey, endsWith(' e3'));
    });

    test('fifty-move rule', () {
      final p = Position.fromFen('4k3/8/8/8/8/8/4P3/R3K3 w - - 99 60');
      expect(p.isFiftyMoveRule, isFalse);
      final quiet = p.playUci('a1a2');
      expect(quiet.halfmoveClock, 100);
      expect(quiet.isFiftyMoveRule, isTrue);
      expect(
        Game(p).playUci('a1a2').outcome,
        const GameOutcome(GameResult.draw, GameEndReason.fiftyMoveRule),
      );
      expect(p.playUci('e2e3').halfmoveClock, 0);
    });

    test('checkmate beats the fifty-move rule', () {
      final game = Game(
        Position.fromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 99 80'),
      ).playUci('a1a8');
      expect(game.outcome!.reason, GameEndReason.checkmate);
    });
  });

  group('check and pins', () {
    test('pinned piece cannot leave the line', () {
      final p = Position.fromFen('4r1k1/8/8/8/8/8/4N3/4K3 w - - 0 1');
      expect(p.legalMovesFrom(sq('e2')), isEmpty);
    });

    test('king cannot step into check', () {
      final p = Position.fromFen('3r2k1/8/8/8/8/8/8/4K3 w - - 0 1');
      expect(ucis(p), isNot(contains('e1d1')));
      expect(ucis(p), isNot(contains('e1d2')));
      expect(ucis(p), contains('e1e2'));
    });

    test('double check: only king moves', () {
      final p = Position.fromFen('4r1k1/8/8/8/8/5n2/3B4/4K3 w - - 0 1');
      expect(p.isCheck, isTrue);
      expect(p.legalMoves.every((m) => m.from == sq('e1')), isTrue);
    });
  });
}
