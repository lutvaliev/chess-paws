import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_geometry.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/board_squares_painter.dart';
import 'package:chess_paws/core/board/piece_set_scope.dart';
import 'package:chess_paws/core/board/widgets/piece_visual.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/widgets.dart';

/// A captured piece hopping off to rest: pop 1→1.15→0 with fade (220 ms)
/// and 6 cloud puffs (300 ms). Reduced motion: fade out 150 ms. Never
/// "dies".
class CaptureGhost extends StatefulWidget {
  const CaptureGhost({
    required this.piece,
    required this.topLeft,
    required this.squareSize,
    required this.reduceMotion,
    required this.onDone,
    super.key,
  });

  final Piece piece;
  final Offset topLeft;
  final double squareSize;
  final bool reduceMotion;
  final VoidCallback onDone;

  @override
  State<CaptureGhost> createState() => _CaptureGhostState();
}

class _CaptureGhostState extends State<CaptureGhost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.reduceMotion ? 150 : 300),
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
    final s = widget.squareSize;
    final colors = ChessPawsColors.of(context);
    final costume = CostumeScope.of(context);
    final pieces = PieceSetScope.of(context);
    return Positioned(
      left: widget.topLeft.dx,
      top: widget.topLeft.dy,
      width: s,
      height: s,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final piece = CustomPaint(
              size: Size.square(s),
              painter: AnimalPiecePainter(
                piece: widget.piece,
                colors: colors,
                costume: costume,
                pieces: pieces,
              ),
            );
            if (widget.reduceMotion) {
              return Opacity(opacity: 1 - t, child: piece);
            }
            // Pop takes the first 220 of 300 ms.
            final pop = (t * 300 / 220).clamp(0.0, 1.0);
            final eased = Curves.easeIn.transform(pop);
            final scale = pop < 0.3
                ? 1 + 0.15 * (pop / 0.3)
                : 1.15 * (1 - (eased - 0.3) / 0.7).clamp(0.0, 1.0);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: (1 - eased).clamp(0.0, 1.0),
                  child: Transform.scale(scale: scale, child: piece),
                ),
                Positioned.fill(
                  child: CustomPaint(painter: _PuffsPainter(t)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PuffsPainter extends CustomPainter {
  const _PuffsPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    final paint = Paint()
      ..color = Color.fromRGBO(255, 255, 255, 0.85 * (1 - t));
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + math.pi / 6;
      final d = s * (0.15 + 0.35 * Curves.easeOut.transform(t));
      canvas.drawCircle(
        c + Offset(math.cos(a) * d, math.sin(a) * d),
        s * (0.06 + 0.04 * t),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PuffsPainter old) => old.t != t;
}

/// Halo + double ring under a king in check (never red, no siren). Fades in
/// 200 ms; the ring pulses twice (1.0→1.15, 600 ms each), then stays.
class CheckHalo extends StatefulWidget {
  const CheckHalo({
    required this.squareSize,
    required this.reduceMotion,
    super.key,
  });

  final double squareSize;
  final bool reduceMotion;

  @override
  State<CheckHalo> createState() => _CheckHaloState();
}

class _CheckHaloState extends State<CheckHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.reduceMotion) {
      _c.value = 1;
    } else {
      unawaited(_c.forward());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final ms = _c.value * 1400;
          final fade = (ms / 200).clamp(0.0, 1.0);
          final pulseT = ms <= 200 ? 0.0 : ((ms - 200) % 600) / 600;
          final pulse = ms >= 1400
              ? 1.0
              : 1 + 0.15 * math.sin(pulseT * math.pi);
          return CustomPaint(
            size: Size.square(widget.squareSize),
            painter: _HaloPainter(colors, fade, pulse),
          );
        },
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  const _HaloPainter(this.colors, this.opacity, this.ringScale);

  final ChessPawsColors colors;
  final double opacity;
  final double ringScale;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final halo = colors.checkHalo;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            halo.withValues(alpha: 0.85 * opacity),
            halo.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, r * 0.06)
      ..color = halo.withValues(alpha: opacity);
    canvas
      ..drawCircle(c, r * 0.86 * ringScale, ring)
      ..drawCircle(c, r * 0.72 * ringScale, ring);
  }

  @override
  bool shouldRepaint(_HaloPainter old) =>
      old.colors != colors ||
      old.opacity != opacity ||
      old.ringScale != ringScale;
}

/// "Try here" glow: `hint` fill pulsing 45 %↔90 % (1000 ms loop), white
/// 3 pt inner border and 4 twinkling corner sparkles. Reduced motion:
/// static 70 % fill and static sparkles.
class GlowSquare extends StatefulWidget {
  const GlowSquare({
    required this.squareSize,
    required this.reduceMotion,
    super.key,
  });

  final double squareSize;
  final bool reduceMotion;

  @override
  State<GlowSquare> createState() => _GlowSquareState();
}

class _GlowSquareState extends State<GlowSquare>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(GlowSquare old) {
    super.didUpdateWidget(old);
    if (old.reduceMotion != widget.reduceMotion) _sync();
  }

  void _sync() {
    if (widget.reduceMotion) {
      _c.stop();
    } else {
      unawaited(_c.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    // The pulse repaints every frame: keep it off the board's layer (R3).
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOutSine.transform(_c.value);
            final alpha = widget.reduceMotion ? 0.7 : 0.45 + 0.45 * t;
            return CustomPaint(
              size: Size.square(widget.squareSize),
              painter: _GlowPainter(
                colors.hint,
                alpha,
                t,
                static: widget.reduceMotion,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter(
    this.hint,
    this.alpha,
    this.t, {
    required this.static,
  });

  final Color hint;
  final double alpha;
  final double t;
  final bool static;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(rect, Paint()..color = hint.withValues(alpha: alpha))
      ..drawRect(
        rect.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFFFFFFF),
      );
    final s = size.shortestSide;
    final inset = s * 0.16;
    final corners = [
      rect.topLeft + Offset(inset, inset),
      rect.topRight + Offset(-inset, inset),
      rect.bottomRight + Offset(-inset, -inset),
      rect.bottomLeft + Offset(inset, -inset),
    ];
    for (var i = 0; i < corners.length; i++) {
      final twinkle = static
          ? 1.0
          : 0.6 + 0.4 * math.sin((t + i / 4) * 2 * math.pi).abs();
      canvas.drawPath(
        fourPointStar(corners[i], s * 0.08 * twinkle),
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.alpha != alpha || old.t != t || old.static != static;
}

/// Legal-move dots / capture rings. Fade in 120 ms; a new [pulseToken]
/// pulses them 1.0→1.25→1.0 (300 ms), or flashes once (200 ms) with
/// reduced motion.
class MoveMarkers extends StatefulWidget {
  const MoveMarkers({
    required this.geometry,
    required this.targets,
    required this.captures,
    required this.reduceMotion,
    this.pulseToken = 0,
    super.key,
  });

  final BoardGeometry geometry;
  final Set<Square> targets;
  final Set<Square> captures;
  final bool reduceMotion;
  final int pulseToken;

  @override
  State<MoveMarkers> createState() => _MoveMarkersState();
}

class _MoveMarkersState extends State<MoveMarkers>
    with TickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  late final AnimationController _pulse = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _showIfNeeded(const {});
  }

  @override
  void didUpdateWidget(MoveMarkers old) {
    super.didUpdateWidget(old);
    _showIfNeeded(old.targets);
    if (old.pulseToken != widget.pulseToken) {
      _pulse.duration = Duration(
        milliseconds: widget.reduceMotion ? 200 : 300,
      );
      unawaited(_pulse.forward(from: 0));
    }
  }

  void _showIfNeeded(Set<Square> before) {
    if (widget.targets.isEmpty) {
      _fade.value = 0;
    } else if (before.isEmpty ||
        before.length != widget.targets.length ||
        !before.containsAll(widget.targets)) {
      if (widget.reduceMotion) {
        _fade.value = 1;
      } else {
        unawaited(_fade.forward(from: 0));
      }
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_fade, _pulse]),
        builder: (context, _) {
          final p = _pulse.isAnimating ? _pulse.value : 0.0;
          final wave = math.sin(p * math.pi);
          return CustomPaint(
            size: widget.geometry.boardSize,
            painter: MoveMarkersPainter(
              geometry: widget.geometry,
              colors: colors,
              targets: widget.targets,
              captures: widget.captures,
              scale: widget.reduceMotion ? 1 : 1 + 0.25 * wave,
              opacity: widget.reduceMotion && _pulse.isAnimating
                  ? 1 - 0.7 * wave
                  : _fade.value,
            ),
          );
        },
      ),
    );
  }
}

/// Selected-square fill with an inner border; fades in 120 ms. Reduced
/// motion: the border thickens to 6 % of the square instead of the lift.
class SelectionSquare extends StatelessWidget {
  const SelectionSquare({
    required this.squareSize,
    required this.reduceMotion,
    super.key,
  });

  final double squareSize;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
        duration: Duration(milliseconds: reduceMotion ? 0 : 120),
        builder: (context, t, _) => Opacity(
          opacity: t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.selection,
              border: Border.all(
                color: colors.selectionBorder,
                width: reduceMotion ? squareSize * 0.06 : 3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 3 pt outline of the square under the finger while dragging (80 ms).
class HoverOutline extends StatelessWidget {
  const HoverOutline({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 80),
        builder: (context, t, _) => Opacity(
          opacity: t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: colors.selectionBorder, width: 3),
            ),
          ),
        ),
      ),
    );
  }
}
