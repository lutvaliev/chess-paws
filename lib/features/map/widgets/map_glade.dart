import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:flutter/material.dart';

/// The glade (chapter) centrepiece: emblem, sleeping bushes, flower ring,
/// wooden sign (junior) and premium lock (map.md §2.2, §4, §5).
class MapGlade extends StatefulWidget {
  const MapGlade({
    required this.chapter,
    required this.emblemSize,
    required this.label,
    required this.onTap,
    this.title,
    this.waking = false,
    this.onWoke,
    super.key,
  });

  final ChapterNode chapter;
  final double emblemSize;

  /// Semantics header label ("Chapter 2: The Bunny, still sleeping").
  final String label;

  /// Junior sign text, `null` in toddler mode (no text).
  final String? title;
  final VoidCallback onTap;

  /// The glade just woke up: bushes slide off, the animal jumps once.
  final bool waking;
  final VoidCallback? onWoke;

  @override
  State<MapGlade> createState() => _MapGladeState();
}

class _MapGladeState extends State<MapGlade> with TickerProviderStateMixin {
  late final AnimationController _wake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final AnimationController _rustle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeWake();
  }

  @override
  void didUpdateWidget(MapGlade old) {
    super.didUpdateWidget(old);
    if (widget.waking && !old.waking) {
      _started = false;
      _maybeWake();
    }
  }

  void _maybeWake() {
    if (!widget.waking || _started) return;
    _started = true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    _wake.duration = Duration(milliseconds: reduced ? 200 : 800);
    _wake.forward(from: 0).then((_) => widget.onWoke?.call()).ignore();
  }

  @override
  void dispose() {
    _wake.dispose();
    _rustle.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.chapter.status == ChapterStatus.sleeping &&
        !MediaQuery.disableAnimationsOf(context)) {
      _rustle.forward(from: 0).ignore();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.chapter.status;
    final e = widget.emblemSize;
    final sleeping = status == ChapterStatus.sleeping;
    final showBushes = sleeping || widget.waking;
    final title = widget.title;
    final reduced = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      header: true,
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: SizedBox(
          width: e * 1.9,
          height: e + (title != null ? 56 : 12),
          child: AnimatedBuilder(
            animation: Listenable.merge([_wake, _rustle]),
            builder: (context, _) {
              final w = _wake.value;
              final jump = widget.waking && !reduced
                  ? math.sin((w * 2).clamp(0.0, 1.0) * math.pi) * e * 0.15
                  : 0.0;
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  if (status == ChapterStatus.completed)
                    Positioned(
                      top: e * 0.62,
                      width: e * 1.3,
                      height: e * 0.45,
                      child: const CustomPaint(painter: _FlowerRingPainter()),
                    ),
                  Positioned(
                    top: -jump,
                    child: ChapterEmblem(
                      chapterId: widget.chapter.chapter.id,
                      size: e,
                      asleep: sleeping && !widget.waking,
                    ),
                  ),
                  if (showBushes)
                    Positioned(
                      top: e * 0.45,
                      width: e * 1.8,
                      height: e * 0.6,
                      child: Opacity(
                        opacity: widget.waking ? (1 - w).clamp(0, 1) : 1,
                        child: Transform.translate(
                          offset: Offset(
                            0,
                            widget.waking && !reduced ? w * 40 : 0,
                          ),
                          child: Transform.rotate(
                            angle:
                                math.sin(_rustle.value * math.pi * 3) *
                                4 *
                                math.pi /
                                180,
                            child: const CustomPaint(painter: _BushesPainter()),
                          ),
                        ),
                      ),
                    ),
                  if (title != null)
                    Positioned(
                      top: e + 4,
                      child: _Sign(
                        title: title,
                        locked: status == ChapterStatus.premium,
                      ),
                    ),
                  if (title == null && status == ChapterStatus.premium)
                    Positioned(
                      top: e * 0.7,
                      left: e * 1.15,
                      child: const _Lock(),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign({required this.title, required this.locked});

  final String title;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ConstrainedBox(
            // Two lines so long titles ("Знакомство с доской") fit whole.
            constraints: const BoxConstraints(maxWidth: 240, minHeight: 40),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ForestPalette.sign,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ForestPalette.trunk, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: Text(
                  title,
                  key: const ValueKey('glade-sign-text'),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  textScaler: scaler,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ForestPalette.ink,
                  ),
                ),
              ),
            ),
          ),
          if (locked) const Positioned(right: -14, top: -14, child: _Lock()),
        ],
      ),
    );
  }
}

/// Small premium padlock (28 pt) on a cream disc. Never pulses.
class _Lock extends StatelessWidget {
  const _Lock();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 28,
    child: CustomPaint(painter: _LockPainter()),
  );
}

class _LockPainter extends CustomPainter {
  const _LockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final outline = Paint()
      ..color = ForestPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas
      ..drawCircle(c, s / 2, Paint()..color = ForestPalette.stone)
      ..drawArc(
        Rect.fromCenter(
          center: c - Offset(0, s * 0.08),
          width: s * 0.36,
          height: s * 0.4,
        ),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = ForestPalette.stoneOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.08,
      );
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, s * 0.1),
        width: s * 0.5,
        height: s * 0.36,
      ),
      Radius.circular(s * 0.08),
    );
    canvas
      ..drawRRect(body, Paint()..color = ForestPalette.lockBody)
      ..drawRRect(body, outline);
  }

  @override
  bool shouldRepaint(_LockPainter oldDelegate) => false;
}

class _BushesPainter extends CustomPainter {
  const _BushesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = ForestPalette.ink.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final r = size.height * 0.55;
    for (final fx in const [0.22, 0.78, 0.5]) {
      final c = Offset(
        size.width * fx,
        size.height - r * (fx == 0.5 ? 0.9 : 0.7),
      );
      canvas
        ..drawCircle(c, r, Paint()..color = ForestPalette.bush)
        ..drawCircle(c, r, outline);
    }
  }

  @override
  bool shouldRepaint(_BushesPainter oldDelegate) => false;
}

class _FlowerRingPainter extends CustomPainter {
  const _FlowerRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      ForestPalette.flowerPink,
      ForestPalette.flowerYellow,
      ForestPalette.flowerLilac,
    ];
    final c = size.center(Offset.zero);
    for (var i = 0; i < 9; i++) {
      final a = math.pi * (i / 8);
      final p = Offset(
        c.dx - math.cos(a) * size.width / 2,
        c.dy + math.sin(a) * size.height / 2,
      );
      canvas
        ..drawCircle(p, 5, Paint()..color = colors[i % 3])
        ..drawCircle(p, 2.5, Paint()..color = ForestPalette.flowerCenter);
    }
  }

  @override
  bool shouldRepaint(_FlowerRingPainter oldDelegate) => false;
}
