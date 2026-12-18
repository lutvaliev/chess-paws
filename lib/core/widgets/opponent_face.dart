import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:flutter/material.dart';

/// Placeholder portrait of an opponent, drawn in code until final art
/// exists. Friendly on purpose: even the Wolf smiles. An unknown [id] shows
/// the neutral paw.
class OpponentFace extends StatelessWidget {
  const OpponentFace({required this.id, required this.size, super.key});

  /// Opponents with a portrait.
  static const Set<String> ids = {'hedgehog', 'badger', 'wolf', 'bear'};

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ids.contains(id)
        ? CustomPaint(size: Size.square(size), painter: _FacePainter(id))
        : NeutralPaw(size: size),
  );
}

class _FacePainter extends CustomPainter {
  const _FacePainter(this.id);

  final String id;

  static const _cream = Color(0xFFF6E6CB);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(s / 100);
    switch (id) {
      case 'hedgehog':
        _hedgehog(canvas);
      case 'badger':
        _badger(canvas);
      case 'wolf':
        _wolf(canvas);
      case 'bear':
        _bear(canvas);
    }
    canvas.restore();
  }

  static final _line = Paint()
    ..color = ForestPalette.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static void _shape(Canvas canvas, Path path, Color color) => canvas
    ..drawPath(path, Paint()..color = color)
    ..drawPath(path, _line);

  static void _oval(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Color color, {
    bool outline = true,
  }) {
    final r = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    canvas.drawOval(r, Paint()..color = color);
    if (outline) canvas.drawOval(r, _line);
  }

  /// Eyes, nose and a smile shared by all four.
  static void _features(Canvas canvas, {double eyeY = -4, double noseY = 14}) {
    for (final x in const [-15.0, 15.0]) {
      _oval(canvas, x, eyeY, 9, 11, ForestPalette.ink, outline: false);
      _oval(
        canvas,
        x + 1.5,
        eyeY - 2.5,
        3,
        3,
        const Color(0xFFFFFFFF),
        outline: false,
      );
    }
    _oval(canvas, 0, noseY, 13, 9, ForestPalette.ink, outline: false);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(0, noseY + 5), width: 20, height: 14),
      0.25,
      math.pi - 0.5,
      false,
      _line,
    );
  }

  void _hedgehog(Canvas canvas) {
    final spikes = Path();
    const count = 15;
    for (var i = 0; i <= count * 2; i++) {
      final a = math.pi * (0.9 + 1.2 * i / (count * 2));
      final r = i.isEven ? 37.0 : 47.0;
      final p = Offset(math.cos(a) * r, math.sin(a) * r + 6);
      i == 0 ? spikes.moveTo(p.dx, p.dy) : spikes.lineTo(p.dx, p.dy);
    }
    spikes
      ..quadraticBezierTo(0, 60, math.cos(math.pi * 0.9) * 37, 17)
      ..close();
    _shape(canvas, spikes, const Color(0xFF8B6B52));
    _oval(canvas, 0, 12, 58, 50, _cream);
    _features(canvas, eyeY: 4, noseY: 18);
  }

  void _badger(Canvas canvas) {
    for (final x in const [-28.0, 28.0]) {
      _oval(canvas, x, -28, 20, 20, const Color(0xFF6E6A70));
    }
    final head = Path()
      ..addOval(
        Rect.fromCenter(center: const Offset(0, 4), width: 80, height: 76),
      );
    _shape(canvas, head, const Color(0xFFFBF7EE));
    canvas
      ..save()
      ..clipPath(head);
    for (final x in const [-17.0, 17.0]) {
      _oval(canvas, x, -4, 19, 62, const Color(0xFF6E6A70), outline: false);
    }
    canvas
      ..restore()
      ..drawPath(head, _line);
    for (final x in const [-15.0, 15.0]) {
      _oval(canvas, x, -4, 15, 17, const Color(0xFFFBF7EE), outline: false);
    }
    _features(canvas, noseY: 20);
  }

  void _wolf(Canvas canvas) {
    const grey = Color(0xFF9AA5B1);
    for (final d in const [-1.0, 1.0]) {
      _shape(
        canvas,
        Path()
          ..moveTo(d * 38, -10)
          ..lineTo(d * 34, -46)
          ..lineTo(d * 8, -28)
          ..close(),
        grey,
      );
    }
    final head = Path()
      ..moveTo(0, -32)
      ..quadraticBezierTo(38, -32, 42, 2)
      ..quadraticBezierTo(34, 22, 18, 30)
      ..quadraticBezierTo(0, 50, -18, 30)
      ..quadraticBezierTo(-34, 22, -42, 2)
      ..quadraticBezierTo(-38, -32, 0, -32)
      ..close();
    _shape(canvas, head, grey);
    _oval(canvas, 0, 22, 38, 32, const Color(0xFFEFF2F5), outline: false);
    _features(canvas, noseY: 16);
  }

  void _bear(Canvas canvas) {
    const brown = Color(0xFFA9744A);
    for (final x in const [-29.0, 29.0]) {
      _oval(canvas, x, -27, 26, 26, brown);
      _oval(canvas, x, -27, 12, 12, _cream, outline: false);
    }
    _oval(canvas, 0, 5, 84, 78, brown);
    _oval(canvas, 0, 21, 40, 32, _cream, outline: false);
    _features(canvas, noseY: 15);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.id != id;
}
