import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/costume_painter.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:flutter/material.dart';

/// How a wardrobe tile is shown (docs/ux/rewards.md §5.2).
enum RewardTileState { owned, isNew, chosen, undiscovered }

/// A costume on its own: the hat, the flower crown or the scarf. [costumeId]
/// `null` is the "no costume" tile with the bare [animal] (used only there);
/// an unknown id shows the neutral paw. Purely visual: the screen adds the
/// name, the label and the tap.
class CostumeTileArt extends StatelessWidget {
  const CostumeTileArt({
    required this.costumeId,
    required this.size,
    this.animal = ForestAnimal.bunny,
    this.state = RewardTileState.owned,
    this.solidEdge = false,
    super.key,
  });

  final String? costumeId;
  final double size;
  final ForestAnimal animal;
  final RewardTileState state;

  /// See `Sticker.solidEdge`.
  final bool solidEdge;

  @override
  Widget build(BuildContext context) {
    final costume = Costume.byId(costumeId);
    final side = size * 0.76;
    final art = switch (costume) {
      final worn? => CustomPaint(
        size: Size.square(size),
        painter: _CostumeItemPainter(worn),
      ),
      null when costumeId == null => AnimalPiece(
        piece: animal.piece,
        size: side,
      ),
      null => NeutralPaw(size: side),
    };
    return _Tile(
      size: size,
      state: state,
      solidEdge: solidEdge,
      child: state == RewardTileState.undiscovered
          ? ColorFiltered(
              colorFilter: const ColorFilter.mode(
                kUndiscoveredInk,
                BlendMode.srcIn,
              ),
              child: art,
            )
          : art,
    );
  }
}

class _CostumeItemPainter extends CustomPainter {
  const _CostumeItemPainter(this.costume);

  final Costume costume;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 100);
    paintCostumeItem(
      canvas,
      costume,
      outline: ChessPawsColors.glade.pieceOutline,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CostumeItemPainter old) => old.costume != costume;
}

/// A 2×2 board in the colors of [themeId] with an undressed bunny. An unknown
/// id shows the neutral paw.
class ThemeTileArt extends StatelessWidget {
  const ThemeTileArt({
    required this.themeId,
    required this.size,
    this.state = RewardTileState.owned,
    this.solidEdge = false,
    super.key,
  });

  final String themeId;
  final double size;
  final RewardTileState state;

  /// See `Sticker.solidEdge`.
  final bool solidEdge;

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.boardThemes[themeId];
    final found = state != RewardTileState.undiscovered;
    final side = size * 0.68;
    final frame = side * 0.05;
    return _Tile(
      size: size,
      state: state,
      solidEdge: solidEdge,
      child: colors == null
          ? NeutralPaw(size: size * 0.76)
          : CustomPaint(
              size: Size.square(side),
              painter: found
                  ? _MiniBoardPainter(
                      light: colors.lightSquare,
                      dark: colors.darkSquare,
                      frame: colors.boardFrame,
                    )
                  : const _MiniBoardPainter(
                      light: ForestPalette.sage,
                      dark: kUndiscoveredInk,
                      frame: kUndiscoveredInk,
                    ),
              child: SizedBox.square(
                dimension: side,
                child: found
                    ? Padding(
                        padding: EdgeInsets.all(frame),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: AnimalPiece(
                            piece: Piece.whitePawn,
                            size: side / 2 - frame,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
    );
  }
}

/// Frame, check disc and new star around the art.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.size,
    required this.state,
    required this.solidEdge,
    required this.child,
  });

  final double size;
  final RewardTileState state;
  final bool solidEdge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final u = size / 100;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: switch (state) {
              RewardTileState.undiscovered => RewardFramePainter.undiscovered(
                solid: solidEdge,
              ),
              RewardTileState.chosen => RewardFramePainter(
                fill: ForestPalette.gold,
                edge: ForestPalette.goldEdge,
                edgeWidth: 3 / u,
              ),
              RewardTileState.owned ||
              RewardTileState.isNew => RewardFramePainter(
                fill: ForestPalette.bubble,
                edge: ForestPalette.cardEdge,
                edgeWidth: 1.5 / u,
              ),
            },
            child: Stack(
              children: [
                Center(child: child),
                if (state == RewardTileState.chosen)
                  const Positioned(right: 0, bottom: 0, child: CheckDisc()),
                if (state == RewardTileState.isNew)
                  Positioned(
                    left: 74 * u,
                    top: 2 * u,
                    child: NewStar(size: 24 * u),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Green disc with a white check: chosen, or today's quest is done.
class CheckDisc extends StatelessWidget {
  const CheckDisc({this.size = 24, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const _CheckPainter(),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 24;
    canvas
      ..save()
      ..scale(s)
      ..drawCircle(
        const Offset(12, 12),
        12,
        Paint()..color = ForestPalette.playGreen,
      )
      ..drawPath(
        Path()
          ..moveTo(6.5, 12.5)
          ..lineTo(10.5, 16.5)
          ..lineTo(17.5, 8.5),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) => false;
}

class _MiniBoardPainter extends CustomPainter {
  const _MiniBoardPainter({
    required this.light,
    required this.dark,
    required this.frame,
  });

  final Color light;
  final Color dark;
  final Color frame;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final edge = side * 0.05;
    final cell = side / 2 - edge;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(side * 0.08),
      ),
      Paint()..color = frame,
    );
    final lightPaint = Paint()..color = light;
    final darkPaint = Paint()..color = dark;
    canvas
      ..drawRect(Rect.fromLTWH(edge, edge, cell, cell), lightPaint)
      ..drawRect(
        Rect.fromLTWH(edge + cell, edge + cell, cell, cell),
        lightPaint,
      )
      ..drawRect(Rect.fromLTWH(edge + cell, edge, cell, cell), darkPaint)
      ..drawRect(Rect.fromLTWH(edge, edge + cell, cell, cell), darkPaint);
  }

  @override
  bool shouldRepaint(_MiniBoardPainter old) =>
      old.light != light || old.dark != dark || old.frame != frame;
}
