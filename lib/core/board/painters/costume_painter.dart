import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';

/// Where a hat's origin goes in the 100-unit piece box, its clockwise turn
/// in degrees and its scale (docs/ux/rewards.md §7.4).
typedef HatPlacement = ({Offset at, double degrees, double scale});

/// Placement of [costume] on the animal of [type]; `null` for the scarf,
/// which recolors the scarf band instead.
HatPlacement? hatPlacement(Costume costume, PieceType type) {
  if (costume == Costume.scarfRed) return null;
  final flowers = costume == Costume.crownFlowers;
  return switch (type) {
    // The king's cross and the queen's crown tips leave no room on top, so
    // their hats sit tilted beside the crown (D-030).
    PieceType.king =>
      flowers
          ? (at: const Offset(50, 24), degrees: 0, scale: 0.8)
          : (at: const Offset(68, 27), degrees: 24, scale: 0.8),
    PieceType.queen =>
      flowers
          ? (at: const Offset(50, 24), degrees: 0, scale: 0.8)
          : (at: const Offset(68, 28), degrees: 24, scale: 0.75),
    PieceType.rook => (
      at: Offset(50, flowers ? 22 : 20),
      degrees: 0,
      scale: 0.85,
    ),
    PieceType.bishop =>
      flowers
          ? (at: const Offset(50, 18), degrees: 0, scale: 0.75)
          : (at: const Offset(50, 16), degrees: 0, scale: 0.7),
    PieceType.knight => (
      at: flowers ? const Offset(33, 20) : const Offset(32, 19),
      degrees: -22,
      scale: 0.75,
    ),
    PieceType.pawn =>
      flowers
          ? (at: const Offset(50, 33), degrees: 0, scale: 0.8)
          : (at: const Offset(63, 35), degrees: 28, scale: 0.6),
  };
}

class _HatPart {
  const _HatPart(this.path, this.color, {this.line = 0, this.inside = false});

  final Path path;
  final Color color;

  /// > 0: a line of this width instead of a fill.
  final double line;

  /// Lies within other parts, so it gets no outline.
  final bool inside;
}

/// Paints the hat of [costume] (nothing for the scarf) in the 100-unit box
/// of a piece. [outlineWidth] is the full stroke; the fills cover its inner
/// half. [showSmallDetails] is off on small squares.
void paintHat(
  Canvas canvas,
  Costume costume,
  PieceType type, {
  required Color outline,
  required double outlineWidth,
  required bool showSmallDetails,
}) {
  final place = hatPlacement(costume, type);
  if (place == null) return;
  final parts = _hatParts(costume, star: showSmallDetails);
  final a = place.degrees * math.pi / 180;
  final s = place.scale;
  final toBox = Float64List.fromList([
    s * math.cos(a), s * math.sin(a), 0, 0, //
    -s * math.sin(a), s * math.cos(a), 0, 0, //
    0, 0, 1, 0, //
    place.at.dx, place.at.dy, 0, 1, //
  ]);
  _paintParts(canvas, parts, toBox, s, outline, outlineWidth);
}

List<_HatPart> _hatParts(Costume costume, {required bool star}) =>
    switch (costume) {
      Costume.scarfRed => const [],
      Costume.hatStraw => _straw(),
      Costume.hatWizard => _wizard(star: star),
      Costume.hatWinter => _winter(),
      Costume.crownFlowers => _flowers(),
    };

/// Draws [parts] through [toBox], whose scale is [s]: all outlines first,
/// then the fills.
void _paintParts(
  Canvas canvas,
  List<_HatPart> parts,
  Float64List toBox,
  double s,
  Color outline,
  double outlineWidth,
) {
  final placed = [for (final p in parts) (p, p.path.transform(toBox))];
  for (final (part, path) in placed) {
    if (part.inside) continue;
    canvas.drawPath(path, _stroke(outline, part.line * s + outlineWidth));
  }
  for (final (part, path) in placed) {
    canvas.drawPath(
      path,
      part.line > 0
          ? _stroke(part.color, part.line * s)
          : (Paint()..color = part.color),
    );
  }
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// Paints [costume] on its own, upright, centred and 70 units wide or high,
/// in a 100-unit box (wardrobe tiles and reward cards).
void paintCostumeItem(
  Canvas canvas,
  Costume costume, {
  required Color outline,
}) {
  const extent = 70.0;
  if (costume == Costume.scarfRed) {
    // The scarf covers x 4…32 and y 6…35.3 of its own box.
    const scale = extent / 29.3;
    canvas
      ..save()
      ..translate(50 - 18 * scale, 50 - 20.65 * scale)
      ..scale(scale);
    paintHangingScarf(canvas, outline: outline);
    canvas.restore();
    return;
  }
  const line = 4.0;
  final parts = costume == Costume.crownFlowers
      ? _wreath()
      : _hatParts(costume, star: true);
  final bounds = parts
      .map((p) => p.path.getBounds().inflate(p.line / 2))
      .reduce((a, b) => a.expandToInclude(b));
  final scale = (extent - 2 * line) / math.max(bounds.width, bounds.height);
  final toBox = Float64List.fromList([
    scale, 0, 0, 0, //
    0, scale, 0, 0, //
    0, 0, 1, 0, //
    50 - bounds.center.dx * scale, 50 - bounds.center.dy * scale, 0, 1, //
  ]);
  _paintParts(canvas, parts, toBox, scale, outline, line * 2);
}

/// The striped red scarf hanging in two tails, in a 36-unit box.
void paintHangingScarf(Canvas canvas, {required Color outline}) {
  const cream = Color(0xFFFFF3D6);
  Path tail(Offset a, Offset b, Offset c, Offset d) =>
      Path()..addPolygon([a, b, c, d], true);
  final ink = _stroke(outline, 4);
  final red = Paint()..color = Costume.red;
  final back = tail(
    const Offset(17, 11),
    const Offset(23, 10),
    const Offset(30, 24),
    const Offset(21.5, 27),
  );
  final front = tail(
    const Offset(13, 10),
    const Offset(20, 11),
    const Offset(16.5, 31),
    const Offset(6, 29),
  );
  final fold = Path()
    ..addRRect(
      RRect.fromLTRBR(11.5, 8, 24.5, 15, const Radius.circular(3.5)),
    );
  // Part by part, so the front tail is outlined against the back one.
  for (final (part, stripe, fringe) in [
    (
      back,
      tail(
        const Offset(17, 20.5),
        const Offset(30, 16),
        const Offset(32, 19),
        const Offset(18, 24),
      ),
      const [Offset(22.8, 26.5), Offset(25.7, 25.5), Offset(28.6, 24.5)],
    ),
    (
      front,
      tail(
        const Offset(5, 21),
        const Offset(20, 23.5),
        const Offset(20, 27),
        const Offset(5, 24.5),
      ),
      const [Offset(7.5, 29.3), Offset(11.2, 30), Offset(15, 30.7)],
    ),
    (fold, null, const <Offset>[]),
  ]) {
    for (final at in fringe) {
      canvas.drawLine(at, at + const Offset(0, 2.6), ink);
    }
    canvas.drawPath(part, ink);
    for (final at in fringe) {
      canvas.drawLine(at, at + const Offset(0, 2.6), _stroke(cream, 1.6));
    }
    canvas.drawPath(part, red);
    if (stripe != null) {
      canvas.drawPath(
        Path.combine(PathOperation.intersect, part, stripe),
        Paint()..color = cream,
      );
    }
  }
}

// Hat units: origin = middle of the bottom edge, y up is negative.

Path _ellipse(double cx, double cy, double w, double h) =>
    Path()
      ..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

/// Rounded only at the top.
Path _dome(double half, double top, double bottom, double radius) =>
    Path()..addRRect(
      RRect.fromLTRBAndCorners(
        -half,
        top,
        half,
        bottom,
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      ),
    );

List<_HatPart> _straw() => [
  _HatPart(_dome(8, -13, -2, 6), const Color(0xFFF3D27A)),
  _HatPart(_ellipse(0, -2, 28, 7), const Color(0xFFE8BE5A)),
  _HatPart(
    Path()..addRect(const Rect.fromLTRB(-8, -6.5, 8, -3.5)),
    Costume.red,
  ),
];

List<_HatPart> _wizard({required bool star}) => [
  _HatPart(
    Path()
      ..moveTo(-9, -3)
      ..lineTo(2.9, -19.5)
      ..quadraticBezierTo(4, -21, 4.5, -19.2)
      ..lineTo(9, -3)
      ..close(),
    const Color(0xFF2F7F86),
  ),
  _HatPart(_ellipse(0, -2, 26, 6), const Color(0xFF256870)),
  if (star)
    _HatPart(
      StarPainter.starPath(
        Rect.fromCircle(center: const Offset(0.5, -9), radius: 3.2),
      ),
      const Color(0xFFFFE066),
      inside: true,
    ),
];

List<_HatPart> _winter() => [
  _HatPart(_dome(10, -14, -3, 10), const Color(0xFF3F8FC4)),
  _HatPart(
    Path()..addPolygon(const [
      Offset(-8.1, -6.8),
      Offset(-5.4, -9.4),
      Offset(-2.7, -6.8),
      Offset(0, -9.4),
      Offset(2.7, -6.8),
      Offset(5.4, -9.4),
      Offset(8.1, -6.8),
    ], false),
    const Color(0xFFFFFDF5),
    line: 1.4,
    inside: true,
  ),
  _HatPart(
    Path()..addRRect(
      RRect.fromLTRBR(-11, -5, 11, 0, const Radius.circular(2.5)),
    ),
    const Color(0xFFFFE9B8),
  ),
  _HatPart(
    Path()..addOval(Rect.fromCircle(center: const Offset(0, -15), radius: 3.5)),
    const Color(0xFFFFE9B8),
  ),
];

const _pink = Color(0xFFFFB3C7);
const _cream = Color(0xFFFFFDF5);
const _yellow = Color(0xFFFFE066);
const _vine = Color(0xFF5E9C4A);

List<_HatPart> _flower(Offset center, Color color) => [
  _HatPart(
    Path()..addOval(Rect.fromCircle(center: center, radius: 3.6)),
    color,
  ),
  _HatPart(
    Path()..addOval(Rect.fromCircle(center: center, radius: 1.4)),
    const Color(0xFFF2A33A),
    inside: true,
  ),
];

List<_HatPart> _flowers() {
  const flowers = [
    (Offset(-12, -1), _pink),
    (Offset(-6, -3.5), _cream),
    (Offset(0, -4.5), _yellow),
    (Offset(6, -3.5), _cream),
    (Offset(12, -1), _pink),
  ];
  return [
    _HatPart(
      Path()
        ..moveTo(-12, -1)
        ..quadraticBezierTo(0, -8, 12, -1),
      _vine,
      line: 2.5,
    ),
    for (final (center, color) in flowers) ..._flower(center, color),
  ];
}

/// The flower crown lying on its own: the whole ring, back flowers first.
List<_HatPart> _wreath() {
  const flowers = [
    (Offset(0, -8), _yellow),
    (Offset(-8.5, -5.7), _cream),
    (Offset(8.5, -5.7), _cream),
    (Offset(-12, 0), _pink),
    (Offset(12, 0), _pink),
    (Offset(-8.5, 5.7), _cream),
    (Offset(8.5, 5.7), _cream),
    (Offset(0, 8), _yellow),
  ];
  return [
    _HatPart(_ellipse(0, 0, 24, 16), _vine, line: 2.5),
    for (final (center, color) in flowers) ..._flower(center, color),
  ];
}
