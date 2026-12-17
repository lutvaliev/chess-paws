part of 'position.dart';

// Not exported by the barrel (lib/chess/chess.dart); tests import
// package:chess_paws/chess/src/position.dart directly.

/// Counts leaf nodes of the legal move tree to [depth] (move-generator
/// testing).
int perft(Position position, int depth) {
  if (depth <= 0) return 1;
  final codes = position._legalCodes;
  if (depth == 1) return codes.length;
  var total = 0;
  for (final code in codes) {
    total += perft(position._playCode(code), depth - 1);
  }
  return total;
}

/// Perft split by root move (UCI → leaf count), for debugging against a
/// reference engine.
Map<String, int> perftDivide(Position position, int depth) {
  final result = <String, int>{};
  for (final code in position._legalCodes) {
    result[position._moveOf(code).uci] = perft(
      position._playCode(code),
      depth - 1,
    );
  }
  return result;
}
