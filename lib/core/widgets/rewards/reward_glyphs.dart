import 'package:chess_paws/core/board/painters/costume_painter.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:flutter/widgets.dart';

/// The album: an open book with a paw and a star (docs/ux/rewards.md §2.2).
class AlbumGlyph extends StatelessWidget {
  const AlbumGlyph({this.width = 40, super.key});

  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 0.8),
    painter: const _BookPainter(),
  );
}

/// The wardrobe: a red scarf on a hook.
class WardrobeGlyph extends StatelessWidget {
  const WardrobeGlyph({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const _ScarfPainter(),
  );
}

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class _BookPainter extends CustomPainter {
  const _BookPainter();

  /// In a 40×32 box.
  @override
  void paint(Canvas canvas, Size size) {
    final book = Path()
      ..moveTo(20, 6)
      ..quadraticBezierTo(11, 0, 1, 4)
      ..lineTo(1, 27)
      ..quadraticBezierTo(11, 23, 20, 30)
      ..quadraticBezierTo(29, 23, 39, 27)
      ..lineTo(39, 4)
      ..quadraticBezierTo(29, 0, 20, 6)
      ..close();
    final ink = _line(ForestPalette.ink, 2);
    final star = StarPainter.starPath(
      Rect.fromCircle(center: const Offset(29.5, 14.5), radius: 6.5),
    );
    canvas
      ..save()
      ..scale(size.width / 40)
      ..drawPath(book, Paint()..color = ForestPalette.bubble)
      ..drawPath(book, ink)
      ..drawLine(const Offset(20, 6), const Offset(20, 30), ink)
      ..drawPath(star, _line(ForestPalette.ink, 2))
      ..drawPath(star, Paint()..color = ForestPalette.starFill)
      ..translate(0.5, 4.5);
    paintPawprint(canvas, const Size.square(20), ForestPalette.neutralPaw);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BookPainter oldDelegate) => false;
}

class _ScarfPainter extends CustomPainter {
  const _ScarfPainter();

  /// In a 36×36 box: a wooden rail with a peg and the scarf hung over it.
  @override
  void paint(Canvas canvas, Size size) {
    final rail = RRect.fromLTRBR(4, 2, 32, 7, const Radius.circular(2));
    canvas
      ..save()
      ..scale(size.shortestSide / 36)
      ..drawRRect(rail, _line(ForestPalette.ink, 4))
      ..drawRRect(rail, Paint()..color = ForestPalette.lockBody);
    paintHangingScarf(canvas, outline: ForestPalette.ink);
    canvas
      ..drawCircle(
        const Offset(18, 8),
        3,
        Paint()..color = ForestPalette.ink,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ScarfPainter oldDelegate) => false;
}
