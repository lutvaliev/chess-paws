import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:flutter/material.dart';

/// Placeholder picture of a mini-game, so a child who cannot read can tell
/// the games apart. Drawn from the shared piece and decoration art.
class GamePicture extends StatelessWidget {
  const GamePicture({required this.type, this.size = 72, super.key});

  final MinigameType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final big = size * 0.66;
    final small = size * 0.5;
    final (Widget back, Widget front) = switch (type) {
      MinigameType.collectCarrots => (
        _piece(Side.white, PieceType.rook, big),
        _deco(DecorationKind.carrot, small),
      ),
      MinigameType.hideLion => (
        _piece(Side.white, PieceType.king, big),
        _piece(Side.black, PieceType.rook, small),
      ),
      MinigameType.bunnyBattle => (
        _piece(Side.white, PieceType.pawn, big),
        _piece(Side.black, PieceType.pawn, big),
      ),
      MinigameType.whereCanGo => (
        _piece(Side.white, PieceType.knight, big),
        _deco(DecorationKind.pawprint, small),
      ),
      MinigameType.countThreats => (
        _piece(Side.black, PieceType.queen, big),
        _piece(Side.black, PieceType.bishop, small),
      ),
      MinigameType.mateInOne => (
        _piece(Side.black, PieceType.king, big),
        StarSlot(size: size * 0.36, earned: true),
      ),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.04),
        decoration: BoxDecoration(
          color: ForestPalette.bubble,
          borderRadius: BorderRadius.circular(size * 0.22),
        ),
        child: Stack(
          children: [
            Align(alignment: Alignment.topLeft, child: back),
            Align(alignment: Alignment.bottomRight, child: front),
          ],
        ),
      ),
    );
  }

  static Widget _piece(Side side, PieceType type, double size) =>
      AnimalPiece(piece: Piece(side, type), size: size);

  static Widget _deco(DecorationKind kind, double size) => SizedBox.square(
    dimension: size,
    child: BoardDecoration(kinds: [kind]),
  );
}
