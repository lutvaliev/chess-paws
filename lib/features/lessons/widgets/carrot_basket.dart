import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The task strip of `collectCarrots` (lesson.md §5.3): a woven basket
/// with one slot per carrot; collected slots fill (fade with reduced
/// motion, a small pop otherwise). Not interactive.
class CarrotBasket extends StatelessWidget {
  const CarrotBasket({
    required this.total,
    required this.collected,
    required this.height,
    super.key,
  });

  final int total;
  final int collected;
  final double height;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final slot = height * 0.6;
    return Semantics(
      label: AppLocalizations.of(context).lessonBasket(collected, total),
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: CustomPaint(
            painter: const _BasketPainter(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                height * 0.5,
                height * 0.08,
                height * 0.5,
                height * 0.28,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < total; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('basket-$i-${i < collected}'),
                        tween: Tween(begin: 0, end: i < collected ? 1 : 0),
                        duration: Duration(milliseconds: reduced ? 150 : 300),
                        builder: (context, t, _) => CustomPaint(
                          size: Size.square(slot),
                          painter: _SlotCarrotPainter(
                            fill: t,
                            pop: reduced ? 1 : 1 + 0.3 * math.sin(t * math.pi),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BasketPainter extends CustomPainter {
  const _BasketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, size.height * 0.35, size.width, size.height * 0.65),
      bottomLeft: Radius.circular(size.height * 0.4),
      bottomRight: Radius.circular(size.height * 0.4),
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
    );
    final weave = Paint()
      ..color = ForestPalette.ink.withValues(alpha: 0.35)
      ..strokeWidth = 1.5;
    canvas.drawRRect(body, Paint()..color = const Color(0xFFB07A4A));
    for (var x = 8.0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, size.height * 0.4),
        Offset(x, size.height * 0.95),
        weave,
      );
    }
    canvas.drawRRect(
      body,
      Paint()
        ..color = ForestPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BasketPainter oldDelegate) => false;
}

class _SlotCarrotPainter extends CustomPainter {
  const _SlotCarrotPainter({required this.fill, required this.pop});

  final double fill;
  final double pop;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final slot = Rect.fromCircle(center: c, radius: s * 0.45);
    canvas
      ..drawOval(slot, Paint()..color = ForestPalette.stone)
      ..drawOval(
        slot,
        Paint()
          ..color = ForestPalette.ink.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    if (fill <= 0) return;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(pop);
    final h = s * 0.8;
    final carrot = Path()
      ..moveTo(-h * 0.2, -h * 0.25)
      ..lineTo(h * 0.2, -h * 0.25)
      ..lineTo(0, h * 0.45)
      ..close();
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(0, -h * 0.36),
          width: h * 0.22,
          height: h * 0.26,
        ),
        Paint()..color = ForestPalette.leafDark.withValues(alpha: fill),
      )
      ..drawPath(
        carrot,
        Paint()..color = const Color(0xFFF2913A).withValues(alpha: fill),
      )
      ..drawPath(
        carrot,
        Paint()
          ..color = ForestPalette.ink.withValues(alpha: fill)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SlotCarrotPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.pop != pop;
}
