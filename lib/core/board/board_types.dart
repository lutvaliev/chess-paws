import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:flutter/foundation.dart';

/// Which team sits at the bottom of the screen. Pieces always stay upright.
enum BoardOrientation {
  sunAtBottom,
  moonAtBottom
  ;

  /// The other orientation.
  BoardOrientation get flipped =>
      this == sunAtBottom ? moonAtBottom : sunAtBottom;

  /// The side drawn at the bottom.
  Side get bottomSide => this == sunAtBottom ? Side.white : Side.black;
}

/// Which side(s) the child may touch. A piece is touchable only if its side
/// is interactive **and** it is that side's turn (D-013).
enum InteractiveSides {
  sun,
  moon,
  both,
  none
  ;

  /// Whether pieces of [side] may be touched (turn not considered).
  bool allows(Side side) => switch (this) {
    sun => side == Side.white,
    moon => side == Side.black,
    both => true,
    none => false,
  };
}

/// What happens when a pawn (Bunny) reaches the last rank.
@immutable
sealed class PromotionPolicy {
  const PromotionPolicy();

  /// Show the 4-animal chooser (junior default).
  static const ask = AskPromotion();

  /// Become a Fox (queen) automatically (toddler default).
  static const autoFox = FixedPromotion(PieceType.queen);

  /// Default for an age mode (docs/ux/board.md §5.4).
  static PromotionPolicy forAge(AgeMode mode) =>
      mode == AgeMode.toddler ? autoFox : ask;
}

/// Show the chooser.
final class AskPromotion extends PromotionPolicy {
  const AskPromotion();
}

/// Always promote to [type] (lesson data may fix a piece).
final class FixedPromotion extends PromotionPolicy {
  const FixedPromotion(this.type);

  final PieceType type;

  @override
  bool operator ==(Object other) =>
      other is FixedPromotion && other.type == type;

  @override
  int get hashCode => type.hashCode;
}

/// Team id used in ICU `select` messages: `sun` / `moon`.
String teamId(Side side) => side == Side.white ? 'sun' : 'moon';

/// Animal id used in ICU `select` messages and manifest keys.
String animalId(PieceType type) => switch (type) {
  PieceType.king => 'lion',
  PieceType.queen => 'fox',
  PieceType.rook => 'beaver',
  PieceType.bishop => 'elephant',
  PieceType.knight => 'pony',
  PieceType.pawn => 'bunny',
};

/// Id of a piece in ICU `select` messages as [pieces] names it: `beaver` or
/// `rook`.
String pieceId(PieceType type, PieceSet pieces) => switch (pieces) {
  PieceSet.animals => animalId(type),
  PieceSet.classic => type.name,
};

/// Manifest key of a piece's art, e.g. `piece.sun.fox` or `piece.sun.queen`.
String pieceAssetKey(Piece piece, [PieceSet pieces = PieceSet.animals]) =>
    'piece.${teamId(piece.side)}.${pieceId(piece.type, pieces)}';
