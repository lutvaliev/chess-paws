import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/widgets.dart';

/// A rounded 5-point star slot (map.md §4): earned = filled sun badge,
/// not earned = neutral white outline (never grey or sad).
class StarSlot extends StatelessWidget {
  const StarSlot({required this.size, required this.earned, super.key});

  final double size;
  final bool earned;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: StarPainter(earned: earned)),
  );
}

/// Paints [StarSlot].
class StarPainter extends CustomPainter {
  const StarPainter({required this.earned});

  final bool earned;

  /// A 5-point star path inside [rect].
  static Path starPath(Rect rect) {
    final c = rect.center;
    final outer = rect.shortestSide / 2;
    final inner = outer * 0.48;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.09;
    final path = starPath((Offset.zero & size).deflate(stroke));
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;
    if (earned) {
      canvas
        ..drawPath(path, Paint()..color = ForestPalette.starFill)
        ..drawPath(path, outline..color = ForestPalette.starOutline);
    } else {
      canvas.drawPath(path, outline..color = const Color(0xB3FFFFFF));
    }
  }

  @override
  bool shouldRepaint(StarPainter oldDelegate) => oldDelegate.earned != earned;
}
