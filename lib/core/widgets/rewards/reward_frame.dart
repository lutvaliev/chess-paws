import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:flutter/widgets.dart';

/// Flat color of everything not found yet; 3.37:1 on [ForestPalette.sage].
const Color kUndiscoveredInk = Color(0xFF6F8468);

/// The frame of a sticker or wardrobe tile, in a 100-unit box
/// (docs/ux/rewards.md §7.1).
class RewardFramePainter extends CustomPainter {
  const RewardFramePainter({
    required this.fill,
    required this.edge,
    required this.edgeWidth,
    this.dashed = false,
    this.shadow = false,
    this.field,
  });

  /// Not found yet: sage with a dashed edge, or a [solid] one for the short
  /// answer to a tap with reduced motion.
  const RewardFramePainter.undiscovered({bool solid = false})
    : this(
        fill: ForestPalette.sage,
        edge: kUndiscoveredInk,
        edgeWidth: 2,
        dashed: !solid,
      );

  final Color fill;
  final Color edge;

  /// In box units.
  final double edgeWidth;
  final bool dashed;
  final bool shadow;

  /// Color of the inner field, if any.
  final Color? field;

  static final RRect _frame = RRect.fromLTRBR(
    4,
    4,
    96,
    96,
    const Radius.circular(20),
  );

  /// The inner field: pictures are clipped to it.
  static final RRect fieldShape = RRect.fromLTRBR(
    10,
    10,
    90,
    90,
    const Radius.circular(15),
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 100);
    if (shadow) {
      canvas.drawRRect(
        _frame.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x1F000000),
      );
    }
    canvas.drawRRect(_frame, Paint()..color = fill);
    if (field case final color?) {
      canvas.drawRRect(fieldShape, Paint()..color = color);
    }
    final line = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = edgeWidth;
    if (dashed) {
      final metric = (Path()..addRRect(_frame)).computeMetrics().first;
      // Dash 6, gap 4, stretched a little so that the ring closes evenly.
      final count = (metric.length / 10).round();
      final step = metric.length / count;
      for (var i = 0; i < count; i++) {
        canvas.drawPath(
          metric.extractPath(i * step, i * step + step * 0.6),
          line,
        );
      }
    } else {
      canvas.drawRRect(_frame, line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RewardFramePainter old) =>
      old.fill != fill ||
      old.edge != edge ||
      old.edgeWidth != edgeWidth ||
      old.dashed != dashed ||
      old.shadow != shadow ||
      old.field != field;
}

/// The "new" mark: a yellow star with an ink outline. [size] is the width of
/// the star itself, the outline adds 1/24 on each side.
class NewStar extends StatelessWidget {
  const NewStar({this.size = 24, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const _NewStarPainter(),
  );
}

class _NewStarPainter extends CustomPainter {
  const _NewStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final path = StarPainter.starPath(Offset.zero & Size.square(side));
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = side / 6
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(path, Paint()..color = ForestPalette.starFill);
  }

  @override
  bool shouldRepaint(_NewStarPainter oldDelegate) => false;
}
