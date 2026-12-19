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

/// Geometry of a hybrid piece, a classic chess silhouette with the
/// animal's details (D-030), in a 100×100 unit box (docs/ux/board.md §3.2).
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

/// The shape of [type] in [palette] colors.
AnimalShape animalShape(PieceType type, PiecePalette palette) => switch (type) {
  PieceType.king => _lion(palette),
  PieceType.queen => _fox(palette),
  PieceType.rook => _beaver(palette),
  PieceType.bishop => _elephant(palette),
  PieceType.knight => _pony(palette),
  PieceType.pawn => _bunny(palette),
};

/// Shared chess-piece body (D-030): a wide foot, a stem that narrows at the
/// waist, and the team scarf as the collar, with its tail hanging right.
/// The badge sits on the collar at (50, 77).
List<ShapePart> _chessBody(
  PiecePalette p, {
  double footHalf = 28,
  double waistHalf = 15,
  double collarTop = 70,
  bool rightStripe = true,
}) {
  const footTop = 84.0;
  final stem = Path()
    ..moveTo(50 - waistHalf - 3, collarTop + 6)
    ..quadraticBezierTo(50 - waistHalf, 76, 50 - footHalf + 6, footTop + 1)
    ..lineTo(50 + footHalf - 6, footTop + 1)
    ..quadraticBezierTo(50 + waistHalf, 76, 50 + waistHalf + 3, collarTop + 6)
    ..close();
  final collarRight = 50 + waistHalf + 6;
  final hangingTail = _poly([
    Offset(collarRight - 8, collarTop + 3),
    Offset(collarRight, collarTop + 3),
    Offset(collarRight + 3, collarTop + 17),
    Offset(collarRight - 5, collarTop + 18),
  ]);
  return [
    ShapePart(stem, p.fur),
    ShapePart(_rrect(50 - footHalf, footTop, 50 + footHalf, 94, 4), p.fur),
    ShapePart(
      _rrect(50 - waistHalf - 6, collarTop, collarRight, collarTop + 8, 4),
      p.band,
    ),
    ShapePart(hangingTail, p.band),
    if (p.bandStripes case final stripes?)
      ShapePart(
        _scarfStripes(
          hangingTail,
          top: collarTop,
          left: 50 - waistHalf - 6,
          right: collarRight,
          rightStripe: rightStripe,
        ),
        stripes,
      ),
  ];
}

/// King: the tallest piece. A cross on a crown band, the lion's mane as a
/// ring of bumps behind the face. 94.
AnimalShape _lion(PiecePalette p) {
  const head = Offset(50, 44);
  return AnimalShape(
    silhouette: [
      ..._chessBody(p, footHalf: 30, waistHalf: 16),
      for (var i = 0; i < 12; i++)
        ShapePart(
          _circle(
            head.dx + 19 * math.cos(i * math.pi / 6),
            head.dy + 19 * math.sin(i * math.pi / 6),
            7,
          ),
          p.mane,
        ),
      ShapePart(
        _poly(const [
          Offset(33, 30),
          Offset(33, 20),
          Offset(41, 26),
          Offset(50, 17),
          Offset(59, 26),
          Offset(67, 20),
          Offset(67, 30),
        ]),
        p.crown,
      ),
      ShapePart(_rrect(47.5, 3, 52.5, 18, 1.5), p.crown),
      ShapePart(_rrect(42.5, 7.5, 57.5, 12.5, 1.5), p.crown),
      ShapePart(_circle(head.dx, head.dy, 16), p.fur),
    ],
    details: [
      DetailPart(_rrect(33, 28, 67, 31.5, 1.5), p.outline),
      DetailPart(_oval(50, 50, 16, 10), p.muzzle),
      DetailPart(
        _poly(const [Offset(47, 46), Offset(53, 46), Offset(50, 49)]),
        p.outline,
      ),
    ],
    eyes: const [Offset(44, 41), Offset(56, 41)],
    badgeCenter: const Offset(50, 77),
  );
}

/// Queen: a crown of five points with round tips, the fox's pointed ears
/// rising beside it and its bushy tail curling up the right side. 92.
AnimalShape _fox(PiecePalette p) {
  final tail = Path()
    ..moveTo(68, 92)
    ..cubicTo(94, 94, 99, 64, 88, 46)
    ..cubicTo(83, 58, 82, 72, 68, 80)
    ..close();
  return AnimalShape(
    silhouette: [
      ShapePart(tail, p.fur),
      ..._chessBody(p, footHalf: 29),
      ShapePart(
        _poly(const [Offset(35, 36), Offset(31, 12), Offset(46, 28)]),
        p.fur,
      ),
      ShapePart(
        _poly(const [Offset(65, 36), Offset(69, 12), Offset(54, 28)]),
        p.fur,
      ),
      ShapePart(
        _poly(const [
          Offset(35, 34),
          Offset(33, 18),
          Offset(41, 26),
          Offset(43, 14),
          Offset(50, 24),
          Offset(57, 14),
          Offset(59, 26),
          Offset(67, 18),
          Offset(65, 34),
        ]),
        p.crown,
      ),
      for (final c in const [
        Offset(33, 17),
        Offset(43, 13),
        Offset(57, 13),
        Offset(67, 17),
      ])
        ShapePart(_circle(c.dx, c.dy, 3), p.crown),
      ShapePart(_circle(50, 46, 16), p.fur),
    ],
    details: [
      DetailPart(
        Path.combine(PathOperation.intersect, tail, _circle(89, 50, 8)),
        p.muzzle,
      ),
      DetailPart(
        _poly(const [Offset(37, 31), Offset(34.5, 18), Offset(43, 28)]),
        p.muzzle,
      ),
      DetailPart(
        _poly(const [Offset(63, 31), Offset(65.5, 18), Offset(57, 28)]),
        p.muzzle,
      ),
      DetailPart(_oval(42, 52, 11, 8), p.muzzle),
      DetailPart(_oval(58, 52, 11, 8), p.muzzle),
      DetailPart(_circle(50, 50, 2.5), p.outline),
    ],
    eyes: const [Offset(44, 43), Offset(56, 43)],
    badgeCenter: const Offset(50, 77),
  );
}

/// Rook: a tower with three battlements, the beaver's flat paddle tail to
/// the left, small round ears and two white teeth. 80.
AnimalShape _beaver(PiecePalette p) {
  final tower = Path()
    ..moveTo(28, 80)
    ..lineTo(31, 40)
    ..lineTo(28, 36)
    ..lineTo(28, 22)
    ..lineTo(37, 22)
    ..lineTo(37, 29)
    ..lineTo(44, 29)
    ..lineTo(44, 22)
    ..lineTo(56, 22)
    ..lineTo(56, 29)
    ..lineTo(63, 29)
    ..lineTo(63, 22)
    ..lineTo(72, 22)
    ..lineTo(72, 36)
    ..lineTo(69, 40)
    ..lineTo(72, 80)
    ..lineTo(78, 84)
    ..lineTo(78, 94)
    ..lineTo(22, 94)
    ..lineTo(22, 84)
    ..close();
  final hangingTail = _poly(const [
    Offset(64, 73),
    Offset(72, 73),
    Offset(75, 87),
    Offset(67, 88),
  ]);
  return AnimalShape(
    silhouette: [
      ShapePart(_oval(16, 88, 30, 11), p.scarf),
      ShapePart(tower, p.fur),
      ShapePart(_circle(33, 21, 5.5), p.fur),
      ShapePart(_circle(67, 21, 5.5), p.fur),
      ShapePart(_rrect(28, 70, 72, 78, 4), p.band),
      ShapePart(hangingTail, p.band),
      if (p.bandStripes case final stripes?)
        ShapePart(
          _scarfStripes(
            hangingTail,
            top: 70,
            left: 28,
            right: 72,
            rightStripe: true,
          ),
          stripes,
        ),
    ],
    details: [
      DetailPart(_circle(33, 21, 2.8), p.muzzle),
      DetailPart(_circle(67, 21, 2.8), p.muzzle),
      DetailPart(_rrect(30, 38, 70, 41, 1.5), p.scarf),
      DetailPart(_oval(50, 55, 24, 14), p.muzzle),
      DetailPart(_oval(50, 51, 9, 5.5), p.outline),
      DetailPart(
        _rrect(45, 57.5, 55, 65, 1.5),
        const Color(0xFFFFFFFF),
        outlined: true,
      ),
    ],
    eyes: const [Offset(42, 46), Offset(58, 46)],
    badgeCenter: const Offset(50, 77),
  );
}

/// Bishop: a pointed mitre with the slit, the elephant's big round ears on
/// both sides and its trunk curling out to the right. 90.
AnimalShape _elephant(PiecePalette p) {
  final mitre = Path()
    ..moveTo(50, 8)
    ..cubicTo(64, 18, 68, 34, 64, 50)
    ..lineTo(36, 50)
    ..cubicTo(32, 34, 36, 18, 50, 8)
    ..close();
  final trunk = Path()
    ..moveTo(50, 46)
    ..cubicTo(50, 58, 57, 63, 64, 58)
    ..quadraticBezierTo(68, 54, 64, 51);
  return AnimalShape(
    silhouette: [
      ..._chessBody(p, collarTop: 68),
      ShapePart(_circle(27, 36, 14), p.fur),
      ShapePart(_circle(73, 36, 14), p.fur),
      ShapePart(mitre, p.fur),
      ShapePart(trunk, p.fur, strokeWidth: 8),
    ],
    details: [
      DetailPart(_circle(26, 37, 8.5), p.muzzle),
      DetailPart(_circle(74, 37, 8.5), p.muzzle),
      DetailPart(
        Path()
          ..moveTo(50, 14)
          ..lineTo(50, 27),
        p.outline,
        outlined: true,
      ),
    ],
    eyes: const [Offset(43, 36), Offset(57, 36)],
    badgeCenter: const Offset(50, 77),
  );
}

/// Knight: a pony's head and neck in profile facing left, on the chess
/// foot, with mane tufts and one ear. 88.
AnimalShape _pony(PiecePalette p) {
  final headNeck = Path()
    ..moveTo(34, 72)
    ..lineTo(34, 52)
    ..quadraticBezierTo(28, 47, 19, 49)
    ..quadraticBezierTo(10, 48, 11, 39)
    ..quadraticBezierTo(14, 29, 27, 23)
    ..quadraticBezierTo(35, 16, 45, 16)
    ..quadraticBezierTo(61, 18, 65, 31)
    ..quadraticBezierTo(69, 50, 66, 72)
    ..close();
  return AnimalShape(
    silhouette: [
      ..._chessBody(p, footHalf: 29, rightStripe: false),
      for (final c in const [
        Offset(56, 16),
        Offset(65, 25),
        Offset(69, 37),
        Offset(70, 50),
        Offset(70, 62),
      ])
        ShapePart(_circle(c.dx, c.dy, 6.5), p.scarf),
      ShapePart(
        _poly(const [Offset(40, 20), Offset(44, 9), Offset(51, 18)]),
        p.fur,
      ),
      ShapePart(headNeck, p.fur),
    ],
    details: [
      DetailPart(_oval(18, 42, 15, 12), p.muzzle),
      DetailPart(_circle(14, 40.5, 1.6), p.outline),
    ],
    eyes: const [Offset(33, 30)],
    badgeCenter: const Offset(50, 77),
  );
}

/// Pawn: the smallest piece, a round head on the chess foot, with the
/// bunny's two long ears and cotton tail. 78.
AnimalShape _bunny(PiecePalette p) {
  return AnimalShape(
    silhouette: [
      ShapePart(_circle(24, 86, 6.5), p.muzzle),
      ..._chessBody(p, footHalf: 25, waistHalf: 13, collarTop: 72),
      ShapePart(
        _rotatedRRect(const Offset(43, 22), 10, 28, 5, -10),
        p.fur,
      ),
      ShapePart(_rotatedRRect(const Offset(57, 22), 10, 28, 5, 10), p.fur),
      ShapePart(_circle(50, 46, 16), p.fur),
    ],
    details: [
      DetailPart(
        _rotatedRRect(const Offset(43, 22), 4.5, 18, 2.25, -10),
        p.muzzle,
      ),
      DetailPart(
        _rotatedRRect(const Offset(57, 22), 4.5, 18, 2.25, 10),
        p.muzzle,
      ),
      DetailPart(_oval(50, 53, 14, 9), p.muzzle),
      DetailPart(_circle(50, 50, 2), p.outline),
    ],
    eyes: const [Offset(44, 43), Offset(56, 43)],
    badgeCenter: const Offset(50, 77),
  );
}
