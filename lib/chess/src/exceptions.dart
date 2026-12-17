/// Thrown when a position is not valid (e.g. two kings of one side, a pawn
/// on its promotion rank, the side not to move is in check).
class PositionException implements Exception {
  /// Creates the exception with a human-readable [message].
  const PositionException(this.message);

  /// What is wrong with the position.
  final String message;

  @override
  String toString() => 'PositionException: $message';
}

/// Thrown when a FEN string cannot be parsed or describes an invalid
/// position. Also a [FormatException], so generic handlers catch it.
class FenException extends PositionException implements FormatException {
  /// Creates the exception for the offending [source] string.
  const FenException(super.message, this.source);

  /// The FEN string that failed to parse.
  @override
  final String source;

  @override
  int? get offset => null;

  @override
  String toString() => 'FenException: $message (in "$source")';
}

/// Thrown when a move is not legal in the position it is played in.
class IllegalMoveException implements Exception {
  /// Creates the exception for [uci] in the position given by [fen].
  const IllegalMoveException(this.uci, this.fen);

  /// The rejected move in UCI notation (or the raw input if unparsable).
  final String uci;

  /// FEN of the position in which the move was attempted.
  final String fen;

  @override
  String toString() => 'IllegalMoveException: $uci in $fen';
}
