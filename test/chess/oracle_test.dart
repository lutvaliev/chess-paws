// Cross-checks our move generator against the MIT-licensed pub.dev `chess`
// package (dev_dependency only, see docs/DECISIONS.md D-003).

import 'dart:math';

import 'package:chess/chess.dart' as oracle;
import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

String _oracleUci(oracle.Move m) =>
    '${m.fromAlgebraic}${m.toAlgebraic}${m.promotion?.name ?? ''}';

/// Plays [games] random games of up to [maxPlies] from [fen], comparing the
/// legal move sets (as UCI) and the resulting FEN after every ply.
/// Returns the number of positions compared.
int _crossCheck(String fen, {required int games, required int maxPlies}) {
  final random = Random(fen.hashCode ^ games);
  var compared = 0;
  for (var g = 0; g < games; g++) {
    var ours = Position.fromFen(fen);
    final theirs = oracle.Chess.fromFEN(fen);
    for (var ply = 0; ply < maxPlies; ply++) {
      final ourMoves = {for (final m in ours.legalMoves) m.uci};
      final oracleMoves = theirs.generate_moves();
      final theirMoves = {for (final m in oracleMoves) _oracleUci(m)};
      expect(
        ourMoves,
        theirMoves,
        reason: 'legal moves differ in ${ours.toFen()}',
      );
      expect(ours.isCheck, theirs.in_check, reason: ours.toFen());
      compared++;
      if (ourMoves.isEmpty || ours.isInsufficientMaterial) break;
      final move = ours.legalMoves[random.nextInt(ours.legalMoves.length)];
      ours = ours.play(move);
      theirs.make_move(
        oracleMoves.firstWhere((m) => _oracleUci(m) == move.uci),
      );
      expect(ours.toFen(), theirs.fen, reason: 'after ${move.uci}');
    }
  }
  return compared;
}

void main() {
  group('oracle (pub.dev chess, MIT)', () {
    test('random playouts from the start position', () {
      final n = _crossCheck(Position.standardFen, games: 200, maxPlies: 120);
      expect(n, greaterThan(5000));
    });

    test('random playouts from Kiwipete', () {
      final n = _crossCheck(
        'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
        games: 150,
        maxPlies: 80,
      );
      expect(n, greaterThan(3000));
    });

    test('random playouts from position 4 (promotions, checks)', () {
      _crossCheck(
        'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1',
        games: 50,
        maxPlies: 80,
      );
    });
  });
}
