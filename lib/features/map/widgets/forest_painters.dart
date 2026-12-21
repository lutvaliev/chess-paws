import 'dart:math' as math;
import 'dart:ui' show Tangent;

import 'package:chess_paws/core/widgets/forest/forest_art.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/features/map/map_layout.dart';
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

/// Draws the smooth path through [points] (Catmull-Rom as cubics).
Path forestPath(List<Offset> points, SectionFrame frame) {
  final p = [for (final m in points) frame.toCanvas(m)];
  final path = Path();
  if (p.isEmpty) return path;
  // The trail starts in the first glade.
  path.moveTo(p.first.dx, p.first.dy);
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

/// The sandy trail on the part of the map that [area] shows.
void _paintTrail(Canvas canvas, Rect area, Path trail, double width) {
  // Only the visible stretch: stroking the whole map's trail is slow.
  final visible = Path();
  for (final metric in trail.computeMetrics()) {
    double? from;
    var to = 0.0;
    for (var d = 0.0; d < metric.length + 10; d += 10) {
      final y = metric.getTangentForOffset(d)?.position.dy;
      if (y == null || y < area.top - 60 || y > area.bottom + 60) continue;
      from ??= d;
      to = d + 10;
    }
    if (from != null) {
      visible.addPath(metric.extractPath(from, to), Offset.zero);
    }
  }
  Paint stroke(double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w;
  canvas
    ..drawPath(
      visible.shift(const Offset(0, 3)),
      stroke(width + 7)..color = ForestPalette.pathShade,
    )
    ..drawPath(
      visible,
      stroke(width)
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ForestPalette.path,
            ForestPalette.pathLight,
            ForestPalette.pathDeep,
            ForestPalette.path,
          ],
          stops: [0, 0.4, 0.8, 1],
        ).createShader(area),
    );
  // Small scuffs along the way. They depend only on the distance walked,
  // so they also match where two sections meet.
  final scuff = stroke(2.4)..color = ForestPalette.pathScuff;
  for (final metric in trail.computeMetrics()) {
    for (var i = 0, d = 20.0; d < metric.length; i++, d += 31) {
      final t = metric.getTangentForOffset(d);
      if (t == null || !area.inflate(20).contains(t.position)) continue;
      final normal = Offset(-t.vector.dy, t.vector.dx);
      final side = const [-0.28, 0.2, -0.05, 0.3, -0.18][i % 5];
      final at = t.position + normal * (side * width);
      canvas.drawLine(at, at + t.vector * (i.isEven ? 6 : 3), scuff);
    }
  }
}

/// A scenery sprite placed on a section canvas.
typedef _Plant = ({ForestSprite sprite, Offset at, double scale, bool flip});

/// What decides where the plants of a section grow.
@immutable
final class _PlantsKey {
  const _PlantsKey(
    this.seed,
    this.size,
    this.frame,
    this.metrics,
    this.points, {
    required this.brook,
  });

  final int seed;
  final Size size;
  final SectionFrame frame;
  final MapMetrics metrics;
  final bool brook;
  final List<Offset> points;

  @override
  bool operator ==(Object other) =>
      other is _PlantsKey &&
      other.seed == seed &&
      other.size == size &&
      other.frame == frame &&
      identical(other.metrics, metrics) &&
      other.brook == brook &&
      listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(
    seed,
    size,
    frame,
    identityHashCode(metrics),
    brook,
    Object.hashAll(points),
  );
}

/// Background of one map section: meadow, brook, trail, glade clearing and
/// plants (map.md §4). Static: repaints only when the frame changes.
class SectionBackgroundPainter extends CustomPainter {
  const SectionBackgroundPainter({
    required this.frame,
    required this.pathPoints,
    required this.metrics,
    required this.seed,
    this.brook = false,
  });

  final SectionFrame frame;
  final List<Offset> pathPoints;
  final MapMetrics metrics;
  final int seed;

  /// A brook with a bridge runs between the glade and the first stone.
  final bool brook;

  /// Placed plants of recently painted sections: placing them takes about a
  /// thousand tries per section, too slow for every paint while scrolling.
  static final _placed = <_PlantsKey, List<_Plant>>{};
  static const _placedMax = 48;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    // The trail runs through the whole map; draw only this section's part.
    // Unclipped, the section above (painted later) would draw its trail
    // over this section's stones, stars and sign.
    canvas
      ..clipRect(area, doAntiAlias: false)
      ..drawRect(
        area,
        Paint()
          // Starts and ends in the same color, so sections join unseen.
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ForestPalette.meadow,
              ForestPalette.meadowLight,
              ForestPalette.meadowDeep,
              ForestPalette.meadow,
            ],
            stops: [0, 0.4, 0.8, 1],
          ).createShader(area),
      );
    final rnd = math.Random(seed);
    final glade = frame.toCanvas(
      Offset(0.5, frame.bottom + metrics.gladeHeight / 2),
    );
    final trail = forestPath(pathPoints, frame);
    _contours(canvas, size, rnd);
    _glow(canvas, glade, frame.columnWidth * 0.9, 210);
    final bridge = brook ? _bridgeAt(trail, glade) : null;
    if (bridge != null) _brook(canvas, size, bridge.position);
    _paintTrail(canvas, area, trail, metrics.pathWidth);
    if (bridge != null) {
      ForestSprite.bridge.paint(
        canvas,
        bridge.position,
        scale: metrics.pathWidth / 17,
        // The sprite crosses upwards (-y).
        angle: math.atan2(bridge.vector.dy, bridge.vector.dx) + math.pi / 2,
      );
    }
    final key = _PlantsKey(
      seed,
      size,
      frame,
      metrics,
      List.unmodifiable(pathPoints),
      brook: brook,
    );
    // The random draws before the plants are always the same for a key, so
    // a cached placement is the one this paint would make.
    var plants = _placed.remove(key);
    plants ??= List.unmodifiable(
      _plants(size, rnd, trail, glade, bridge?.position),
    );
    _placed[key] = plants; // Most recent last.
    if (_placed.length > _placedMax) _placed.remove(_placed.keys.first);
    for (final plant in plants) {
      plant.sprite.paint(
        canvas,
        plant.at,
        scale: plant.scale,
        flip: plant.flip,
      );
    }
  }

  /// Soft pale lines: the meadow's gentle slopes.
  void _contours(Canvas canvas, Size size, math.Random rnd) {
    final line = Paint()
      ..color = ForestPalette.contour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (var y = 70.0; y < size.height - 40; y += 150) {
      final bend = 24 + rnd.nextDouble() * 12;
      final path = Path()..moveTo(-10, y);
      final w = size.width + 20;
      path
        ..cubicTo(w * 0.2, y - bend, w * 0.3, y + bend, w * 0.5, y)
        ..cubicTo(w * 0.7, y - bend, w * 0.8, y + bend * 0.6, w, y - 8);
      canvas.drawPath(path, line);
    }
  }

  /// Sunlight that fades out to nothing at the rim of its oval.
  void _glow(Canvas canvas, Offset c, double width, double height) {
    final circle = Rect.fromCircle(center: Offset.zero, radius: width / 2);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(1, height / width)
      ..drawOval(
        circle,
        Paint()
          ..shader = const RadialGradient(
            colors: [ForestPalette.sunlight, Color(0x00FFF5C5)],
            stops: [0.2, 1],
          ).createShader(circle),
      )
      ..restore();
  }

  /// Where the trail crosses the brook: halfway between the glade's emblem
  /// and the first stone.
  Tangent? _bridgeAt(Path trail, Offset glade) {
    final emblemTop = glade.dy - metrics.emblemSize * 0.6;
    final stoneBottom =
        frame.height -
        metrics.gladeHeight -
        metrics.stoneSpacing / 2 +
        metrics.stoneDiameter / 2;
    final y = (emblemTop + stoneBottom) / 2;
    for (final metric in trail.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 2) {
        final t = metric.getTangentForOffset(d);
        if (t != null && t.position.dy <= y) return t;
      }
    }
    return null;
  }

  void _brook(Canvas canvas, Size size, Offset bridge) {
    double waterY(double x) => bridge.dy + 7 * math.sin((x - bridge.dx) / 48);
    final water = Path()..moveTo(-20, waterY(-20));
    for (var x = -12.0; x <= size.width + 20; x += 8) {
      water.lineTo(x, waterY(x));
    }
    final width = metrics.pathWidth * 0.62;
    Paint stroke(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    canvas
      ..drawPath(water, stroke(width + 9)..color = ForestPalette.brookBank)
      ..drawPath(
        water,
        stroke(width)
          ..shader = const LinearGradient(
            colors: [
              ForestPalette.brookDeep,
              ForestPalette.brookLight,
              ForestPalette.brookDeep,
            ],
          ).createShader(Offset.zero & size),
      );
    final ripple = stroke(1.8)
      ..color = ForestPalette.ripple
      ..strokeCap = StrokeCap.round;
    for (var i = 0, x = 6.0; x < size.width; i++, x += 34) {
      final y = waterY(x) + (i.isEven ? -width * 0.22 : width * 0.2);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 9, y - 3, x + 18, y),
        ripple,
      );
    }
  }

  /// Trees, bushes, flowers and grass, far ones first. Nothing grows where
  /// the trail, a stone with its stars, Uhu, the glade or its sign can be.
  List<_Plant> _plants(
    Size size,
    math.Random rnd,
    Path trail,
    Offset glade,
    Offset? bridge,
  ) {
    final m = metrics;
    final taken = <Rect>[
      // Emblem with the sleeping "z z z" above and the sign below.
      Rect.fromLTRB(
        glade.dx - math.max(m.emblemSize * 0.95, m.showSigns ? 136 : 0),
        glade.dy - m.emblemSize * 0.6 - 26,
        glade.dx + math.max(m.emblemSize * 0.95, m.showSigns ? 136 : 0),
        glade.dy + m.emblemSize * 0.4 + (m.showSigns ? 84 : 14),
      ),
      if (bridge != null)
        Rect.fromCircle(center: bridge, radius: m.pathWidth * 0.9),
    ];
    for (final point in pathPoints) {
      final y = point.dy - frame.bottom;
      if (y <= m.gladeHeight || y >= frame.height) continue;
      final stone = frame.toCanvas(point);
      final r = m.stoneDiameter / 2;
      taken
        ..add(
          Rect.fromLTRB(
            stone.dx - r - 12,
            stone.dy - r - m.starSize - 16,
            stone.dx + r + 12,
            stone.dy + r + 10,
          ),
        )
        // Uhu on his stump, and the sound waves beside him.
        ..add(
          Rect.fromLTRB(
            -m.uhuSize * 0.65,
            -m.uhuSize * 1.35,
            m.uhuSize * 0.95,
            6,
          ).shift(
            Offset(
              frame.columnLeft + MapLayout.uhuX(point.dx) * frame.columnWidth,
              stone.dy + r,
            ),
          ),
        );
    }
    final reach = Rect.fromLTRB(0, -100, size.width, size.height + 100);
    for (final metric in trail.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 16) {
        final at = metric.getTangentForOffset(d)?.position;
        if (at == null || !reach.contains(at)) continue;
        taken.add(
          Rect.fromCircle(center: at, radius: m.pathWidth / 2 + 4),
        );
      }
    }

    final plants = <_Plant>[];
    void grow(
      List<ForestSprite> kinds, {
      required int attempts,
      required double minScale,
      required double gap,
    }) {
      for (var i = 0; i < attempts; i++) {
        // Always the same number of draws, whatever is rejected.
        final sprite = kinds[rnd.nextInt(kinds.length)];
        final at = Offset(
          rnd.nextDouble() * size.width,
          rnd.nextDouble() * size.height,
        );
        final scale = minScale * (1 + rnd.nextDouble() * 0.3);
        final flip = rnd.nextBool();
        final b = sprite.bounds;
        final half = math.max(-b.left, b.right) * scale;
        final box = Rect.fromLTRB(
          at.dx - half,
          at.dy + b.top * scale,
          at.dx + half,
          at.dy + b.bottom * scale,
        );
        // Cut by the screen's side: fine. Cut by the next section: not.
        if (box.top < 2 || box.bottom > size.height - 2) continue;
        if (bridge != null && (at.dy - bridge.dy).abs() < 32) continue;
        if (taken.any(box.overlaps)) continue;
        if (plants.any((p) => (p.at - at).distance < gap)) continue;
        plants.add((sprite: sprite, at: at, scale: scale, flip: flip));
      }
    }

    final tries = size.width * size.height / 1000;
    grow(
      const [ForestSprite.broadleaf, ForestSprite.fir, ForestSprite.fir],
      attempts: tries.round(),
      minScale: 1.3,
      gap: 46,
    );
    grow(
      const [ForestSprite.shrub],
      attempts: (tries * 0.6).round(),
      minScale: 1.2,
      gap: 44,
    );
    grow(
      const [ForestSprite.flowers, ForestSprite.grass, ForestSprite.grass],
      attempts: (tries * 0.4).round(),
      minScale: 1.7,
      gap: 30,
    );
    return plants..sort((a, b) => a.at.dy.compareTo(b.at.dy));
  }

  @override
  bool shouldRepaint(SectionBackgroundPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.metrics != metrics ||
      oldDelegate.seed != seed ||
      oldDelegate.brook != brook ||
      !listEquals(oldDelegate.pathPoints, pathPoints);
}

/// The end of the trail: a misty tree line and a pastel rainbow (map.md §4).
class TopCapPainter extends CustomPainter {
  const TopCapPainter({
    required this.bright,
    required this.frame,
    required this.pathPoints,
    required this.pathWidth,
  });

  /// Everything completed: the rainbow brightens.
  final bool bright;
  final SectionFrame frame;
  final List<Offset> pathPoints;
  final double pathWidth;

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
    final area = Offset.zero & size;
    final trail = forestPath(pathPoints, frame);
    final rnd = math.Random(7);
    void row(double y, double scale, double step, {bool onTrail = true}) {
      for (var x = rnd.nextDouble() * step; x < size.width + step; x += step) {
        final sprite = rnd.nextInt(3) == 0
            ? ForestSprite.broadleaf
            : ForestSprite.fir;
        final at = Offset(x, y + rnd.nextDouble() * 10);
        final s = scale * (0.9 + rnd.nextDouble() * 0.25);
        if (!onTrail && _touches(trail, at, 32 * s)) continue;
        sprite.paint(canvas, at, scale: s);
      }
    }

    // Far trees fade into the mist.
    canvas.saveLayer(area, Paint()..color = const Color(0x80000000));
    row(size.height * 0.5, 1.1, 40);
    canvas
      ..restore()
      ..save()
      ..clipRect(area, doAntiAlias: false);
    _paintTrail(canvas, area, trail, pathWidth);
    canvas.restore();
    // The trail slips away behind the bushes.
    final end = frame.toCanvas(pathPoints.last);
    for (final dx in const [-26.0, 26.0, 0.0]) {
      ForestSprite.shrub.paint(
        canvas,
        end + Offset(dx, dx == 0 ? 30 : 22),
        scale: pathWidth / 16,
        flip: dx > 0,
      );
    }
    row(size.height - 14, 1.5, 52, onTrail: false);
  }

  /// Whether a tree at [base], [half] wide to each side, stands on [trail].
  bool _touches(Path trail, Offset base, double half) {
    for (final metric in trail.computeMetrics()) {
      for (var d = metric.length; d > 0; d -= 12) {
        final at = metric.getTangentForOffset(d)?.position;
        if (at == null || at.dy > base.dy + 10) break;
        if (at.dy > base.dy - 95 &&
            (at.dx - base.dx).abs() < half + pathWidth / 2) {
          return true;
        }
      }
    }
    return false;
  }

  @override
  bool shouldRepaint(TopCapPainter oldDelegate) =>
      oldDelegate.bright != bright ||
      oldDelegate.frame != frame ||
      oldDelegate.pathWidth != pathWidth ||
      !listEquals(oldDelegate.pathPoints, pathPoints);
}
