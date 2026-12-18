import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:chess_paws/chess/chess.dart';

/// Colors of one team's pieces.
class PiecePalette {
  const PiecePalette({
    required this.fur,
    required this.muzzle,
    required this.scarf,
    required this.badge,
    required this.outline,
    required this.crown,
    Color? band,
    this.bandStripes,
  }) : band = band ?? scarf;

  final Color fur;
  final Color muzzle;

  /// Also colors the beaver's tail and the manes; see [band].
  final Color scarf;

  /// The scarf band and its hanging tail: [scarf] unless a costume scarf is
  /// worn.
  final Color band;

  /// Stripes on the band and its tail, or `null` = plain.
  final Color? bandStripes;
  final Color badge;
  final Color outline;

  /// The lion's crown (gold for both teams).
  final Color crown;

  /// Lion mane: between fur and scarf.
  Color get mane => Color.lerp(fur, scarf, 0.45)!;
}

/// One filled (or thick-stroked) part of a piece's silhouette.
class ShapePart {
  const ShapePart(this.path, this.color, {this.strokeWidth});

  final Path path;
  final Color color;

  /// Draw as a stroke of this width (round caps) instead of a fill.
  final double? strokeWidth;
}

/// A detail drawn on top of the silhouette (not part of the outline).
class DetailPart {
  const DetailPart(this.path, this.color, {this.outlined = false});

  final Path path;
  final Color color;

  /// Whether the detail gets a thin outline of its own.
  final bool outlined;
}

/// Geometry of an animal in a 100×100 unit box (docs/ux/board.md §3.2).
class AnimalShape {
  const AnimalShape({
    required this.silhouette,
    required this.details,
    required this.eyes,
    required this.badgeCenter,
  });

  /// Drawn back to front; outlined as one union.
  final List<ShapePart> silhouette;

  /// Muzzles, noses, teeth, inner ears.
  final List<DetailPart> details;

  /// Eye centres (Ø 7 units).
  final List<Offset> eyes;

  /// Where the team badge (Ø 24) sits on the scarf.
  final Offset badgeCenter;
}

Path _oval(double cx, double cy, double w, double h) =>
    Path()
      ..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

Path _circle(double cx, double cy, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));

Path _rrect(double l, double t, double r, double b, double radius) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

Path _poly(List<Offset> points) => Path()..addPolygon(points, true);

Path _rotatedRRect(Offset c, double w, double h, double radius, double deg) {
  final rect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: w, height: h),
    Radius.circular(radius),
  );
  final a = deg * math.pi / 180;
  final m = Float64List.fromList([
    math.cos(a), math.sin(a), 0, 0, //
    -math.sin(a), math.cos(a), 0, 0, //
    0, 0, 1, 0, //
    c.dx, c.dy, 0, 1, //
  ]);
  return (Path()..addRRect(rect)).transform(m);
}

/// Bean body, scarf band + tail. [top] is the body's top edge.
List<ShapePart> _bodyAndScarf(
  PiecePalette p, {
  double top = 60,
  double left = 22,
  double right = 78,
  bool boxy = false,
  bool rightStripe = true,
}) {
  final hangingTail = _poly([
    Offset(right - 10, top + 4),
    Offset(right - 2, top + 4),
    Offset(right + 2, top + 20),
    Offset(right - 6, top + 21),
  ]);
  return [
    ShapePart(
      boxy
          ? _rrect(left, top, right, 94, 10)
          : (Path()..addOval(Rect.fromLTRB(left, top, right, 94))),
      p.fur,
    ),
    ShapePart(_rrect(left - 2, top, right + 2, top + 10, 5), p.band),
    ShapePart(hangingTail, p.band),
    if (p.bandStripes case final stripes?)
      ShapePart(
        _scarfStripes(
          hangingTail,
          top: top,
          left: left,
          right: right,
          rightStripe: rightStripe,
        ),
        stripes,
      ),
  ];
}

/// Red scarf stripes (docs/ux/rewards.md §7.4). Part of the silhouette list,
/// so heads, manes and trunks cover them like the band itself; they never
/// leave the band, so the outline stays the same. [rightStripe] is off where
/// the neck would leave only a sliver of it.
Path _scarfStripes(
  Path hangingTail, {
  required double top,
  required double left,
  required double right,
  required bool rightStripe,
}) {
  final onTail = Path()
    ..addRect(Rect.fromLTRB(right - 12, top + 11, right + 4, top + 14));
  // Fringe: three lines along the slant of the tail's end.
  for (final x in [right - 5.8, right - 3, right - 0.2]) {
    onTail.addPolygon([
      Offset(x, top + 17),
      Offset(x + 2, top + 17),
      Offset(x + 2.9, top + 22),
      Offset(x + 0.9, top + 22),
    ], true);
  }
  final stripes = Path.combine(PathOperation.intersect, hangingTail, onTail)
    ..addRect(Rect.fromLTRB(left + 3, top, left + 6, top + 10))
    ..addRect(Rect.fromLTRB(left + 9, top, left + 12, top + 10));
  if (rightStripe) {
    stripes.addRect(Rect.fromLTRB(right - 13, top, right - 10, top + 10));
  }
  return stripes;
}

ShapePart _neck(PiecePalette p, double headY, double bodyTop) =>
    ShapePart(_rrect(40, headY, 60, bodyTop + 4, 6), p.fur);

/// The shape of [type] in [palette] colors.
AnimalShape animalShape(PieceType type, PiecePalette palette) => switch (type) {
  PieceType.king => _lion(palette),
  PieceType.queen => _fox(palette),
  PieceType.rook => _beaver(palette),
  PieceType.bishop => _elephant(palette),
  PieceType.knight => _pony(palette),
  PieceType.pawn => _bunny(palette),
};

/// Lion: scalloped mane of 10 bumps, gold crown. Tallest (92).
AnimalShape _lion(PiecePalette p) {
  const head = Offset(50, 40);
  return AnimalShape(
    silhouette: [
      ..._bodyAndScarf(p),
      _neck(p, head.dy, 60),
      for (var i = 0; i < 10; i++)
        ShapePart(
          _circle(
            head.dx + 21 * math.cos(i * math.pi / 5),
            head.dy + 21 * math.sin(i * math.pi / 5),
            8,
          ),
          p.mane,
        ),
      ShapePart(_circle(head.dx, head.dy, 18), p.fur),
      ShapePart(
        _poly(const [
          Offset(39, 15),
          Offset(39, 4),
          Offset(44.5, 9),
          Offset(50, 2),
          Offset(55.5, 9),
          Offset(61, 4),
          Offset(61, 15),
        ]),
        p.crown,
      ),
    ],
    details: [
      DetailPart(_oval(50, 47, 18, 11), p.muzzle),
      DetailPart(
        _poly(const [Offset(47, 42.5), Offset(53, 42.5), Offset(50, 45.5)]),
        p.outline,
      ),
    ],
    eyes: const [Offset(43, 36), Offset(57, 36)],
    badgeCenter: const Offset(50, 74),
  );
}

/// Fox: two tall pointed ears, bushy tail curling up the right side. 88.
AnimalShape _fox(PiecePalette p) {
  final head = Path()
    ..moveTo(50, 64)
    ..cubicTo(37, 60, 29, 50, 30, 41)
    ..arcToPoint(const Offset(70, 41), radius: const Radius.circular(20))
    ..cubicTo(71, 50, 63, 60, 50, 64)
    ..close();
  final tail = Path()
    ..moveTo(66, 92)
    ..cubicTo(96, 94, 100, 58, 86, 38)
    ..cubicTo(80, 52, 80, 70, 66, 78)
    ..close();
  return AnimalShape(
    silhouette: [
      ShapePart(tail, p.fur),
      ..._bodyAndScarf(p),
      _neck(p, 46, 60),
      ShapePart(
        _poly(const [Offset(33, 36), Offset(30, 6), Offset(47, 27)]),
        p.fur,
      ),
      ShapePart(
        _poly(const [Offset(67, 36), Offset(70, 6), Offset(53, 27)]),
        p.fur,
      ),
      ShapePart(head, p.fur),
    ],
    details: [
      DetailPart(
        Path.combine(PathOperation.intersect, tail, _circle(87, 42, 8)),
        p.muzzle,
      ),
      DetailPart(
        _poly(const [Offset(35, 31), Offset(33, 14), Offset(42, 27)]),
        p.muzzle,
      ),
      DetailPart(
        _poly(const [Offset(65, 31), Offset(67, 14), Offset(58, 27)]),
        p.muzzle,
      ),
      DetailPart(_oval(40, 52, 12, 9), p.muzzle),
      DetailPart(_oval(60, 52, 12, 9), p.muzzle),
      DetailPart(_circle(50, 60, 2.5), p.outline),
    ],
    eyes: const [Offset(42, 43), Offset(58, 43)],
    badgeCenter: const Offset(50, 75),
  );
}

/// Beaver: boxy body, flat paddle tail to the left, white teeth. 78.
AnimalShape _beaver(PiecePalette p) {
  return AnimalShape(
    silhouette: [
      ShapePart(_oval(20, 87, 40, 14), p.scarf),
      ..._bodyAndScarf(p, top: 56, left: 19, right: 81, boxy: true),
      ShapePart(_circle(34, 24, 6), p.fur),
      ShapePart(_circle(66, 24, 6), p.fur),
      ShapePart(_circle(50, 40, 20), p.fur),
    ],
    details: [
      DetailPart(_circle(34, 24, 3), p.muzzle),
      DetailPart(_circle(66, 24, 3), p.muzzle),
      DetailPart(_oval(50, 48, 24, 14), p.muzzle),
      DetailPart(_oval(50, 44.5, 9, 5.5), p.outline),
      DetailPart(
        _rrect(45, 51, 55, 59, 1.5),
        const Color(0xFFFFFFFF),
        outlined: true,
      ),
    ],
    eyes: const [Offset(42, 36), Offset(58, 36)],
    badgeCenter: const Offset(50, 72),
  );
}

/// Little elephant: two big round ears, curled trunk to the right. 82.
AnimalShape _elephant(PiecePalette p) {
  final trunk = Path()
    ..moveTo(50, 42)
    ..cubicTo(50, 56, 58, 62, 66, 57)
    ..quadraticBezierTo(70, 53, 66, 50);
  return AnimalShape(
    silhouette: [
      ..._bodyAndScarf(p),
      _neck(p, 34, 60),
      ShapePart(_circle(27, 36, 15), p.fur),
      ShapePart(_circle(73, 36, 15), p.fur),
      ShapePart(_circle(50, 34, 20), p.fur),
      ShapePart(trunk, p.fur, strokeWidth: 9),
    ],
    details: [
      DetailPart(_circle(26, 37, 9), p.muzzle),
      DetailPart(_circle(74, 37, 9), p.muzzle),
    ],
    eyes: const [Offset(43, 31), Offset(57, 31)],
    badgeCenter: const Offset(50, 76),
  );
}

/// Pony: horse head in profile facing left, mane tufts, one ear. 86.
AnimalShape _pony(PiecePalette p) {
  final headNeck = Path()
    ..moveTo(36, 66)
    ..lineTo(36, 51)
    ..quadraticBezierTo(30, 46, 20, 48)
    ..quadraticBezierTo(11, 47, 12, 38)
    ..quadraticBezierTo(15, 28, 28, 22)
    ..quadraticBezierTo(36, 15, 46, 15)
    ..quadraticBezierTo(62, 17, 66, 30)
    ..quadraticBezierTo(70, 48, 66, 66)
    ..close();
  return AnimalShape(
    silhouette: [
      ..._bodyAndScarf(p, rightStripe: false),
      for (final c in const [
        Offset(57, 15),
        Offset(66, 24),
        Offset(70, 36),
        Offset(71, 49),
      ])
        ShapePart(_circle(c.dx, c.dy, 6.5), p.scarf),
      ShapePart(
        _poly(const [Offset(41, 19), Offset(45, 8), Offset(52, 17)]),
        p.fur,
      ),
      ShapePart(headNeck, p.fur),
    ],
    details: [
      DetailPart(_oval(19, 41, 15, 12), p.muzzle),
      DetailPart(_circle(15, 39.5, 1.6), p.outline),
    ],
    eyes: const [Offset(34, 29)],
    badgeCenter: const Offset(50, 76),
  );
}

/// Bunny: two long upright rounded ears, small head, cotton tail. 74.
AnimalShape _bunny(PiecePalette p) {
  return AnimalShape(
    silhouette: [
      ShapePart(_circle(25, 84, 7), p.muzzle),
      ..._bodyAndScarf(p, top: 64, left: 27, right: 73),
      ShapePart(
        _rotatedRRect(const Offset(43, 34), 10, 28, 5, -10),
        p.fur,
      ),
      ShapePart(_rotatedRRect(const Offset(57, 34), 10, 28, 5, 10), p.fur),
      ShapePart(_circle(50, 50, 16), p.fur),
    ],
    details: [
      DetailPart(
        _rotatedRRect(const Offset(43, 34), 4.5, 18, 2.25, -10),
        p.muzzle,
      ),
      DetailPart(
        _rotatedRRect(const Offset(57, 34), 4.5, 18, 2.25, 10),
        p.muzzle,
      ),
      DetailPart(_oval(50, 56, 14, 9), p.muzzle),
      DetailPart(_circle(50, 53, 2), p.outline),
    ],
    eyes: const [Offset(44, 47), Offset(56, 47)],
    badgeCenter: const Offset(50, 79),
  );
}
