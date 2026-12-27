import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:flutter/material.dart';

/// Placeholder picture of a mini-game, so a child who cannot read can tell
/// the games apart. Drawn from the shared piece and decoration art; an unknown
/// [gameId] shows the neutral paw.
class GamePicture extends StatelessWidget {
  const GamePicture({
    required this.gameId,
    this.size = 72,
    this.showTile = true,
    super.key,
  });

  /// Games with a picture, by their id in `minigames.json`.
  static const Set<String> gameIds = {
    'collect_carrots',
    'hide_lion',
    'bunny_battle',
    'where_can_go',
    'count_threats',
    'mate_in_one',
    'mate_in_two',
  };

  final String gameId;
  final double size;

  /// The light rounded tile behind the figures.
  final bool showTile;

  @override
  Widget build(BuildContext context) {
    final big = size * 0.66;
    final small = size * 0.5;
    final figures = switch (gameId) {
      'collect_carrots' => (
        _piece(Side.white, PieceType.rook, big),
        _deco(DecorationKind.carrot, small),
      ),
      'hide_lion' => (
        _piece(Side.white, PieceType.king, big),
        _piece(Side.black, PieceType.rook, small),
      ),
      'bunny_battle' => (
        _piece(Side.white, PieceType.pawn, big),
        _piece(Side.black, PieceType.pawn, big),
      ),
      'where_can_go' => (
        _piece(Side.white, PieceType.knight, big),
        _deco(DecorationKind.pawprint, small),
      ),
      'count_threats' => (
        _piece(Side.black, PieceType.queen, big),
        _piece(Side.black, PieceType.bishop, small),
      ),
      'mate_in_one' => (
        _piece(Side.black, PieceType.king, big),
        StarSlot(size: size * 0.36, earned: true),
      ),
      'mate_in_two' => (
        _piece(Side.black, PieceType.king, big),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarSlot(size: size * 0.32, earned: true),
            StarSlot(size: size * 0.32, earned: true),
          ],
        ),
      ),
      _ => null,
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.04),
        decoration: showTile
            ? BoxDecoration(
                color: ForestPalette.bubble,
                borderRadius: BorderRadius.circular(size * 0.22),
              )
            : null,
        child: figures == null
            ? NeutralPaw(size: size * 0.92)
            : Stack(
                children: [
                  Align(alignment: Alignment.topLeft, child: figures.$1),
                  Align(alignment: Alignment.bottomRight, child: figures.$2),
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
