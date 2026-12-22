import 'dart:math' as math;

import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Screen-reader label of a stone (map.md §11).
String stoneLabel(AppLocalizations l10n, LessonNode node) =>
    switch (node.status) {
      LessonStatus.current => l10n.mapLessonCurrent(node.number),
      LessonStatus.available => l10n.mapLessonAvailable(node.number),
      LessonStatus.completed => l10n.mapLessonCompleted(
        node.number,
        node.stars ?? 1,
      ),
      LessonStatus.premium => l10n.mapLessonPremium(node.number),
      LessonStatus.sleeping ||
      LessonStatus.unavailable => l10n.mapLessonSleeping(node.number),
    };

/// One stepping stone (map.md §2.1, §4, §5). The tap target is the stone
/// plus 8 pt on every side.
class MapStone extends StatefulWidget {
  const MapStone({
    required this.node,
    required this.diameter,
    required this.starSize,
    required this.onTap,
    this.phase = 0,
    this.kick = 0,
    this.popStars = false,
    super.key,
  });

  final LessonNode node;
  final double diameter;
  final double starSize;
  final ValueChanged<LessonNode> onTap;

  /// Bounce phase offset (non-current stones do not bounce in sync).
  final double phase;

  /// Increment: the current stone bounces bigger once (idle prompt).
  final int kick;

  /// Stars pop in one by one (back from the lesson).
  final bool popStars;

  /// Side of the square box this widget occupies.
  static double boxSize(double diameter) => diameter + 16;

  @override
  State<MapStone> createState() => _MapStoneState();
}

class _MapStoneState extends State<MapStone> with TickerProviderStateMixin {
  late final AnimationController _rustle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final AnimationController _stars = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  var _pressed = false;

  @override
  void initState() {
    super.initState();
    if (widget.popStars) _stars.value = 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.popStars && _stars.value == 0) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _stars.value = 1;
      } else {
        _stars.forward().ignore();
      }
    }
  }

  @override
  void didUpdateWidget(MapStone old) {
    super.didUpdateWidget(old);
    if (widget.popStars && !old.popStars) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _stars.value = 1;
      } else {
        _stars.forward(from: 0).ignore();
      }
    }
  }

  @override
  void dispose() {
    _rustle.dispose();
    _stars.dispose();
    super.dispose();
  }

  bool get _asleep =>
      widget.node.status == LessonStatus.sleeping ||
      widget.node.status == LessonStatus.unavailable;

  void _tap() {
    if (_asleep && !MediaQuery.disableAnimationsOf(context)) {
      _rustle.forward(from: 0).ignore();
    }
    widget.onTap(widget.node);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final node = widget.node;
    final d = widget.diameter;
    final status = node.status;
    final bouncing =
        status == LessonStatus.current || status == LessonStatus.available;

    Widget stone = CustomPaint(
      size: Size.square(d),
      painter: StonePainter(
        status: status,
        flash: _pressed && reduced,
      ),
    );
    if (status == LessonStatus.premium) {
      stone = ColorFiltered(
        colorFilter: const ColorFilter.matrix(_saturation60),
        child: stone,
      );
    }
    if (reduced && bouncing) {
      stone = DecoratedBox(
        // The stone fills the whole box and would hide a ring behind it.
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: ChessPawsColors.of(context).hint,
            width: status == LessonStatus.current ? 6 : 2,
          ),
        ),
        child: stone,
      );
    }
    stone = AnimatedBuilder(
      animation: _rustle,
      builder: (context, child) => Transform.rotate(
        angle: math.sin(_rustle.value * math.pi * 3) * 4 * math.pi / 180,
        child: child,
      ),
      child: AnimatedScale(
        scale: _pressed && !reduced ? 0.92 : 1,
        duration: const Duration(milliseconds: 100),
        child: stone,
      ),
    );
    if (bouncing) {
      final current = status == LessonStatus.current;
      stone = IdleBounce(
        amplitude: current ? 10 : 5,
        rest: Duration(milliseconds: current ? 1400 : 3000),
        phase: widget.phase,
        kick: widget.kick,
        child: stone,
      );
    }

    final box = MapStone.boxSize(d);
    return Semantics(
      button: true,
      label: stoneLabel(l10n, node),
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: _tap,
        child: SizedBox.square(
          dimension: box,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              stone,
              if (status == LessonStatus.completed)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: box - 8 + 2,
                  child: _StarArc(
                    stars: node.stars ?? 1,
                    size: widget.starSize,
                    progress: _stars,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // 60 % saturation (premium look).
  static const List<double> _saturation60 = [
    0.6 + 0.4 * 0.2126, 0.4 * 0.7152, 0.4 * 0.0722, 0, 0, //
    0.4 * 0.2126, 0.6 + 0.4 * 0.7152, 0.4 * 0.0722, 0, 0, //
    0.4 * 0.2126, 0.4 * 0.7152, 0.6 + 0.4 * 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}

class _StarArc extends StatelessWidget {
  const _StarArc({
    required this.stars,
    required this.size,
    required this.progress,
  });

  final int stars;
  final double size;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == 1 ? size * 0.4 : 0,
                left: 2,
                right: 2,
              ),
              child: Transform.scale(
                scale: i < stars ? _pop(i) : 1,
                child: StarSlot(size: size, earned: i < stars),
              ),
            ),
        ],
      ),
    );
  }

  // Stars pop in 120 ms apart.
  double _pop(int i) {
    final t = ((progress.value * 600 - i * 120) / 240).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(t);
  }
}

/// Paints a stone (map.md §4).
class StonePainter extends CustomPainter {
  const StonePainter({required this.status, this.flash = false});

  final LessonStatus status;
  final bool flash;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final asleep =
        status == LessonStatus.sleeping || status == LessonStatus.unavailable;
    final r = size.shortestSide / 2 * (asleep ? 0.85 : 1) - 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * 0.18),
        width: r * 2,
        height: r * 1.9,
      ),
      Paint()..color = const Color(0x26000000),
    );
    if (asleep) {
      canvas
        ..drawCircle(c, r, Paint()..color = ForestPalette.sleepingStone)
        ..save()
        ..clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)))
        ..drawOval(
          Rect.fromLTWH(c.dx - r * 1.1, c.dy - r * 1.3, r * 2.2, r * 0.95),
          Paint()..color = ForestPalette.moss,
        )
        ..restore();
      return;
    }
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = flash
              ? Color.lerp(ForestPalette.stone, Colors.white, 0.5)!
              : ForestPalette.stone,
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = ForestPalette.stoneOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      )
      ..drawArc(
        Rect.fromCircle(center: c, radius: r * 0.72),
        math.pi * 1.1,
        math.pi * 0.5,
        false,
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.12,
      );
    if (status == LessonStatus.completed) {
      canvas
        ..save()
        ..translate(c.dx - r * 0.8, c.dy - r * 0.8);
      paintPawprint(canvas, Size.square(r * 1.6), ForestPalette.stoneEngraving);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(StonePainter oldDelegate) =>
      oldDelegate.status != status || oldDelegate.flash != flash;
}
