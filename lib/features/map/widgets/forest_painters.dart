import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Converts map coordinates (x = column fraction, y = pt from the map
/// bottom) to a section canvas (y down from the section top).
@immutable
final class SectionFrame {
  const SectionFrame({
    required this.columnLeft,
    required this.columnWidth,
    required this.bottom,
    required this.height,
  });

  final double columnLeft;
  final double columnWidth;

  /// The section's bottom, in pt from the map bottom.
  final double bottom;
  final double height;

  Offset toCanvas(Offset mapPoint) => Offset(
    columnLeft + mapPoint.dx * columnWidth,
    height - (mapPoint.dy - bottom),
  );

  @override
  bool operator ==(Object other) =>
      other is SectionFrame &&
      other.columnLeft == columnLeft &&
      other.columnWidth == columnWidth &&
      other.bottom == bottom &&
      other.height == height;

  @override
  int get hashCode => Object.hash(columnLeft, columnWidth, bottom, height);
}

/// The path's x (column fraction) at map height [y] (linear between
/// control points; good enough to keep trees off the path).
double pathXAt(List<Offset> points, double y) {
  if (points.isEmpty) return 0.5;
  if (y <= points.first.dy) return points.first.dx;
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    if (y <= b.dy) {
      final t = (y - a.dy) / (b.dy - a.dy);
      return a.dx + (b.dx - a.dx) * t;
    }
  }
  return points.last.dx;
}

/// Draws the smooth path through [points] (Catmull-Rom as cubics).
Path forestPath(List<Offset> points, SectionFrame frame) {
  final p = [for (final m in points) frame.toCanvas(m)];
  final path = Path();
  if (p.isEmpty) return path;
  path
    ..moveTo(p.first.dx, frame.height + frame.bottom)
    ..lineTo(p.first.dx, p.first.dy);
  for (var i = 0; i < p.length - 1; i++) {
    final p0 = i == 0 ? p[i] : p[i - 1];
    final p1 = p[i];
    final p2 = p[i + 1];
    final p3 = i + 2 < p.length ? p[i + 2] : p2;
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path;
}

/// Background of one map section: meadow, trees, path and the glade
/// clearing (map.md §4). Static: repaints only when the frame changes.
class SectionBackgroundPainter extends CustomPainter {
  const SectionBackgroundPainter({
    required this.frame,
    required this.pathPoints,
    required this.pathWidth,
    required this.gladeHeight,
    required this.seed,
    this.drawGlade = true,
  });

  final SectionFrame frame;
  final List<Offset> pathPoints;
  final double pathWidth;
  final double gladeHeight;
  final int seed;
  final bool drawGlade;

  static final _outline = Paint()
    ..color = ForestPalette.ink.withValues(alpha: 0.4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  @override
  void paint(Canvas canvas, Size size) {
    // The path runs through the whole map; draw only this section's part.
    // Unclipped, the section above (painted later) would draw its path
    // over this section's stones, stars and sign.
    canvas
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..drawRect(Offset.zero & size, Paint()..color = ForestPalette.meadow);
    final rnd = math.Random(seed);
    // Lighter wash bands for depth.
    for (var y = 120.0; y < size.height; y += 300) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * (0.3 + rnd.nextDouble() * 0.4), y),
          width: size.width * 0.9,
          height: 140,
        ),
        Paint()..color = ForestPalette.meadowWash,
      );
    }
    final gladeCentre = frame.toCanvas(
      Offset(0.5, frame.bottom + gladeHeight / 2),
    );
    if (drawGlade) _glade(canvas, gladeCentre, rnd);
    _trees(canvas, size, rnd, gladeCentre);
    _path(canvas, rnd);
  }

  void _glade(Canvas canvas, Offset c, math.Random rnd) {
    final rect = Rect.fromCenter(
      center: c,
      width: frame.columnWidth * 0.8,
      height: 180,
    );
    canvas
      ..drawOval(rect.inflate(8), Paint()..color = ForestPalette.meadowWash)
      ..drawOval(rect, Paint()..color = ForestPalette.glade);
    const petals = [
      ForestPalette.flowerPink,
      ForestPalette.flowerYellow,
      ForestPalette.flowerLilac,
    ];
    final n = 5 + rnd.nextInt(3);
    for (var i = 0; i < n; i++) {
      final a = (i / n) * 2 * math.pi + rnd.nextDouble() * 0.3;
      final f = Offset(
        c.dx + math.cos(a) * rect.width * 0.46,
        c.dy + math.sin(a) * rect.height * 0.44,
      );
      final petal = Paint()..color = petals[i % petals.length];
      for (final d in const [
        Offset(-5, 0),
        Offset(5, 0),
        Offset(0, -5),
        Offset(0, 5),
      ]) {
        canvas.drawCircle(f + d, 4, petal);
      }
      canvas.drawCircle(f, 3, Paint()..color = ForestPalette.flowerCenter);
    }
  }

  void _trees(Canvas canvas, Size size, math.Random rnd, Offset glade) {
    final count = (size.height / 70).round();
    final corridor = frame.columnWidth * 0.18 + pathWidth / 2;
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = 30 + rnd.nextDouble() * (size.height - 40);
      final kind = rnd.nextInt(3);
      final scale = 0.8 + rnd.nextDouble() * 0.4;
      final mapY = frame.bottom + (frame.height - y);
      final px =
          frame.columnLeft + pathXAt(pathPoints, mapY) * frame.columnWidth;
      if ((x - px).abs() < corridor + 30) continue;
      if (drawGlade &&
          (Offset(x, y) - glade).dx.abs() < frame.columnWidth * 0.45 &&
          (Offset(x, y) - glade).dy.abs() < 110) {
        continue;
      }
      switch (kind) {
        case 0:
          _roundTree(canvas, Offset(x, y), scale);
        case 1:
          _fir(canvas, Offset(x, y), scale);
        default:
          _bush(canvas, Offset(x, y), scale);
      }
    }
  }

  void _roundTree(Canvas canvas, Offset base, double s) {
    final trunk = Rect.fromLTWH(
      base.dx - 7 * s,
      base.dy - 30 * s,
      14 * s,
      30 * s,
    );
    canvas
      ..drawRect(trunk, Paint()..color = ForestPalette.trunk)
      ..drawRect(trunk, _outline);
    final crowns = [
      (
        Offset(base.dx - 16 * s, base.dy - 42 * s),
        25 * s,
        ForestPalette.leafDark,
      ),
      (
        Offset(base.dx + 16 * s, base.dy - 44 * s),
        27 * s,
        ForestPalette.leafDark,
      ),
      (Offset(base.dx, base.dy - 62 * s), 32 * s, ForestPalette.leafLight),
    ];
    for (final (c, r, color) in crowns) {
      canvas
        ..drawCircle(c, r, Paint()..color = color)
        ..drawCircle(c, r, _outline);
    }
  }

  void _fir(Canvas canvas, Offset base, double s) {
    canvas.drawRect(
      Rect.fromLTWH(base.dx - 5 * s, base.dy - 14 * s, 10 * s, 14 * s),
      Paint()..color = ForestPalette.trunk,
    );
    for (var i = 0; i < 3; i++) {
      final w = (56 - i * 12) * s;
      final top = base.dy - (14 + 22 * i + 34) * s;
      final tri = Path()
        ..moveTo(base.dx, top)
        ..lineTo(base.dx + w / 2, top + 34 * s)
        ..lineTo(base.dx - w / 2, top + 34 * s)
        ..close();
      canvas
        ..drawPath(tri, Paint()..color = ForestPalette.fir)
        ..drawPath(tri, _outline);
    }
  }

  void _bush(Canvas canvas, Offset base, double s) {
    for (final d in const [Offset(-14, -12), Offset(14, -12), Offset(0, -22)]) {
      final c = base + d * s;
      canvas
        ..drawCircle(c, 14 * s, Paint()..color = ForestPalette.bush)
        ..drawCircle(c, 14 * s, _outline);
    }
  }

  void _path(Canvas canvas, math.Random rnd) {
    final path = forestPath(pathPoints, frame);
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.pathEdge
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = pathWidth + 8,
      )
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.path
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = pathWidth,
      );
    final pebble = Paint()..color = ForestPalette.pebble;
    for (final metric in path.computeMetrics()) {
      for (var d = 20.0; d < metric.length; d += 55) {
        final t = metric.getTangentForOffset(d);
        if (t == null) continue;
        final n = Offset(-t.vector.dy, t.vector.dx);
        final off = (rnd.nextDouble() - 0.5) * pathWidth * 0.6;
        canvas.drawCircle(t.position + n * off, 3, pebble);
      }
    }
  }

  @override
  bool shouldRepaint(SectionBackgroundPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.pathWidth != pathWidth ||
      oldDelegate.seed != seed ||
      !identical(oldDelegate.pathPoints, pathPoints);
}

/// The end of the path: misty treetops and a pastel rainbow (map.md §4).
class TopCapPainter extends CustomPainter {
  const TopCapPainter({required this.bright});

  /// Everything completed: the rainbow brightens.
  final bool bright;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ForestPalette.meadow);
    const bands = [
      Color(0xFFFFB3C7),
      Color(0xFFFFD27A),
      Color(0xFFFFE066),
      Color(0xFFB8E0A0),
      Color(0xFFCFC8FF),
    ];
    final c = Offset(size.width / 2, size.height * 0.85);
    for (var i = 0; i < bands.length; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 150 - i * 10.0),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = bands[i].withValues(alpha: bright ? 1 : 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
      );
    }
    final fir = Paint()..color = ForestPalette.fir.withValues(alpha: 0.85);
    for (var row = 0; row < 3; row++) {
      final y = 40.0 + row * 26;
      for (var x = -20.0 + row * 18; x < size.width + 40; x += 48) {
        final tri = Path()
          ..moveTo(x, y - 40)
          ..lineTo(x + 26, y + 6)
          ..lineTo(x - 26, y + 6)
          ..close();
        canvas.drawPath(tri, fir);
      }
    }
  }

  @override
  bool shouldRepaint(TopCapPainter oldDelegate) => oldDelegate.bright != bright;
}
