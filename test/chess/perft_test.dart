import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/chess/src/position.dart' show perft, perftDivide;
import 'package:test/test.dart';

/// Reference node counts from https://www.chessprogramming.org/Perft_Results
const _cases = <String, (String, List<int>)>{
  'start position': (Position.standardFen, [20, 400, 8902, 197281, 4865609]),
  'Kiwipete (position 2)': (
    'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
    [48, 2039, 97862, 4085603],
  ),
  'position 3': (
    '8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1',
    [14, 191, 2812, 43238, 674624, 11030083],
  ),
  'position 4': (
    'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1',
    [6, 264, 9467, 422333],
  ),
  'position 4 (mirrored)': (
    'r2q1rk1/pP1p2pp/Q4n2/bbp1p3/Np6/1B3NBn/pPPP1PPP/R3K2R b KQ - 0 1',
    [6, 264, 9467, 422333],
  ),
  'position 5': (
    'rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8',
    [44, 1486, 62379, 2103487],
  ),
  'position 6': (
    'r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 '
        'w - - 0 10',
    [46, 2079, 89890, 3894594],
  ),
};

void main() {
  group('perft', () {
    for (final MapEntry(key: name, value: (fen, counts)) in _cases.entries) {
      final position = Position.fromFen(fen);
      for (var depth = 1; depth <= counts.length; depth++) {
        test('$name depth $depth = ${counts[depth - 1]}', () {
          expect(perft(position, depth), counts[depth - 1]);
        });
      }
    }

    test('depth 0 is one node', () {
      expect(perft(Position.initial(), 0), 1);
    });

    test('perftDivide sums to perft and is keyed by UCI', () {
      final position = Position.fromFen(_cases['Kiwipete (position 2)']!.$1);
      final divide = perftDivide(position, 2);
      expect(divide.length, 48);
      expect(divide.values.fold<int>(0, (a, b) => a + b), 2039);
      expect(divide['e1g1'], 43);
      expect(divide['e1c1'], 43);
    });

    test('perft through the public play() path matches', () {
      int slow(Position p, int depth) {
        if (depth == 0) return 1;
        var n = 0;
        for (final m in p.legalMoves) {
          n += slow(p.play(m), depth - 1);
        }
        return n;
      }

      expect(slow(Position.fromFen(_cases['position 3']!.$1), 3), 2812);
    });
  });
}
