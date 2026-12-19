import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_art.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:chess_paws/core/widgets/opponent_face.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:flutter/material.dart';

/// How a sticker is shown in the album.
enum StickerState {
  earned,

  /// Earned and not seen yet: golden edge and the new star.
  isNew,

  /// A silhouette in a dashed frame.
  undiscovered,
}

/// The picture of a sticker (docs/ux/rewards.md §7). [kind] and [id] are the
/// `art` of `rewards.json`; anything unknown shows the neutral paw. Purely
/// visual: the screen adds the label and the tap.
class Sticker extends StatelessWidget {
  const Sticker({
    required this.kind,
    required this.id,
    required this.size,
    this.state = StickerState.earned,
    this.solidEdge = false,
    super.key,
  });

  final String kind;
  final String id;
  final double size;
  final StickerState state;

  /// Undiscovered only: a solid edge instead of the dashed one (the answer
  /// to a tap with reduced motion).
  final bool solidEdge;

  /// Whether there is a drawing for this art; otherwise the paw is shown.
  static bool knows(String kind, String id) => switch (kind) {
    'animal' => ForestAnimal.values.asNameMap().containsKey(id),
    'chapter' =>
      id == 'board' || chapterAnimal(id) != null || chapterSymbol(id) != null,
    'minigame' => GamePicture.gameIds.contains(id),
    'opponent' => OpponentFace.ids.contains(id),
    'leaf' => GoldenLeaf.ids.contains(id),
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final u = size / 100;
    final known = knows(kind, id);
    final found = state != StickerState.undiscovered;
    final isNew = state == StickerState.isNew;

    Widget at(Rect box, Widget child) => Positioned(
      left: box.left * u,
      top: box.top * u,
      width: box.width * u,
      height: box.height * u,
      child: child,
    );
    Rect square(double cx, double cy, double side) =>
        Rect.fromCenter(center: Offset(cx, cy), width: side, height: side);

    final (Rect box, Widget subject) = switch (kind) {
      _ when !known => (square(50, 50, 72), NeutralPaw(size: 72 * u)),
      'animal' => (
        square(50, 50, 72),
        AnimalPiece(
          piece: ForestAnimal.values.byName(id).piece,
          size: 72 * u,
        ),
      ),
      'chapter' => (
        square(50, 54, 64),
        ChapterEmblem(chapterId: id, size: 64 * u),
      ),
      'minigame' => (
        square(50, 50, 72),
        GamePicture(gameId: id, size: 72 * u, showTile: false),
      ),
      'opponent' => (square(50, 50, 66), OpponentFace(id: id, size: 66 * u)),
      _ => (square(50, 50, 72), GoldenLeaf(id: id, size: 72 * u)),
    };
    final field = switch (kind) {
      'animal' => const Color(0xFFFFF1CC),
      'chapter' => ForestPalette.meadowLight,
      'minigame' => const Color(0xFFDCEAF2),
      'opponent' => const Color(0xFFF3E2D5),
      'leaf' => const Color(0xFFFBE9C0),
      _ => ForestPalette.sage,
    };

    final picture = ClipRRect(
      clipper: const _FieldClipper(),
      child: Stack(
        children: [
          if (found && known && (kind == 'chapter' || kind == 'animal'))
            Positioned.fill(
              child: CustomPaint(
                painter: _SceneryPainter(trees: kind == 'chapter'),
              ),
            ),
          at(box, found ? subject : _Silhouette(child: subject)),
          if (!found && kind == 'chapter' && id == 'board')
            at(box, const CustomPaint(painter: _LightSquaresPainter())),
        ],
      ),
    );

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: found
                ? RewardFramePainter(
                    fill: ForestPalette.bubble,
                    edge: isNew
                        ? ForestPalette.goldEdge
                        : ForestPalette.cardEdge,
                    edgeWidth: isNew ? 3 / u : 1.5,
                    shadow: true,
                    field: field,
                  )
                : RewardFramePainter.undiscovered(solid: solidEdge),
            child: Stack(
              children: [
                Positioned.fill(child: picture),
                if (isNew) at(square(86, 14, 24), NewStar(size: 24 * u)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Silhouette extends StatelessWidget {
  const _Silhouette({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: const ColorFilter.mode(kUndiscoveredInk, BlendMode.srcIn),
    child: child,
  );
}

class _FieldClipper extends CustomClipper<RRect> {
  const _FieldClipper();

  @override
  RRect getClip(Size size) {
    final s = size.shortestSide / 100;
    final f = RewardFramePainter.fieldShape;
    return RRect.fromLTRBR(
      f.left * s,
      f.top * s,
      f.right * s,
      f.bottom * s,
      Radius.circular(f.tlRadiusX * s),
    );
  }

  @override
  bool shouldReclip(_FieldClipper oldClipper) => false;
}

/// Cuts the light squares out of the silhouette of the `board` emblem: a
/// plain square on its stone would look like a top hat. Same grid as the
/// checker of [ChapterEmblem].
class _LightSquaresPainter extends CustomPainter {
  const _LightSquaresPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cell = s * 0.72 * 0.86 / 3;
    final light = Paint()..color = ForestPalette.sage;
    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 3; column++) {
        if ((row + column).isOdd) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            s * 0.1904 + column * cell,
            s * 0.1104 + row * cell,
            cell,
            cell,
          ),
          light,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LightSquaresPainter oldDelegate) => false;
}

/// Trees behind a chapter, flowers beside an animal.
class _SceneryPainter extends CustomPainter {
  const _SceneryPainter({required this.trees});

  final bool trees;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 100);
    void sprite(ForestSprite sprite, Offset center, double height) {
      final scale = height / sprite.bounds.height;
      sprite.paint(
        canvas,
        center - sprite.bounds.center * scale,
        scale: scale,
      );
    }

    if (trees) {
      sprite(ForestSprite.fir, const Offset(22, 62), 34);
      sprite(ForestSprite.broadleaf, const Offset(80, 62), 34);
    } else {
      // A strip of meadow, or the cream flowers would vanish on the field.
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 91), width: 110, height: 30),
        Paint()..color = ForestPalette.meadow,
      );
      sprite(ForestSprite.flowers, const Offset(23, 82), 12);
      sprite(ForestSprite.flowers, const Offset(79, 82), 12);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SceneryPainter oldDelegate) => oldDelegate.trees != trees;
}
