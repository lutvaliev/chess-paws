import 'dart:math' as math;

import 'package:chess_paws/core/board/board_signals.dart';
import 'package:chess_paws/core/board/widgets/piece_visual.dart';
import 'package:flutter/widgets.dart';

/// Transient square effect for a host signal (docs/ux/lesson.md §5):
/// miss ripple, found / celebrate sparkle, twinkle, invite flash. Calls
/// [onDone] when finished. Reduced motion: static flash / sparkles for the
/// same duration (no movement).
class SquareSignalEffect extends StatefulWidget {
  const SquareSignalEffect({
    required this.kind,
    required this.reduceMotion,
    required this.onDone,
    super.key,
  });

  final BoardSignalKind kind;
  final bool reduceMotion;
  final VoidCallback onDone;

  /// How long each effect is visible.
  static Duration durationOf(BoardSignalKind kind) => Duration(
    milliseconds: switch (kind) {
      BoardSignalKind.miss => 250,
      BoardSignalKind.found || BoardSignalKind.celebrate => 600,
      BoardSignalKind.twinkle || BoardSignalKind.invite => 300,
    },
  );

  @override
  State<SquareSignalEffect> createState() => _SquareSignalEffectState();
}

class _SquareSignalEffectState extends State<SquareSignalEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SquareSignalEffect.durationOf(widget.kind),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenCompleteOrCancel(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _SignalPainter(
              widget.kind,
              _c.value,
              reduceMotion: widget.reduceMotion,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _SignalPainter extends CustomPainter {
  const _SignalPainter(this.kind, this.t, {required this.reduceMotion});

  final BoardSignalKind kind;
  final double t;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final c = rect.center;
    final s = size.shortestSide;
    final fade = 1 - t;
    switch (kind) {
      case BoardSignalKind.miss:
        if (reduceMotion) {
          canvas.drawRect(
            rect,
            Paint()..color = Color.fromRGBO(255, 255, 255, 0.45 * fade),
          );
          return;
        }
        canvas.drawCircle(
          c,
          s * (0.15 + 0.35 * Curves.easeOut.transform(t)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06
            ..color = Color.fromRGBO(255, 255, 255, 0.8 * fade),
        );
      case BoardSignalKind.found ||
          BoardSignalKind.celebrate ||
          BoardSignalKind.twinkle:
        final count = kind == BoardSignalKind.twinkle ? 4 : 8;
        final spread = reduceMotion ? 0.32 : 0.12 + 0.3 * t;
        final alpha = reduceMotion ? 1.0 : fade;
        final fill = Paint()
          ..color = Color.fromRGBO(255, 246, 176, alpha.clamp(0, 1));
        final edge = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Color.fromRGBO(224, 168, 0, alpha.clamp(0, 1));
        for (var i = 0; i < count; i++) {
          final a = i * 2 * math.pi / count;
          final p = c + Offset(math.cos(a), math.sin(a)) * (s * spread);
          final star = fourPointStar(p, s * 0.07);
          canvas
            ..drawPath(star, fill)
            ..drawPath(star, edge);
        }
      case BoardSignalKind.invite:
        canvas.drawRect(
          rect.deflate(2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = Color.fromRGBO(255, 224, 102, fade),
        );
    }
  }

  @override
  bool shouldRepaint(_SignalPainter old) =>
      old.t != t || old.kind != kind || old.reduceMotion != reduceMotion;
}
