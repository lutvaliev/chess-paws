import 'dart:ui';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/painters/animal_shapes.dart';

/// Shapes of a real chess set in the same 100×100 unit box as the animals
/// (D-036). Sun is white and Moon is black, as in every chess set, and both
/// keep their team badge.
AnimalShape classicShape(Piece piece) {
  final sun = piece.side == Side.white;
  final body = sun ? _ivory : _ebony;
  final trim = sun ? _ivoryTrim : _ebonyTrim;

  ShapePart part(Path path) => ShapePart(path, body);
  DetailPart ring(double y, double width, {double height = 6}) => DetailPart(
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(50, y), width: width, height: height),
        const Radius.circular(3),
      ),
    ),
    trim,
    outlined: true,
  );
  DetailPart mark(Path path) => DetailPart(path, sun ? _mark : trim);

  final base = [part(_box(20, 82, 80, 94, 5))];
  // Low on the body, above the ring, where every shape has room for it.
  const badge = Offset(50, 67);
  final foot = ring(82, 56, height: 5);

  return switch (piece.type) {
    PieceType.pawn => AnimalShape(
      silhouette: [
        ...base,
        part(_body(topY: 48, topHalf: 7)),
        part(_circle(50, 34, 15)),
      ],
      details: [ring(50, 32), foot],
      eyes: const [],
      badgeCenter: badge,
    ),
    PieceType.rook => AnimalShape(
      silhouette: [
        ...base,
        part(_body(topY: 38, topHalf: 15)),
        part(
          Path()..addPolygon(const [
            Offset(26, 16),
            Offset(37, 16),
            Offset(37, 24),
            Offset(44.5, 24),
            Offset(44.5, 16),
            Offset(55.5, 16),
            Offset(55.5, 24),
            Offset(63, 24),
            Offset(63, 16),
            Offset(74, 16),
            Offset(74, 36),
            Offset(66, 43),
            Offset(34, 43),
            Offset(26, 36),
          ], true),
        ),
      ],
      details: [ring(43, 36), foot],
      eyes: const [],
      badgeCenter: badge,
    ),
    PieceType.bishop => AnimalShape(
      silhouette: [
        ...base,
        part(_body(topY: 52, topHalf: 8)),
        part(
          Path()
            ..moveTo(50, 13)
            ..cubicTo(62, 21, 68, 32, 66, 41)
            ..cubicTo(65, 47, 60, 52, 50, 52)
            ..cubicTo(40, 52, 35, 47, 34, 41)
            ..cubicTo(32, 32, 38, 21, 50, 13)
            ..close(),
        ),
        part(_circle(50, 12, 5)),
      ],
      details: [
        // The slanting cut of the hat.
        mark(
          Path()..addPolygon(const [
            Offset(60.5, 20),
            Offset(64, 24.5),
            Offset(52.5, 38),
            Offset(49, 35),
          ], true),
        ),
        ring(53, 36),
        foot,
      ],
      eyes: const [],
      badgeCenter: badge,
    ),
    PieceType.knight => AnimalShape(
      silhouette: [
        ...base,
        part(
          Path()
            ..moveTo(26, 84)
            ..cubicTo(26, 66, 47, 61, 49, 47)
            ..cubicTo(43, 51, 36, 52, 31, 57)
            ..cubicTo(26, 61, 16, 55, 18, 47)
            ..cubicTo(22, 40, 27, 34, 30, 27)
            ..cubicTo(33, 21, 37, 18, 42, 17)
            ..lineTo(44, 7)
            ..lineTo(54, 16)
            ..cubicTo(74, 21, 80, 50, 74, 84)
            ..close(),
        ),
      ],
      details: [
        // Mane, eye and nostril.
        mark(
          Path()
            ..moveTo(55, 21)
            ..cubicTo(68, 27, 74, 43, 71, 60)
            ..cubicTo(67, 45, 63, 33, 52, 24)
            ..close(),
        ),
        mark(_circle(39, 31, 3)),
        mark(_circle(24, 48, 2)),
        foot,
      ],
      eyes: const [],
      badgeCenter: const Offset(54, 66),
    ),
    PieceType.queen => AnimalShape(
      silhouette: [
        ...base,
        part(_body(topY: 44, topHalf: 9)),
        part(
          Path()..addPolygon(const [
            Offset(33, 45),
            Offset(22, 20),
            Offset(37, 31),
            Offset(40, 13),
            Offset(50, 29),
            Offset(60, 13),
            Offset(63, 31),
            Offset(78, 20),
            Offset(67, 45),
          ], true),
        ),
        for (final (x, y) in const <(double, double)>[
          (22, 18),
          (40, 11),
          (60, 11),
          (78, 18),
        ])
          part(_circle(x, y, 4.5)),
      ],
      details: [ring(46, 38), foot],
      eyes: const [],
      badgeCenter: badge,
    ),
    PieceType.king => AnimalShape(
      silhouette: [
        ...base,
        part(_body(topY: 44, topHalf: 9)),
        part(
          Path()
            ..moveTo(34, 45)
            ..lineTo(28, 28)
            ..quadraticBezierTo(50, 14, 72, 28)
            ..lineTo(66, 45)
            ..close(),
        ),
        part(_box(47, 3, 53, 24, 1.5)),
        part(_box(40.5, 8, 59.5, 14, 1.5)),
      ],
      details: [ring(46, 38), foot],
      eyes: const [],
      badgeCenter: badge,
    ),
  };
}

const _ivory = Color(0xFFFFFAEC);
const _ivoryTrim = Color(0xFFE8D5A9);
const _mark = Color(0xFF6B5848);
const _ebony = Color(0xFF3B3354);
const _ebonyTrim = Color(0xFFA79CD6);

Path _circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path _box(double l, double t, double r, double b, double radius) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

/// Half the width of a body where it meets the base.
const _foot = 24.0;

/// The waist: narrow at [topY], wide where it meets the base.
Path _body({
  required double topY,
  required double topHalf,
}) => Path()
  ..moveTo(50 - topHalf, topY)
  ..cubicTo(50 - topHalf, 64, 50 - _foot, 68, 50 - _foot, 84)
  ..lineTo(50 + _foot, 84)
  ..cubicTo(50 + _foot, 68, 50 + topHalf, 64, 50 + topHalf, topY)
  ..close();
