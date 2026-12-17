// All classes here are deeply immutable (final fields only); the lint cannot
// see that without package:meta, which lib/chess does not depend on.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:chess_paws/chess/src/types.dart';

/// A move from one square to another, optionally promoting a pawn.
///
/// Castling is expressed as the king's two-square move (`e1g1`, `e1c1`,
/// `e8g8`, `e8c8`), exactly as in UCI.
final class Move {
  /// Creates a move.
  const Move(this.from, this.to, {this.promotion});

  /// Parses a UCI string such as `e2e4` or `e7e8q`; throws [FormatException].
  factory Move.fromUci(String uci) {
    final move = tryParseUci(uci);
    if (move == null) throw FormatException('Invalid UCI move', uci);
    return move;
  }

  /// Parses a UCI string; returns `null` if it is malformed.
  ///
  /// This only checks syntax, not legality in any position.
  static Move? tryParseUci(String uci) {
    if (uci.length != 4 && uci.length != 5) return null;
    final from = Square.tryParse(uci.substring(0, 2));
    final to = Square.tryParse(uci.substring(2, 4));
    if (from == null || to == null || from == to) return null;
    PieceType? promotion;
    if (uci.length == 5) {
      final letter = uci[4];
      promotion = PieceType.fromLetter(letter);
      if (letter != letter.toLowerCase() ||
          promotion == null ||
          !PieceType.promotionTypes.contains(promotion)) {
        return null;
      }
    }
    return Move(from, to, promotion: promotion);
  }

  /// Origin square.
  final Square from;

  /// Destination square.
  final Square to;

  /// Piece a pawn promotes to, or `null` for non-promotion moves.
  final PieceType? promotion;

  /// UCI notation, e.g. `e2e4`, `e7e8q`.
  String get uci => '${from.name}${to.name}${promotion?.letter ?? ''}';

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.from == from &&
      other.to == to &&
      other.promotion == promotion;

  @override
  int get hashCode => Object.hash(from, to, promotion);

  @override
  String toString() => uci;
}

/// What a legal move does, for the board UI (animations, sounds, hints).
/// Obtained from `Position.describe`.
final class MoveInfo {
  /// Creates move metadata.
  const MoveInfo({
    required this.move,
    required this.piece,
    required this.isEnPassant,
    required this.isCastling,
    required this.givesCheck,
    this.capturedPiece,
    this.capturedSquare,
    this.rookFrom,
    this.rookTo,
  });

  /// The move itself.
  final Move move;

  /// The moving piece (a pawn for promotions).
  final Piece piece;

  /// The captured piece, or `null`.
  final Piece? capturedPiece;

  /// Where the captured piece stood: [Move.to], except for en passant,
  /// where it is the captured pawn's square. `null` if nothing is captured.
  final Square? capturedSquare;

  /// Whether this is an en-passant capture.
  final bool isEnPassant;

  /// Whether this is castling (the king move; see [rookFrom]/[rookTo]).
  final bool isCastling;

  /// Rook origin when castling, else `null`.
  final Square? rookFrom;

  /// Rook destination when castling, else `null`.
  final Square? rookTo;

  /// Whether the move attacks the opponent's king afterwards.
  final bool givesCheck;

  /// Whether a piece is captured.
  bool get isCapture => capturedPiece != null;

  /// Whether a pawn promotes ([Move.promotion] is the new piece type).
  bool get isPromotion => move.promotion != null;
}
