// The path data is kept on one line, as in the spec.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chess_paws/core/utils/svg_path.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:flutter/widgets.dart';

/// Leaf stickers `leaf_1` … `leaf_12` (docs/ux/rewards.md §7.3). An unknown
/// [id] shows the neutral paw.
class GoldenLeaf extends StatelessWidget {
  const GoldenLeaf({required this.id, required this.size, super.key});

  /// Every id with a drawing.
  static Set<String> get ids => _leaves.keys.toSet();

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final leaf = _leaves[id];
    if (leaf == null) return NeutralPaw(size: size);
    return CustomPaint(size: Size.square(size), painter: _LeafPainter(leaf));
  }
}

/// The leaf of the daily quest. Not a sticker, so it never tells which leaf
/// comes next.
class QuestLeaf extends StatelessWidget {
  const QuestLeaf({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LeafPainter(_questLeaf));
}

/// A leaf in a 100-unit box.
class _Leaf {
  _Leaf(int fill, this.shapes, {List<Path> ribs = const [], this.paintExtras})
    : fill = Color(fill),
      ribs = [...ribs];

  final Color fill;

  /// Outlined as one union, then filled.
  final List<Path> shapes;

  /// Midrib and stem lines.
  final List<Path> ribs;
  final void Function(Canvas canvas)? paintExtras;
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter(this.leaf);

  final _Leaf leaf;

  static final _ink = Paint()
    ..color = ForestPalette.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static final _rib = Paint()
    ..color = const Color(0xFF8A5A1E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final fill = Paint()..color = leaf.fill;
    canvas
      ..save()
      ..scale(s);
    // The fill covers the inner half of the stroke: 3 units stay visible.
    for (final shape in leaf.shapes) {
      canvas.drawPath(shape, _ink);
    }
    for (final shape in leaf.shapes) {
      canvas.drawPath(shape, fill);
    }
    for (final rib in leaf.ribs) {
      canvas.drawPath(rib, _rib);
    }
    leaf.paintExtras?.call(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => oldDelegate.leaf != leaf;
}

const _center = Offset(50, 50);

/// [path] turned clockwise by [degrees] about [about].
Path _turn(Path path, double degrees, [Offset about = _center]) {
  final a = degrees * math.pi / 180;
  final c = math.cos(a);
  final s = math.sin(a);
  return path.transform(
    Float64List.fromList([
      c, s, 0, 0, //
      -s, c, 0, 0, //
      0, 0, 1, 0, //
      about.dx - c * about.dx + s * about.dy,
      about.dy - s * about.dx - c * about.dy, 0, 1, //
    ]),
  );
}

Path _oval(double x, double y, double w, double h, [double degrees = 0]) =>
    _turn(
      Path()
        ..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
      degrees,
      Offset(x, y),
    );

Path _line(double x1, double y1, double x2, double y2) => Path()
  ..moveTo(x1, y1)
  ..lineTo(x2, y2);

/// The polygon of [half] and its mirror image on the other side of x = 50.
Path _mirrored(List<Offset> half) => Path()
  ..addPolygon([
    ...half,
    for (final p in half.reversed)
      if (p.dx != 50) Offset(100 - p.dx, p.dy),
  ], true);

const _heart =
    'M50 50 C34 42 32 24 42 22 C47 21 50 25 50 28 C50 25 53 21 58 22 C68 24 66 42 50 50Z';

Path _aspen() {
  // A point of 5 units on top of the circle.
  const c = Offset(50, 44);
  const r = 27.0;
  const half = 0.2;
  Offset at(double a) => c + Offset(math.sin(a) * r, -math.cos(a) * r);
  final from = at(half);
  final to = at(-half);
  return Path()
    ..moveTo(from.dx, from.dy)
    ..arcToPoint(to, radius: const Radius.circular(r), largeArc: true)
    ..quadraticBezierTo(49, 16, 50, 12)
    ..quadraticBezierTo(51, 16, from.dx, from.dy)
    ..close();
}

void _rowanBerries(Canvas canvas) {
  final edge = Paint()
    ..color = ForestPalette.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;
  final fill = Paint()..color = const Color(0xFFD9533A);
  const berries = [Offset(43, 82), Offset(50, 79), Offset(57, 82)];
  for (final b in berries) {
    canvas.drawCircle(b, 4.5, edge);
  }
  for (final b in berries) {
    canvas.drawCircle(b, 4.5, fill);
  }
}

void _lilyFlower(Canvas canvas) {
  const c = Offset(66, 36);
  final petals = [
    for (var i = 0; i < 5; i++)
      Rect.fromCircle(
        center:
            c +
            Offset(
              math.sin(i * 2 * math.pi / 5) * 4.2,
              -math.cos(i * 2 * math.pi / 5) * 4.2,
            ),
        radius: 3.8,
      ),
  ];
  final edge = Paint()
    ..color = ForestPalette.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;
  final fill = Paint()..color = ForestPalette.flowerPink;
  for (final p in petals) {
    canvas.drawOval(p, edge);
  }
  for (final p in petals) {
    canvas.drawOval(p, fill);
  }
  canvas.drawCircle(c, 3, Paint()..color = ForestPalette.flowerCenter);
}

/// An oval whose near end is at (50, 62), turned by [degrees] about it.
Path _chestnutFinger(double w, double h, double degrees) =>
    _turn(_oval(50, 62 - h / 2, w, h), degrees, const Offset(50, 62));

final _questLeaf = _Leaf(
  0xFFF2B632,
  [parseSvgPath('M50 16 C74 30 78 56 50 78 C22 56 26 30 50 16Z')],
  ribs: [_line(50, 28, 50, 86)],
);

final Map<String, _Leaf> _leaves = {
  // Birch.
  'leaf_1': _Leaf(
    0xFFF7D04A,
    [
      _mirrored(const [
        Offset(50, 16),
        Offset(62, 28),
        Offset(60, 32),
        Offset(72, 44),
        Offset(68, 48),
        Offset(74, 60),
        Offset(62, 72),
        Offset(50, 76),
      ]),
    ],
    ribs: [_line(50, 26, 50, 86)],
  ),
  // Oak.
  'leaf_2': _Leaf(
    0xFFD99A2B,
    [
      for (final (x, y, r) in const [
        (50.0, 26.0, 12.0),
        (50.0, 50.0, 18.0),
        (50.0, 68.0, 10.0),
        (64.0, 38.0, 11.0),
        (36.0, 38.0, 11.0),
        (67.0, 56.0, 11.0),
        (33.0, 56.0, 11.0),
      ])
        _oval(x, y, r * 2, r * 2),
    ],
    ribs: [_line(50, 24, 50, 86)],
  ),
  // Maple.
  'leaf_3': _Leaf(
    0xFFE8873A,
    [
      _mirrored(const [
        Offset(50, 14),
        Offset(56, 30),
        Offset(68, 24),
        Offset(66, 40),
        Offset(84, 40),
        Offset(74, 54),
        Offset(78, 64),
        Offset(58, 64),
        Offset(50, 72),
      ]),
    ],
    ribs: [_line(50, 26, 50, 86)],
  ),
  // Clover.
  'leaf_4': _Leaf(
    0xFFC9BE45,
    [
      for (final a in const [0.0, 120.0, -120.0])
        _turn(parseSvgPath(_heart), a),
    ],
    ribs: [_line(50, 50, 54, 86)],
  ),
  // Willow.
  'leaf_5': _Leaf(
    0xFFE6CC55,
    [
      _turn(
        parseSvgPath('M50 12 C63 34 62 62 50 80 C38 62 37 34 50 12Z'),
        20,
      ),
    ],
    ribs: [_turn(_line(50, 20, 50, 86), 20)],
  ),
  // Aspen.
  'leaf_6': _Leaf(0xFFF2B632, [_aspen()], ribs: [_line(50, 44, 50, 86)]),
  // Rowan.
  'leaf_7': _Leaf(
    0xFFE0A030,
    [
      _oval(50, 24, 11, 20),
      for (final y in const [38.0, 52.0, 66.0]) ...[
        _oval(64, y, 11, 20, 50),
        _oval(36, y, 11, 20, -50),
      ],
    ],
    ribs: [_line(50, 78, 50, 30)],
    paintExtras: _rowanBerries,
  ),
  // Fern.
  'leaf_8': _Leaf(
    0xFFB9B84A,
    [
      for (final (y, w) in const [
        (24.0, 12.0),
        (34.0, 18.0),
        (44.0, 24.0),
        (54.0, 28.0),
        (64.0, 30.0),
        (74.0, 26.0),
      ]) ...[
        _oval(50 + w / 2, y, 8, w, 65),
        _oval(50 - w / 2, y, 8, w, -65),
      ],
    ],
    ribs: [_line(50, 86, 50, 18)],
  ),
  // Linden.
  'leaf_9': _Leaf(
    0xFFE3C04F,
    [
      parseSvgPath(
        'M50 80 C30 68 18 52 22 38 C26 24 42 24 50 34 C58 24 74 24 78 38 C82 52 70 68 50 80Z',
      ),
    ],
    ribs: [_line(50, 34, 54, 18), _line(50, 34, 50, 70)],
  ),
  // Water lily.
  'leaf_10': _Leaf(
    0xFFA9C46A,
    [
      Path.combine(
        PathOperation.difference,
        _oval(50, 52, 68, 52),
        Path()..addPolygon(const [
          Offset(50, 52),
          Offset(44, 82),
          Offset(60, 82),
        ], true),
      ),
    ],
    ribs: [
      for (final a in const [0.0, -40.0, 40.0, -80.0, 80.0])
        _turn(_line(50, 52, 50, 30), a, const Offset(50, 52)),
    ],
    paintExtras: _lilyFlower,
  ),
  // Chestnut.
  'leaf_11': _Leaf(
    0xFFD98A35,
    [
      _chestnutFinger(12, 30, 78),
      _chestnutFinger(12, 30, -78),
      _chestnutFinger(15, 40, 38),
      _chestnutFinger(15, 40, -38),
      _chestnutFinger(17, 46, 0),
    ],
    ribs: [_line(50, 62, 50, 86)],
  ),
  // Ginkgo.
  'leaf_12': _Leaf(
    0xFFF5C93B,
    [
      parseSvgPath(
        'M50 66 C40 60 24 54 16 40 C24 22 40 18 48 24 L50 34 L52 24 C60 18 76 22 84 40 C76 54 60 60 50 66Z',
      ),
    ],
    ribs: [_line(50, 66, 50, 86)],
  ),
};
