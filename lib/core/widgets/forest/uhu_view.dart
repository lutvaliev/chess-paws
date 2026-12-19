import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:chess_paws/core/widgets/uhu_placeholder.dart';
import 'package:flutter/material.dart';

/// Uhu on screen (lesson.md §3.2, map.md §6): talking bob and sound arcs
/// while [speaking], a pointing wing when the line is not audible
/// ([pointing]), dozing eyes, and a slow "thinking" sway while loading.
/// Tapping him calls [onTap] (= Repeat) when given.
class UhuView extends StatefulWidget {
  const UhuView({
    required this.size,
    this.speaking = false,
    this.pointing = false,
    this.dozing = false,
    this.thinking = false,
    this.onTap,
    this.label,
    this.arcColor = const Color(0x99243E30),
    super.key,
  });

  final double size;
  final bool speaking;
  final bool pointing;
  final bool dozing;
  final bool thinking;
  final VoidCallback? onTap;

  /// Screen-reader label when tappable ("Listen again").
  final String? label;

  /// Color of the sound arcs; by default `ink` at 60 %.
  final Color arcColor;

  @override
  State<UhuView> createState() => _UhuViewState();
}

class _UhuViewState extends State<UhuView> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this);
  var _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(UhuView old) {
    super.didUpdateWidget(old);
    if (old.speaking != widget.speaking ||
        old.thinking != widget.thinking ||
        old.pointing != widget.pointing) {
      _sync();
    }
  }

  bool get _bobbing => widget.speaking && !widget.pointing;

  void _sync() {
    final moving =
        !_reduced && !debugDisableIdleLoops && (_bobbing || widget.thinking);
    if (!moving) {
      _loop
        ..stop()
        ..value = 0;
      return;
    }
    final period = widget.thinking && !_bobbing
        ? const Duration(milliseconds: 1200)
        : const Duration(milliseconds: 280);
    if (_loop.duration != period || !_loop.isAnimating) {
      _loop
        ..duration = period
        ..repeat(reverse: true).ignore();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final owl = AnimatedBuilder(
      animation: _loop,
      builder: (context, child) {
        final v = _loop.value * 2 - 1;
        if (_bobbing) {
          return Transform.translate(offset: Offset(0, v * 3), child: child);
        }
        if (widget.thinking) {
          return Transform.rotate(angle: v * 3 * math.pi / 180, child: child);
        }
        return child!;
      },
      child: UhuPlaceholder(size: s, dozing: widget.dozing),
    );
    final body = SizedBox(
      width: s * 1.2,
      height: s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, top: 0, width: s, height: s, child: owl),
          if (widget.speaking && !widget.pointing)
            Positioned(
              left: s * 0.92,
              top: s * 0.18,
              width: s * 0.28,
              height: s * 0.36,
              child: CustomPaint(painter: _ArcsPainter(widget.arcColor)),
            ),
          if (widget.pointing)
            Positioned(
              left: s * 0.78,
              top: s * 0.42,
              width: s * 0.36,
              height: s * 0.2,
              child: const CustomPaint(painter: _WingPainter()),
            ),
        ],
      ),
    );
    final onTap = widget.onTap;
    if (onTap == null) return ExcludeSemantics(child: body);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: body,
      ),
    );
  }
}

class _ArcsPainter extends CustomPainter {
  const _ArcsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2, size.width * 0.08);
    final c = Offset(0, size.height / 2);
    for (var i = 1; i <= 3; i++) {
      final r = size.width * 0.3 * i;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 4,
        math.pi / 2,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcsPainter oldDelegate) => oldDelegate.color != color;
}

class _WingPainter extends CustomPainter {
  const _WingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.3)
      ..quadraticBezierTo(
        size.width * 0.6,
        0,
        size.width,
        size.height * 0.5,
      )
      ..quadraticBezierTo(
        size.width * 0.6,
        size.height,
        0,
        size.height * 0.8,
      )
      ..close();
    canvas
      ..drawPath(path, Paint()..color = const Color(0xFF9D5734))
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_WingPainter oldDelegate) => false;
}
