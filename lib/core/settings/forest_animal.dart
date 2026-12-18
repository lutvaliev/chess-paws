import 'package:chess_paws/chess/chess.dart';

/// The animal a child picks as their own (PROJECT_BRIEF §3.7). Names are
/// stored in the database: never rename a value.
enum ForestAnimal {
  bunny(Piece.whitePawn),
  beaver(Piece.whiteRook),
  elephant(Piece.whiteBishop),
  fox(Piece.whiteQueen),
  pony(Piece.whiteKnight),
  lion(Piece.whiteKing)
  ;

  const ForestAnimal(this.piece);

  /// The Sun piece that draws this animal.
  final Piece piece;
}
