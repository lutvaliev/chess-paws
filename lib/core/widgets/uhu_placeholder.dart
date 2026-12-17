import 'package:flutter/material.dart';

/// Vector placeholder for Uhu the owl until the Rive character exists.
///
/// Drawn with plain shapes (no emoji font dependency: emoji glyphs are not
/// reliably available to Flutter's text renderer on every device).
class UhuPlaceholder extends StatelessWidget {
  const UhuPlaceholder({this.size = 160, this.dozing = false, super.key});

  final double size;

  /// Eyes half closed (idle help is over, map.md §6 / lesson.md §6).
  final bool dozing;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _OwlPainter(dozing: dozing)),
      ),
    );
  }
}

class _OwlPainter extends CustomPainter {
  const _OwlPainter({required this.dozing});

  final bool dozing;

  static const _feathers = Color(0xFF9C6B3E);
  static const _belly = Color(0xFFF3D9A4);
  static const Color _eyeWhite = Colors.white;
  static const _pupil = Color(0xFF2B2118);
  static const _beak = Color(0xFFF2A33A);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color c) => Paint()..color = c;

    // Ear tufts.
    for (final dir in [-1.0, 1.0]) {
      final tuft = Path()
        ..moveTo(w * (0.5 + dir * 0.18), h * 0.2)
        ..lineTo(w * (0.5 + dir * 0.34), h * 0.04)
        ..lineTo(w * (0.5 + dir * 0.34), h * 0.28)
        ..close();
      canvas.drawPath(tuft, fill(_feathers));
    }

    // Body and belly.
    canvas
      ..drawOval(
        Rect.fromLTWH(w * 0.14, h * 0.12, w * 0.72, h * 0.84),
        fill(_feathers),
      )
      ..drawOval(
        Rect.fromLTWH(w * 0.3, h * 0.5, w * 0.4, h * 0.42),
        fill(_belly),
      );

    // Big friendly eyes.
    for (final dir in [-1.0, 1.0]) {
      final centre = Offset(w * (0.5 + dir * 0.15), h * 0.36);
      canvas
        ..drawCircle(centre, w * 0.14, fill(_eyeWhite))
        ..drawCircle(centre + Offset(0, h * 0.01), w * 0.065, fill(_pupil))
        ..drawCircle(
          centre + Offset(-w * 0.02, -h * 0.015),
          w * 0.022,
          fill(_eyeWhite),
        );
    }

    // Sleepy eyelids cover the upper half of each eye.
    if (dozing) {
      for (final dir in [-1.0, 1.0]) {
        final centre = Offset(w * (0.5 + dir * 0.15), h * 0.36);
        final lid = Rect.fromCircle(center: centre, radius: w * 0.145);
        canvas.drawArc(lid, 3.14159, 3.14159, true, fill(_feathers));
      }
    }

    // Beak.
    final beak = Path()
      ..moveTo(w * 0.45, h * 0.45)
      ..lineTo(w * 0.55, h * 0.45)
      ..lineTo(w * 0.5, h * 0.54)
      ..close();
    canvas.drawPath(beak, fill(_beak));
  }

  @override
  bool shouldRepaint(covariant _OwlPainter oldDelegate) =>
      oldDelegate.dozing != dozing;
}
