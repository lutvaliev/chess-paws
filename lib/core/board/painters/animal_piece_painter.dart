import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_shapes.dart';
import 'package:chess_paws/core/board/painters/classic_shapes.dart';
import 'package:chess_paws/core/board/painters/costume_painter.dart';
import 'package:chess_paws/core/board/painters/team_badge_painter.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/widgets.dart';

/// Piece colors for [side] from the theme palette (§3.1). [costume] matters
/// for Sun only: Moon pieces never wear anything.
PiecePalette piecePalette(
  ChessPawsColors colors,
  Side side, {
  Costume? costume,
}) => side == Side.white
    ? PiecePalette(
        fur: colors.sunFur,
        muzzle: colors.sunMuzzle,
        scarf: colors.sunScarf,
        badge: colors.sunBadge,
        outline: colors.pieceOutline,
        crown: colors.sunBadge,
        band: costume == Costume.scarfRed ? Costume.red : null,
        bandStripes: costume == Costume.scarfRed ? colors.sunMuzzle : null,
      )
    : PiecePalette(
        fur: colors.moonFur,
        muzzle: colors.moonMuzzle,
        scarf: colors.moonScarf,
        badge: colors.moonBadge,
        outline: colors.pieceOutline,
        crown: colors.sunBadge,
      );

/// Vector placeholder of a piece (D-012), drawn in a 100-unit box scaled to
/// the square: an animal, or a real chess piece ([PieceSet.classic]).
class AnimalPiecePainter extends CustomPainter {
  const AnimalPiecePainter({
    required this.piece,
    required this.colors,
    this.lift = 0,
    this.outlineFlash = 0,
    this.outline,
    this.costume,
    this.asleep = false,
    this.pieces = PieceSet.animals,
  });

  final Piece piece;
  final ChessPawsColors colors;

  /// 0 = resting, 1 = lifted (shadow grows and softens).
  final double lift;

  /// 0..1: outline tinted towards `hint` (reduced-motion cue).
  final double outlineFlash;

  /// Replaces the outline color, e.g. on a dark background.
  final Color? outline;

  /// Worn by Sun animals only; ignored for Moon and for classic pieces.
  final Costume? costume;

  /// Closed eyes (bedtime screen).
  final bool asleep;

  final PieceSet pieces;

  /// Eye glints are omitted below this square size (§3.2).
  static const double glintMinSize = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;
    final classic = pieces == PieceSet.classic;
    final worn = piece.side == Side.white && !classic ? costume : null;
    final shape = classic
        ? classicShape(piece)
        : animalShape(
            piece.type,
            piecePalette(colors, piece.side, costume: worn),
          );
    final outlineColor =
        outline ??
        Color.lerp(
          colors.pieceOutline,
          colors.hint,
          outlineFlash.clamp(0, 1),
        )!;
    // Outline = 4 % of the square, at least 1.5 pt (in 100-unit space).
    final unit = math.max(4, 150 / side).toDouble();

    canvas
      ..save()
      ..translate(
        (size.width - side) / 2,
        (size.height - side) / 2,
      )
      ..scale(side / 100);

    // Shadow.
    final shadowGrow = 1 + 0.25 * lift;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50, 95),
        width: 60 * shadowGrow,
        height: 8 * shadowGrow,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, 0.15 * (1 - 0.3 * lift))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // Union outline: every part stroked at 2× width, then filled on top.
    for (final part in shape.silhouette) {
      canvas.drawPath(
        part.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (part.strokeWidth ?? 0) + unit * 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = outlineColor,
      );
    }
    for (final part in shape.silhouette) {
      final paint = Paint()..color = part.color;
      if (part.strokeWidth != null) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = part.strokeWidth!
          ..strokeCap = StrokeCap.round;
      }
      canvas.drawPath(part.path, paint);
    }

    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.5
      ..strokeJoin = StrokeJoin.round
      ..color = outlineColor;
    for (final detail in shape.details) {
      canvas.drawPath(detail.path, Paint()..color = detail.color);
      if (detail.outlined) canvas.drawPath(detail.path, thin);
    }

    // Eyes with a glint (always friendly).
    final glint = side >= glintMinSize;
    for (final eye in shape.eyes) {
      if (asleep) {
        _paintClosedEye(canvas, eye);
        continue;
      }
      canvas.drawCircle(eye, 3.5, Paint()..color = colors.pieceOutline);
      if (glint) {
        canvas.drawCircle(
          eye + const Offset(-1.1, -1.1),
          1.2,
          Paint()..color = const Color(0xFFFFFFFF),
        );
      }
    }

    if (worn != null) {
      paintHat(
        canvas,
        worn,
        piece.type,
        outline: outlineColor,
        outlineWidth: unit * 1.2,
        showSmallDetails: glint,
      );
    }

    // Always last: nothing may cover the team (§7.4).
    paintTeamBadge(
      canvas,
      center: shape.badgeCenter,
      radius: 12,
      side: piece.side,
      colors: colors,
      outlineWidth: unit * 0.6,
    );
    canvas.restore();
  }

  /// A lid bending down, 8 units long and 3 wide.
  void _paintClosedEye(Canvas canvas, Offset eye) => canvas.drawPath(
    Path()
      ..moveTo(eye.dx - 4, eye.dy - 1)
      ..quadraticBezierTo(eye.dx, eye.dy + 4, eye.dx + 4, eye.dy - 1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = colors.pieceOutline,
  );

  @override
  bool shouldRepaint(AnimalPiecePainter old) =>
      old.piece != piece ||
      old.colors != colors ||
      old.lift != lift ||
      old.outlineFlash != outlineFlash ||
      old.outline != outline ||
      old.asleep != asleep ||
      old.costume != costume ||
      old.pieces != pieces;
}

/// A static animal piece (menus, game-end card, stickers). It ignores the
/// `CostumeScope` on purpose, because most of these pictures must stay
/// recognisable (docs/ux/rewards.md §5.3); pass [costume] to dress it.
class AnimalPiece extends StatelessWidget {
  const AnimalPiece({
    required this.piece,
    this.size = 48,
    this.costume,
    this.asleep = false,
    this.outline,
    this.pieces = PieceSet.animals,
    super.key,
  });

  final Piece piece;
  final double size;
  final Costume? costume;
  final bool asleep;

  /// Replaces the usual outline color.
  final Color? outline;

  /// Like the costume, not taken from a scope: most of these pictures are
  /// about the animal itself.
  final PieceSet pieces;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: AnimalPiecePainter(
          piece: piece,
          colors: ChessPawsColors.of(context),
          costume: costume,
          asleep: asleep,
          outline: outline,
          pieces: pieces,
        ),
      ),
    );
  }
}
