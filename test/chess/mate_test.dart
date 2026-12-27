import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

List<String> _mates(String fen, int within) => [
  for (final m in Position.fromFen(fen).matingMoves(within: within)) m.uci,
];

void main() {
  group('ForcedMate', () {
    const smothered = '5r1k/6pp/7N/8/2Q5/8/5PPP/6K1 w - - 0 1';

    test('finds a mate in one', () {
      expect(_mates('6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1', 1), ['a1a8']);
    });

    test('finds a mate in two, not in one', () {
      expect(_mates(smothered, 1), isEmpty);
      expect(_mates(smothered, 2), ['c4g8']);
    });

    test('a check that can be answered does not force mate', () {
      final p = Position.fromFen('7k/8/5K2/8/8/8/8/R7 w - - 0 1');
      expect(p.forcesMate(Move.fromUci('a1a8'), within: 2), isFalse);
    });

    test('every reply must lose, not just one', () {
      // After Rb7+ the king has three squares and is mated on each.
      final p = Position.fromFen('8/4k3/R7/8/8/8/8/1R4K1 w - - 0 1');
      expect(p.forcesMate(Move.fromUci('b1b7'), within: 2), isTrue);
      expect(p.forcesMate(Move.fromUci('b1b7'), within: 1), isFalse);
      // Without the rook on a6 the check leads nowhere.
      final q = Position.fromFen('8/4k3/8/8/8/8/8/1R4K1 w - - 0 1');
      expect(q.matingMoves(within: 2), isEmpty);
    });

    test('stalemate is not mate', () {
      final p = Position.fromFen('7k/8/6K1/8/8/8/8/5Q2 w - - 0 1');
      expect(p.play(Move.fromUci('f1f7')).isStalemate, isTrue);
      expect(p.forcesMate(Move.fromUci('f1f7'), within: 3), isFalse);
      expect(p.forcesMate(Move.fromUci('f1f8'), within: 1), isTrue);
    });

    test('works for the other side', () {
      expect(_mates('r3k3/8/8/8/8/8/5PPP/6K1 b - - 0 1', 1), ['a8a1']);
    });

    test('a side without a king is never mated', () {
      expect(_mates('4/4/4/R3 w - - 0 1', 2), isEmpty);
    });

    test('rejects an illegal move and a zero limit', () {
      final p = Position.fromFen(smothered);
      expect(
        () => p.forcesMate(Move.fromUci('c4c5'), within: 0),
        throwsArgumentError,
      );
      expect(
        () => p.forcesMate(Move.fromUci('g1g5'), within: 2),
        throwsA(isA<IllegalMoveException>()),
      );
    });
  });
}
