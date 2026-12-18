import 'dart:ui' as ui;

import 'package:chess_paws/core/utils/svg_path.dart';
import 'package:flutter/material.dart';

/// Uhu the owl, drawn from the design handoff's vector art (D-024) until
/// the Rive character exists. Coordinates are those of the 520 x 338 source.

/// One filled and/or stroked shape of the drawing.
class _Shape {
  _Shape.path(
    String data, {
    this.fill,
    this.stroke,
    this.width = 0,
    this.gradient = false,
  }) : path = parseSvgPath(data);

  _Shape.oval(
    double cx,
    double cy,
    double rx,
    double ry, {
    this.fill,
    this.stroke,
    this.width = 0,
  }) : gradient = false,
       path = Path()
         ..addOval(
           Rect.fromCenter(
             center: Offset(cx, cy),
             width: rx * 2,
             height: ry * 2,
           ),
         );

  _Shape.rrect(
    double x,
    double y,
    double w,
    double h,
    double r, {
    this.fill,
    this.stroke,
    this.width = 0,
  }) : gradient = false,
       path = Path()
         ..addRRect(
           RRect.fromRectAndRadius(
             Rect.fromLTWH(x, y, w, h),
             Radius.circular(r),
           ),
         );

  final Path path;
  final int? fill;
  final int? stroke;
  final double width;

  /// Filled with the feather gradient instead of [fill].
  final bool gradient;

  void paint(Canvas canvas) {
    if (gradient) {
      final b = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(b.topCenter, b.bottomCenter, const [
            Color(0xFFC9844D),
            Color(0xFF9B542F),
          ]),
      );
    } else if (fill case final fill?) {
      canvas.drawPath(path, Paint()..color = Color(fill));
    }
    if (stroke case final stroke?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Color(stroke)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }
}

final _Shape _clearing = _Shape.path(
  'M103 268C72 217 83 114 135 67c51-48 125-46 185-37 76 11 121 46 '
  '141 104 25 75-4 133-54 148-56 17-285 16-304-14Z',
  fill: 0xFFC6D8B6,
);

/// Plants, sparkles, shadow and the branch Uhu sits on.
final _perch = <_Shape>[
  _Shape.path(
    'M104 253c-11-27-24-51-48-71m36 52c-20-2-39-16-42-23 17-4 35 8 42 '
    '23m-17-28c-17-4-25-20-25-33 15 4 27 16 25 33m18 '
    '22c3-15-1-29-7-34-7 13-6 25 7 34M411 256c13-31 24-47 53-70m-33 '
    '37c3-18 11-30 22-34 0 16-11 28-22 34m-9 15c-6-15-3-31 3-39 10 13 '
    '7 28-3 39m8-4c16-1 33-9 39-20-18-2-33 9-39 20',
    fill: 0xFF8FAE81,
    stroke: 0xFF8FAE81,
    width: 3,
  ),
  _Shape.path(
    'M134 93v22m-11-11h22m263-34v26m-13-13h26m-24 59v14m-7-7h14',
    stroke: 0xFFFFF7D7,
    width: 3,
  ),
  _Shape.oval(
    115,
    151,
    3,
    3,
    fill: 0xFFFFF7D7,
  ),
  _Shape.oval(
    437,
    119,
    3,
    3,
    fill: 0xFFFFF7D7,
  ),
  _Shape.oval(
    164,
    67,
    2.5,
    2.5,
    fill: 0xFFFFF7D7,
  ),
  _Shape.oval(
    264,
    294,
    162,
    16,
    fill: 0xFFA4BB95,
  ),
  _Shape.path(
    'M138 270c63 8 218 7 279-7 10-3 15 5 11 12-6 11-97 23-182 22-57 '
    '0-107-4-133-10-15-3-11-16 0-17Z',
    fill: 0xFF8B593A,
  ),
  _Shape.path(
    'M114 272c73 11 212 10 292-6m-253 18c32 4 60 5 94 5m49-2c30-1 55-4 '
    '77-7',
    stroke: 0xFFBF8959,
    width: 3,
  ),
];

/// Uhu up to the pupils.
final _owl = <_Shape>[
  _Shape.path(
    'M215 261c-5 3-10 7-11 13m19-13c-5 3-7 8-7 14m15-13c-4 4-5 9-5 '
    '13m69-13c4 3 8 7 8 12m-16-12c4 3 6 8 6 13m-14-14 5 13',
    stroke: 0xFFD9984B,
    width: 7,
  ),
  _Shape.path(
    'M179 190c-20 9-29 40-26 65 19-1 41-15 53-39m112-32c41 1 60 31 65 '
    '55-24 7-53-2-72-21',
    fill: 0xFF9D5734,
    stroke: 0xFF79442E,
    width: 3,
  ),
  _Shape.path(
    'M153 255c14-10 24-22 32-40m198 24c-16-3-27-10-40-21',
    stroke: 0xFFBF7848,
    width: 3,
  ),
  _Shape.path(
    'M173 141c-13-25-17-53-14-70 19 5 36 15 48 26 25-11 68-11 95 0 '
    '13-12 28-20 49-26 2 21-2 46-15 68 7 18 13 36 13 57 0 52-35 72-93 '
    '72s-95-23-95-72c0-22 4-37 12-55Z',
    gradient: true,
    stroke: 0xFF79442E,
    width: 3,
  ),
  _Shape.path(
    'M171 87c12 4 22 10 29 18l-19 13zm168 0c-12 4-22 10-29 18l19 13z',
    fill: 0xFFE7A777,
  ),
  _Shape.path(
    'M199 218c10-19 29-29 56-29 31 0 49 10 58 29 9 20-5 44-58 '
    '46-49-2-66-24-56-46Z',
    fill: 0xFFEDB878,
  ),
  _Shape.path(
    'M254 136c-17-32-69-27-79 9-12 43 33 69 79 50 46 19 91-7 '
    '79-50-10-36-62-41-79-9Z',
    fill: 0xFFFFDFA4,
  ),
  _Shape.oval(
    218,
    154,
    27,
    28,
    fill: 0xFFFFF7E3,
  ),
  _Shape.oval(
    290,
    154,
    27,
    28,
    fill: 0xFFFFF7E3,
  ),
  _Shape.oval(
    225,
    155,
    9.5,
    12,
    fill: 0xFF263C30,
  ),
  _Shape.oval(
    285,
    155,
    9.5,
    12,
    fill: 0xFF263C30,
  ),
  _Shape.oval(
    228,
    151,
    3.4,
    3.4,
    fill: 0xFFFFFFFF,
  ),
  _Shape.oval(
    288,
    151,
    3.4,
    3.4,
    fill: 0xFFFFFFFF,
  ),
];

/// Half-closed eyelids, over the eyes and under the glasses.
final _lids = <_Shape>[
  _Shape.path(
    'M190 156C190 116 246 116 246 156Z',
    fill: 0xFFFFDFA4,
  ),
  _Shape.path(
    'M262 156C262 116 318 116 318 156Z',
    fill: 0xFFFFDFA4,
  ),
  _Shape.path(
    'M193 156q25 8 50 0m22 0q25 8 50 0',
    stroke: 0xFF79442E,
    width: 4,
  ),
];

/// Glasses, beak, bow tie, book and cap.
final _outfit = <_Shape>[
  _Shape.oval(
    217,
    154,
    31,
    31,
    stroke: 0xFF30463A,
    width: 5,
  ),
  _Shape.oval(
    291,
    154,
    31,
    31,
    stroke: 0xFF30463A,
    width: 5,
  ),
  _Shape.path(
    'M248 152q6-7 12 0m62-5 12-6m-148 6-12-6',
    stroke: 0xFF30463A,
    width: 5,
  ),
  _Shape.oval(
    198,
    183,
    9,
    4,
    fill: 0xFFEDAA84,
  ),
  _Shape.oval(
    310,
    183,
    9,
    4,
    fill: 0xFFEDAA84,
  ),
  _Shape.path(
    'M244 174q10-7 20 0l-9 15h-2z',
    fill: 0xFFE4A13F,
    stroke: 0xFF9E5D27,
    width: 2,
  ),
  _Shape.path(
    'M252 204c-7-5-19-11-23-8-5 4-4 18 0 21 4 3 15-1 23-6m5-7c7-5 '
    '19-11 23-8 5 4 4 18 0 21-4 3-15-1-23-6',
    fill: 0xFF3D6749,
    stroke: 0xFF284833,
    width: 2,
  ),
  _Shape.rrect(
    250,
    201,
    10,
    13,
    3,
    fill: 0xFF67916A,
    stroke: 0xFF284833,
    width: 2,
  ),
  _Shape.path(
    'M229 232q5 6 10 0m12 6q5 6 10 0m11-6q5 6 10 0m-41 14q5 6 10 0m11 '
    '0q5 6 10 0',
    stroke: 0xFFC98853,
    width: 2,
  ),
  _Shape.path(
    'M313 243c11-10 24-10 35-5 10-10 21-11 32-8l5 31c-14-1-23 3-32 '
    '10-11-4-22-4-37 0Z',
    fill: 0xFFFFF0CA,
    stroke: 0xFF435E49,
    width: 3,
  ),
  _Shape.path(
    'm348 239 5 30m-32-23c8-3 14-3 20 0m-19 7c8-3 14-3 20 0m15-9c6-5 '
    '11-6 17-6m-16 13c6-5 11-6 17-6',
    stroke: 0xFFA88E62,
    width: 1.6,
  ),
  _Shape.path(
    'M216 98v-21h76v21c-22 10-54 10-76 0Z',
    fill: 0xFF335642,
    stroke: 0xFF284535,
    width: 3,
  ),
  _Shape.path(
    'm190 73 64-25 64 25-64 22Z',
    fill: 0xFF466E53,
    stroke: 0xFF284535,
    width: 3,
  ),
  _Shape.path(
    'm254 72 48 3v27',
    stroke: 0xFFE6B85C,
    width: 2.5,
  ),
  _Shape.path(
    'M299 101h6l2 13h-9z',
    fill: 0xFFE6B85C,
  ),
];

final List<_Shape> _sprouts = [
  _Shape.path(
    'M110 282c-1-10-5-16-10-21m11 21c2-8 5-12 11-15m302 6c4-10 9-14 '
    '16-16',
    stroke: 0xFF647E56,
    width: 3,
  ),
];

void _paintOwl(Canvas canvas, {required bool dozing}) {
  for (final shape in [..._owl, if (dozing) ..._lids, ..._outfit]) {
    shape.paint(canvas);
  }
}

/// Uhu alone, in a square; his feet stand on the bottom edge.
class UhuPainter extends CustomPainter {
  const UhuPainter({required this.dozing});

  final bool dozing;

  /// The square of the source drawing that holds the owl.
  static const _view = Rect.fromLTWH(122, 10, 272, 272);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _view.width, size.height / _view.height)
      ..translate(-_view.left, -_view.top);
    _paintOwl(canvas, dozing: dozing);
    canvas.restore();
  }

  @override
  bool shouldRepaint(UhuPainter oldDelegate) => oldDelegate.dozing != dozing;
}

/// The whole picture: Uhu reading on his branch in a forest clearing.
class UhuScene extends StatelessWidget {
  const UhuScene({super.key});

  static const double aspectRatio = 520 / 338;

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: RepaintBoundary(child: CustomPaint(painter: _ScenePainter())),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 520, size.height / 338);
    _clearing.paint(canvas);
    for (final shape in _perch) {
      shape.paint(canvas);
    }
    _paintOwl(canvas, dozing: false);
    for (final shape in _sprouts) {
      shape.paint(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) => false;
}
