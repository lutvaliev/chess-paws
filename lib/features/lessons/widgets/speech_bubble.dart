import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/features/lessons/lesson_controller.dart';
import 'package:flutter/material.dart';

/// Uhu's speech bubble (lesson.md §3.2, §8.4): subtitles (junior) and the
/// no-voice pictogram (toddler: pictogram only, never text).
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    required this.bubble,
    required this.showText,
    required this.maxHeight,
    super.key,
  });

  final BubbleState bubble;

  /// Junior: subtitles on, or the line was not heard.
  final bool showText;
  final double maxHeight;

  /// Subtitle font size (lesson.md §3.2).
  static const double fontSize = 18;

  /// Smallest font the bubble shrinks to before it scrolls.
  static const double minFontSize = 12;
  static const double _lineHeight = 1.25;

  /// Padding + border around the content.
  static const double chrome = 2 * 8 + 2 * 2;

  /// Height a bubble needs for [lines] subtitle lines at [scaler].
  static double heightFor(int lines, TextScaler scaler) =>
      scaler.scale(fontSize) * _lineHeight * lines + chrome + 2;

  /// The largest font size from [fontSize] down to [minFontSize] at which
  /// [text] fits in [width] × [height].
  static double fitFontSize(
    String text,
    TextScaler scaler, {
    required double width,
    required double height,
  }) {
    for (var size = fontSize; size >= minFontSize; size -= 1) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: size, height: _lineHeight),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final fits = painter.height <= height;
      painter.dispose();
      if (fits) return size;
    }
    return minFontSize;
  }

  @override
  Widget build(BuildContext context) {
    final text = showText ? bubble.line.text : null;
    final silent = bubble.silent;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pictogramSize = math.min(56, maxHeight - 20).toDouble();
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final textWidth =
            constraints.maxWidth -
            24 -
            (silent ? pictogramSize + 10 : 0) -
            4;
        final size = text == null || !textWidth.isFinite || textWidth <= 0
            ? fontSize
            : fitFontSize(
                text,
                scaler,
                width: textWidth,
                height: maxHeight - chrome,
              );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (silent)
                SizedBox.square(
                  key: const ValueKey('bubble-pictogram'),
                  dimension: pictogramSize,
                  child: CustomPaint(
                    painter: PictogramPainter(bubble.pictogram),
                  ),
                ),
              if (silent && text != null) const SizedBox(width: 10),
              if (text != null)
                Flexible(
                  // Scrolls only if even the smallest font does not fit.
                  child: SingleChildScrollView(
                    child: Text(
                      text,
                      key: const ValueKey('bubble-text'),
                      textScaler: scaler,
                      style: TextStyle(
                        fontSize: size,
                        height: _lineHeight,
                        color: ForestPalette.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    Widget bubbleBox = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ForestPalette.bubble,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ForestPalette.ink, width: 2),
        ),
        child: content,
      ),
    );
    if (!reduced) {
      bubbleBox = TweenAnimationBuilder<double>(
        key: ValueKey('pop-${bubble.pop}-${bubble.line.key}'),
        tween: Tween(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Transform.scale(
          scale: v,
          alignment: Alignment.centerLeft,
          child: child,
        ),
        child: bubbleBox,
      );
    }
    return AnimatedOpacity(
      opacity: bubble.visible ? 1 : 0,
      duration: const Duration(milliseconds: 300),
      child: ExcludeSemantics(child: bubbleBox),
    );
  }
}

/// Draws a pictogram (lesson.md §8.4) with simple shapes.
class PictogramPainter extends CustomPainter {
  const PictogramPainter(this.pictogram);

  final Pictogram pictogram;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final ink = Paint()
      ..color = ForestPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final square = Rect.fromCenter(center: c, width: s * 0.5, height: s * 0.5);
    switch (pictogram) {
      case Pictogram.tapSquare:
        canvas
          ..drawRect(square, Paint()..color = ForestPalette.moss)
          ..drawRect(square, ink)
          ..drawCircle(c, s * 0.12, Paint()..color = ForestPalette.flowerPink)
          ..drawCircle(c, s * 0.22, ink..strokeWidth = s * 0.03);
      case Pictogram.moveToFlag:
        canvas.drawCircle(
          Offset(s * 0.18, s * 0.7),
          s * 0.12,
          Paint()..color = ForestPalette.trunk,
        );
        _arrow(
          canvas,
          Offset(s * 0.3, s * 0.62),
          Offset(s * 0.66, s * 0.62),
          ink,
        );
        _flag(canvas, Offset(s * 0.8, s * 0.8), s);
      case Pictogram.collect:
        _arrow(
          canvas,
          Offset(s * 0.08, s * 0.5),
          Offset(s * 0.34, s * 0.5),
          ink,
        );
        _carrot(canvas, Offset(s * 0.5, s * 0.5), s);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(s * 0.82, s * 0.55),
            width: s * 0.3,
            height: s * 0.3,
          ),
          0,
          math.pi,
          true,
          Paint()..color = ForestPalette.trunk,
        );
      case Pictogram.capture:
        _arrow(
          canvas,
          Offset(s * 0.1, s * 0.3),
          Offset(s * 0.5, s * 0.55),
          ink,
        );
        canvas
          ..drawCircle(
            Offset(s * 0.68, s * 0.65),
            s * 0.16,
            Paint()..color = ForestPalette.flowerLilac,
          )
          ..drawCircle(
            Offset(s * 0.82, s * 0.35),
            s * 0.1,
            Paint()..color = Colors.white,
          );
      case Pictogram.watch:
        final eye = Path()
          ..moveTo(s * 0.08, c.dy)
          ..quadraticBezierTo(c.dx, s * 0.1, s * 0.92, c.dy)
          ..quadraticBezierTo(c.dx, s * 0.9, s * 0.08, c.dy);
        canvas
          ..drawPath(eye, Paint()..color = Colors.white)
          ..drawPath(eye, ink)
          ..drawCircle(c, s * 0.14, Paint()..color = ForestPalette.ink);
      case Pictogram.tryAgain:
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: s * 0.3),
          -math.pi * 0.2,
          math.pi * 1.6,
          false,
          ink,
        );
        final tip =
            c +
            Offset(math.cos(-math.pi * 0.2), math.sin(-math.pi * 0.2)) *
                s *
                0.3;
        canvas
          ..drawLine(tip, tip + Offset(-s * 0.12, -s * 0.02), ink)
          ..drawLine(tip, tip + Offset(0, s * 0.12), ink);
      case Pictogram.glow:
        canvas
          ..drawRect(square, Paint()..color = ForestPalette.starFill)
          ..drawRect(square, ink);
        for (final d in const [
          Offset(-0.38, -0.38),
          Offset(0.38, -0.38),
          Offset(-0.38, 0.38),
          Offset(0.38, 0.38),
        ]) {
          _sparkle(canvas, c + d * s, s * 0.08, ink);
        }
      case Pictogram.praise:
        const StarPainter(earned: true).paint(canvas, size);
      case Pictogram.play:
        final tri = Path()
          ..moveTo(s * 0.3, s * 0.2)
          ..lineTo(s * 0.8, c.dy)
          ..lineTo(s * 0.3, s * 0.8)
          ..close();
        canvas
          ..drawCircle(c, s * 0.46, Paint()..color = ForestPalette.playGreen)
          ..drawPath(tri, Paint()..color = Colors.white);
    }
  }

  static void _arrow(Canvas canvas, Offset a, Offset b, Paint ink) {
    final d = b - a;
    final n = d / d.distance;
    final side = Offset(-n.dy, n.dx);
    canvas
      ..drawLine(a, b, ink)
      ..drawLine(b, b - n * 8 + side * 6, ink)
      ..drawLine(b, b - n * 8 - side * 6, ink);
  }

  static void _flag(Canvas canvas, Offset base, double s) {
    canvas
      ..drawLine(
        base,
        base - Offset(0, s * 0.6),
        Paint()
          ..color = ForestPalette.trunk
          ..strokeWidth = s * 0.05,
      )
      ..drawPath(
        Path()
          ..moveTo(base.dx, base.dy - s * 0.6)
          ..lineTo(base.dx + s * 0.18, base.dy - s * 0.5)
          ..lineTo(base.dx, base.dy - s * 0.4)
          ..close(),
        Paint()..color = const Color(0xFFFF7A59),
      );
  }

  static void _carrot(Canvas canvas, Offset c, double s) {
    canvas
      ..drawPath(
        Path()
          ..moveTo(c.dx - s * 0.08, c.dy - s * 0.12)
          ..lineTo(c.dx + s * 0.08, c.dy - s * 0.12)
          ..lineTo(c.dx, c.dy + s * 0.2)
          ..close(),
        Paint()..color = const Color(0xFFF2913A),
      )
      ..drawCircle(
        c - Offset(0, s * 0.17),
        s * 0.05,
        Paint()..color = ForestPalette.leafDark,
      );
  }

  static void _sparkle(Canvas canvas, Offset c, double r, Paint ink) {
    canvas
      ..drawLine(c - Offset(r, 0), c + Offset(r, 0), ink)
      ..drawLine(c - Offset(0, r), c + Offset(0, r), ink);
  }

  @override
  bool shouldRepaint(PictogramPainter oldDelegate) =>
      oldDelegate.pictogram != pictogram;
}
