import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

const _validFens = <String>[
  Position.standardFen,
  'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
  '8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1',
  'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1',
  'rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8',
  'r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10',
  'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1',
  'rnbqkbnr/ppp1pppp/8/3pP3/8/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 2',
  '3/1R1/3 w - - 0 1',
  '4/4/1R2/4 b - - 7 12',
  'k4/5/5/5/4K w - - 0 1',
  '8/8/8/8/8/8 w - - 0 1',
  '3/3/3/3/3/3/3/3 w - - 0 1',
  '8/8/8 w - - 0 1',
];

const _invalidFens = [
  '',
  'garbage',
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq',
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0',
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 extra',
  '8/8 w - - 0 1',
  '8/8/8/8/8/8/8/8/8 w - - 0 1',
  '8/7/8/8/8/8/8/8 w - - 0 1',
  '9/8/8/8/8/8/8/8 w - - 0 1',
  'ppppppppp/8/8/8/8/8/8/8 w - - 0 1',
  '2/2/2 w - - 0 1',
  '0p6/8/8/8/8/8/8/8 w - - 0 1',
  '11p5/8/8/8/8/8/8/8 w - - 0 1',
  'x7/8/8/8/8/8/8/8 w - - 0 1',
  '8/8/8/8/8/8/8/8 x - - 0 1',
  'r3k2r/8/8/8/8/8/8/R3K2R w KX - 0 1',
  'r3k2r/8/8/8/8/8/8/R3K2R w KK - 0 1',
  '4k3/8/8/8/8/8/8/4K3 w K - 0 1',
  '4k3/8/8/8/8/8/8/4K3 w q - 0 1',
  '3/1K1/3 w K - 0 1',
  '3/1K1/3 w - a3 0 1',
  '4k3/8/8/8/3pP3/8/8/4K3 b - e9 0 1',
  '4k3/8/8/8/3pP3/8/8/4K3 b - e4 0 1',
  '4k3/8/8/8/3p4/8/8/4K3 b - e3 0 1',
  '4k3/8/8/8/3pP3/8/4P3/4K3 b - e3 0 1',
  '4k3/8/8/8/8/8/8/4K3 w - - -1 1',
  '4k3/8/8/8/8/8/8/4K3 w - - x 1',
  '4k3/8/8/8/8/8/8/4K3 w - - 0 0',
  '4k3/8/8/8/8/8/8/3KK3 w - - 0 1',
  '3kk3/8/8/8/8/8/8/4K3 w - - 0 1',
  '3Pk3/8/8/8/8/8/8/4K3 w - - 0 1',
  '4k3/8/8/8/8/8/8/3pK3 w - - 0 1',
  '4k3/8/8/8/8/8/8/3PK3 w - - 0 1',
  '4/4/4/p3 w - - 0 1',
  '4k3/4R3/8/8/8/8/8/6K1 w - - 0 1',
];

void main() {
  group('FEN', () {
    for (final fen in _validFens) {
      test('round-trip $fen', () {
        expect(Position.fromFen(fen).toFen(), fen);
      });
    }

    for (final fen in _invalidFens) {
      test('rejects "$fen"', () {
        expect(
          () => Position.fromFen(fen),
          throwsA(
            isA<FenException>()
                .having((e) => e.source, 'source', fen)
                .having((e) => e.message, 'message', isNotEmpty),
          ),
        );
      });
    }

    test('FenException is a FormatException and a PositionException', () {
      try {
        Position.fromFen('nope');
        fail('should throw');
      } on FormatException catch (e) {
        expect(e, isA<PositionException>());
        expect(e.offset, isNull);
        expect(e.toString(), contains('nope'));
      }
    });

    test('4-field FEN defaults the clocks', () {
      final p = Position.fromFen('3/1R1/3 b - -');
      expect(p.halfmoveClock, 0);
      expect(p.fullmoveNumber, 1);
      expect(p.sideToMove, Side.black);
    });

    test('extra whitespace is tolerated', () {
      expect(
        Position.fromFen('  3/1R1/3   w - -  0 1 ').toFen(),
        '3/1R1/3 w - - 0 1',
      );
    });

    test('fuzzed input only ever throws FenException', () {
      final random = Random(42);
      const alphabet = 'pnbrqkPNBRQK012345678/ wb-KQkqeh36x';
      for (var i = 0; i < 3000; i++) {
        final String input;
        if (i.isEven) {
          final base = _validFens[random.nextInt(_validFens.length)];
          final chars = base.split('');
          for (var k = 0; k < 1 + random.nextInt(3); k++) {
            chars[random.nextInt(chars.length)] =
                alphabet[random.nextInt(alphabet.length)];
          }
          input = chars.join();
        } else {
          input = [
            for (var k = 0; k < random.nextInt(40); k++)
              alphabet[random.nextInt(alphabet.length)],
          ].join();
        }
        try {
          final p = Position.fromFen(input);
          // Anything accepted must round-trip and generate moves.
          expect(Position.fromFen(p.toFen()), p);
          expect(p.legalMoves, isA<List<Move>>());
        } on FenException {
          // expected
        }
      }
    });

    test('initial position', () {
      final p = Position.initial();
      expect(p.toFen(), Position.standardFen);
      expect(p.size, BoardSize.standard);
      expect(p.rules, RuleSet.standard);
      expect(p.castlingRights, CastlingRights.all);
      expect(p.kingOf(Side.white), Square.parse('e1'));
      expect(p.kingOf(Side.black), Square.parse('e8'));
      expect(p.pieces.length, 32);
      expect(p.toString(), 'Position(${Position.standardFen})');
    });
  });

  group('UCI', () {
    test('round-trip', () {
      for (final uci in ['e2e4', 'e7e8q', 'a2a1n', 'e1g1', 'h7h8r', 'b2b1b']) {
        final move = Move.fromUci(uci);
        expect(move.uci, uci);
        expect(move.toString(), uci);
        expect(Move.fromUci(move.uci), move);
      }
      expect(Move.fromUci('e7e8q').promotion, PieceType.queen);
      expect(Move.fromUci('e2e4').promotion, isNull);
    });

    test('rejects malformed strings', () {
      for (final bad in [
        '',
        'e2',
        'e2e2',
        'e2e4e',
        'e7e8k',
        'e7e8p',
        'e7e8Q',
        'i1a1',
        'a9a1',
        'a0a1',
        'e2e4qq',
      ]) {
        expect(Move.tryParseUci(bad), isNull, reason: bad);
        expect(() => Move.fromUci(bad), throwsFormatException, reason: bad);
      }
    });

    test('equality', () {
      final a = Move(Square.parse('e7'), Square.parse('e8'));
      final b = Move.fromUci('e7e8');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == Move.fromUci('e7e8q'), isFalse);
    });

    test('castling is the king move', () {
      final p = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
      expect(p.isLegal(Move.fromUci('e1g1')), isTrue);
      expect(p.isLegal(Move.fromUci('e1h1')), isFalse);
    });

    test('playUci rejects malformed and illegal input', () {
      final p = Position.initial();
      expect(() => p.playUci('zz'), throwsA(isA<IllegalMoveException>()));
      expect(() => p.playUci('e2e5'), throwsA(isA<IllegalMoveException>()));
      expect(
        const IllegalMoveException('e2e5', 'fen').toString(),
        contains('e2e5'),
      );
    });
  });
}
