import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/widgets.dart';

/// Draws a team badge: Sun = disc with 8 triangular rays, Moon = crescent
/// opening right. Shape carries meaning, not color (§3.1).
void paintTeamBadge(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required Side side,
  required ChessPawsColors colors,
  required double outlineWidth,
}) {
  final path = side == Side.white
      ? sunBadgePath(center, radius)
      : moonBadgePath(center, radius);
  canvas
    ..drawPath(
      path,
      Paint()..color = side == Side.white ? colors.sunBadge : colors.moonBadge,
    )
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth
        ..strokeJoin = StrokeJoin.round
        ..color = colors.pieceOutline,
    );
}

/// Sun disc (radius × 0.58) with 8 rays reaching [radius].
Path sunBadgePath(Offset c, double radius) {
  final disc = radius * 0.58;
  final path = Path()..addOval(Rect.fromCircle(center: c, radius: disc));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    const half = 0.2;
    Offset at(double angle, double r) =>
        c + Offset(math.cos(angle) * r, math.sin(angle) * r);
    path.addPolygon([
      at(a - half, disc * 0.92),
      at(a, radius),
      at(a + half, disc * 0.92),
    ], true);
  }
  return path;
}

/// Crescent opening to the right.
Path moonBadgePath(Offset c, double radius) {
  final outer = Path()..addOval(Rect.fromCircle(center: c, radius: radius));
  final inner = Path()
    ..addOval(
      Rect.fromCircle(
        center: c + Offset(radius * 0.45, -radius * 0.25),
        radius: radius * 0.8,
      ),
    );
  return Path.combine(PathOperation.difference, outer, inner);
}

/// A team badge as a widget (turn badges, game-end card, menu cards).
class TeamBadge extends StatelessWidget {
  const TeamBadge({required this.side, this.size = 32, super.key});

  final Side side;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _TeamBadgePainter(side, ChessPawsColors.of(context)),
      ),
    );
  }
}

class _TeamBadgePainter extends CustomPainter {
  const _TeamBadgePainter(this.side, this.colors);

  final Side side;
  final ChessPawsColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    paintTeamBadge(
      canvas,
      center: size.center(Offset.zero),
      radius: r * 0.92,
      side: side,
      colors: colors,
      outlineWidth: math.max(1.5, r * 0.08),
    );
  }

  @override
  bool shouldRepaint(_TeamBadgePainter old) =>
      old.side != side || old.colors != colors;
}
