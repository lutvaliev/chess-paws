// The path data is kept as it is in the source file.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:ui' as ui;

import 'package:chess_paws/core/utils/svg_path.dart';
import 'package:flutter/rendering.dart';

/// Forest scenery from the owner's `forest-trail.svg` (D-025), in the units
/// of that file. A sprite's origin is where it touches the ground (for the
/// bridge: its middle, crossing from bottom to top).
enum ForestSprite {
  broadleaf(Rect.fromLTRB(-31, -56, 31, 5)),
  fir(Rect.fromLTRB(-24, -62, 26, 6)),
  shrub(Rect.fromLTRB(-20, -21, 21, 4)),
  flowers(Rect.fromLTRB(-7, -7, 8, 2)),
  grass(Rect.fromLTRB(-4, -6, 5, 0)),
  bridge(Rect.fromLTRB(-13, -13, 13, 13))
  ;

  const ForestSprite(this.bounds);

  /// Everything the sprite draws, relative to its origin.
  final Rect bounds;

  /// Paints the sprite with its origin at [at].
  void paint(
    Canvas canvas,
    Offset at, {
    double scale = 1,
    double angle = 0,
    bool flip = false,
  }) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..scale(flip ? -scale : scale, scale);
    for (final shape in _art[this]!) {
      shape.paint(canvas);
    }
    canvas.restore();
  }
}

class _Shape {
  _Shape(
    String data, {
    int? fill,
    ui.Gradient? gradient,
    int? stroke,
    double width = 1,
  }) : _path = parseSvgPath(data),
       _fill = fill == null && gradient == null
           ? null
           : (Paint()
               ..color = Color(fill ?? 0xFF000000)
               ..shader = gradient),
       _stroke = stroke == null
           ? null
           : (Paint()
               ..color = Color(stroke)
               ..style = PaintingStyle.stroke
               ..strokeCap = StrokeCap.round
               ..strokeJoin = StrokeJoin.round
               ..strokeWidth = width);

  final Path _path;
  final Paint? _fill;
  final Paint? _stroke;

  void paint(Canvas canvas) {
    if (_fill case final fill?) canvas.drawPath(_path, fill);
    if (_stroke case final stroke?) canvas.drawPath(_path, stroke);
  }
}

final _oak = ui.Gradient.linear(
  const Offset(-15, -51),
  const Offset(14, -4),
  const [Color(0xFFA9C77A), Color(0xFF6F9E59), Color(0xFF3E734E)],
  const [0, 0.55, 1],
);

final _pine = ui.Gradient.linear(
  const Offset(-14, -51),
  const Offset(19, -1),
  const [Color(0xFF83B18A), Color(0xFF4F8768), Color(0xFF315D51)],
  const [0, 0.52, 1],
);

final Map<ForestSprite, List<_Shape>> _art = {
  ForestSprite.broadleaf: [
    _Shape('M-25 0Q-11-6 7-4t22 5q-17 6-41 3z', fill: 0x3B3C6749),
    _Shape(
      'M-7 0c4-5 4-14 2-22l5-3 4 10 9-11 3 3C8-15 4-9 6-1l7 3H-9z',
      fill: 0xFF865338,
    ),
    _Shape('M0-18c3 8 1 13 1 17m8-17-6 7', stroke: 0xFFC18A54, width: 1.2),
    _Shape(
      'M-6-54c6-4 17-3 22 2 7-2 14 5 14 11 7 5 6 13 2 17 4 8-4 14-10 13-5 5-14 5-19 2-5 5-13 3-17-1-7 2-14-1-15-8-6-4-7-13-2-19-1-8 7-15 14-14 3-4 7-5 11-3z',
      gradient: _oak,
      stroke: 0xFF487753,
      width: 0.8,
    ),
    _Shape(
      'M-29-28c3 5 9 7 15 5 4 4 12 5 17 0 4 4 10 3 14 0 6 2 12-1 15-6-1 7-5 12-12 12-4 5-13 5-17 2-5 4-12 4-16 0-8 2-15-3-16-13z',
      fill: 0x8C436E49,
    ),
    _Shape(
      'M-27-37c3-7 10-9 15-6 5-6 14-9 20-4 5-2 11-1 15 3M-22-31q4-4 8-2m9-5q5-4 9 0m8 6q4-3 9 0m-32 11q4-3 8 0',
      stroke: 0xA6DCE6A5,
      width: 1.6,
    ),
    _Shape(
      'M-10-41q-4 4-9 1 4-5 9-1zm28 4q-4 4-8 2 3-5 8-2zm-13 8q-3 4-7 3 2-5 7-3z',
      fill: 0xFFB9D48A,
    ),
  ],
  ForestSprite.fir: [
    _Shape('M-22 0q24-9 48 0-18 7-48 0z', fill: 0x3D3B6149),
    _Shape('M-4 0l1-16h6L4 0z', fill: 0xFF83573E),
    _Shape(
      'M0-61c5 10 10 16 16 20l-5 1c4 6 9 11 15 14-3 2-7 1-10 0 4 8 10 13 17 16-5 3-11 2-16 0l2 4c-8 1-14-1-19-5-6 4-13 6-21 5l3-5c-5 3-11 3-16 1 7-4 13-10 17-16-3 1-7 1-10 0 7-5 11-10 15-15l-5 1C-9-47-5-52 0-61z',
      gradient: _pine,
      stroke: 0xFF477A60,
      width: 0.8,
    ),
    _Shape(
      'M1-42q6 7 15 9M-1-32q-6 7-15 9m18-3q8 8 19 11M-2-18q-7 6-17 7',
      stroke: 0x9CA7C99B,
      width: 1.6,
    ),
    _Shape(
      'M-8-45l5-6m6 13 5 4m-13 6-5 4m17 5 7 4m-7 3 4 2m-22-7-5 3',
      stroke: 0x78305C50,
    ),
  ],
  ForestSprite.shrub: [
    _Shape('M-20 0q18-7 41-1-11 6-37 4z', fill: 0x3D416746),
    _Shape(
      'M-19-2c-5-5-2-11 4-12 0-6 8-9 13-5 4-7 15-5 16 1 8-1 12 8 7 12-3 5-9 4-13 3-5 4-10 4-15 0-4 3-9 3-12 1z',
      fill: 0xFF58834F,
    ),
    _Shape(
      'M-19-4c0-4 4-7 8-6-1-6 6-8 10-4 2-6 10-6 12-1 5-1 9 1 10 6-4-2-7 0-11 2-4-2-8-1-10 2-4-3-8-2-11 1-2-2-5-2-8 0z',
      fill: 0xFF83A85C,
    ),
    _Shape(
      'M-14-9q4-4 8-1m5-5q3-2 6-1m5 4q4-2 6 1M-4-5q4-4 8-2',
      stroke: 0xFFC0D585,
      width: 1.2,
    ),
    _Shape('M-10-8h.1m24 1h.1m-9-6h.1', stroke: 0xFFF7CE9C, width: 2.3),
  ],
  ForestSprite.flowers: [
    _Shape(
      'M0 2q2-4 0-7m0 7q-2-4-5-3m6 2q3-4 5-3',
      stroke: 0xFF6C8A50,
      width: 0.8,
    ),
    _Shape('M0-5h.1m-5 4h.1m11-1h.1', stroke: 0xFFFFF0BA, width: 2.7),
  ],
  ForestSprite.grass: [
    _Shape('M0 0q-2-4-4-4M0 0l1-6m0 6q2-4 4-4', stroke: 0xFF608753, width: 0.9),
  ],
  ForestSprite.bridge: [
    _Shape('M-12-8Q0-11 12-8v20q-12-3-24 0z', fill: 0x5C895738),
    _Shape(
      'M-11-10Q0-13 11-10V9Q0 6-11 9z',
      fill: 0xFFCEA16B,
      stroke: 0xFF9B7048,
    ),
    _Shape(
      'M-10-6Q0-9 10-6m-20 4Q0-5 10-2m-20 4Q0-1 10 2m-20 4Q0 3 10 6',
      stroke: 0xFF896241,
      width: .7,
    ),
    _Shape('M-11-12v22m22-22v22', stroke: 0xFF8B6243, width: 2.3),
  ],
};
