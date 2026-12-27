part of 'position.dart';

/// Forced mates, decided by looking at every reply (no evaluation), so the
/// answer is exact. Meant for puzzles: the work grows very fast with the
/// number of moves.
extension ForcedMate on Position {
  /// Whether playing [move] now mates in at most [within] moves of the side
  /// to move, this move included, whatever the other side replies.
  ///
  /// Throws [IllegalMoveException] if [move] is not legal.
  bool forcesMate(Move move, {required int within}) {
    if (within < 1) throw ArgumentError.value(within, 'within', 'must be ≥ 1');
    return _matesAfter(play(move), within - 1);
  }

  /// Every legal move that [forcesMate] within [within] moves, in the order
  /// of [legalMoves].
  List<Move> matingMoves({required int within}) => [
    for (final move in legalMoves)
      if (forcesMate(move, within: within)) move,
  ];
}

/// [p]: the defender is to move and the attacker has [left] moves after that.
bool _matesAfter(Position p, int left) {
  // No reply: checkmate counts, stalemate does not.
  if (p._legalCodes.isEmpty) return p.isCheck;
  if (left == 0) return false;
  return p._legalCodes.every((reply) {
    final next = p._playCode(reply);
    return next._legalCodes.any(
      (code) => _matesAfter(next._playCode(code), left - 1),
    );
  });
}
