import 'package:chess_paws/chess/chess.dart';
import 'package:flutter/foundation.dart';

/// A piece with a stable id, so the UI can animate the same widget from
/// square to square.
@immutable
class TrackedPiece {
  const TrackedPiece(this.id, this.square, this.piece);

  final int id;
  final Square square;
  final Piece piece;

  @override
  bool operator ==(Object other) =>
      other is TrackedPiece &&
      other.id == id &&
      other.square == square &&
      other.piece == piece;

  @override
  int get hashCode => Object.hash(id, square, piece);

  @override
  String toString() => 'TrackedPiece($id, $square, $piece)';
}

/// Result of [PieceIdentityTracker.update].
@immutable
class PieceDiff {
  const PieceDiff({
    required this.pieces,
    required this.removed,
    this.moverId,
    this.rookId,
  });

  /// All pieces of the new position.
  final List<TrackedPiece> pieces;

  /// Pieces that left the board (captured), at their old squares.
  final List<TrackedPiece> removed;

  /// Id of the moving piece, if a move was described.
  final int? moverId;

  /// Id of the castling rook, if any.
  final int? rookId;
}

/// Keeps piece ids stable across positions.
///
/// With a described move, the mover (and the castling rook) keep their ids;
/// a promoted pawn keeps its id too (it transforms). Otherwise a piece keeps
/// its id only if the same piece is still on the same square.
class PieceIdentityTracker {
  PieceIdentityTracker(Position position) {
    reset(position);
  }

  final Map<Square, TrackedPiece> _bySquare = {};
  var _nextId = 0;

  /// Current pieces.
  Iterable<TrackedPiece> get pieces => _bySquare.values;

  /// The tracked piece on [square], or `null`.
  TrackedPiece? at(Square square) => _bySquare[square];

  /// Forgets all ids and assigns fresh ones.
  void reset(Position position) {
    _bySquare.clear();
    for (final MapEntry(key: square, value: piece) in position.pieces.entries) {
      _bySquare[square] = TrackedPiece(_nextId++, square, piece);
    }
  }

  /// Moves to [next]. [info] describes the move from the current pieces to
  /// [next], or is `null` when the position jumped (no animation).
  PieceDiff update(Position next, {MoveInfo? info}) {
    final old = Map.of(_bySquare);
    final reused = <int>{};
    int? moverId;
    int? rookId;
    _bySquare.clear();

    Square sourceOf(Square square) {
      if (info == null) return square;
      if (square == info.move.to) return info.move.from;
      if (info.isCastling && square == info.rookTo) return info.rookFrom!;
      return square;
    }

    for (final MapEntry(key: square, value: piece) in next.pieces.entries) {
      final source = sourceOf(square);
      final previous = old[source];
      final isMover = info != null && square == info.move.to;
      final sameIdentity =
          previous != null &&
          !reused.contains(previous.id) &&
          (previous.piece == piece ||
              (isMover &&
                  info.isPromotion &&
                  previous.piece.side == piece.side));
      final id = sameIdentity ? previous.id : _nextId++;
      reused.add(id);
      _bySquare[square] = TrackedPiece(id, square, piece);
      if (isMover && sameIdentity) moverId = id;
      if (info != null &&
          info.isCastling &&
          square == info.rookTo &&
          sameIdentity) {
        rookId = id;
      }
    }

    return PieceDiff(
      pieces: List.unmodifiable(_bySquare.values),
      removed: [
        for (final p in old.values)
          if (!reused.contains(p.id)) p,
      ],
      moverId: moverId,
      rookId: rookId,
    );
  }
}
