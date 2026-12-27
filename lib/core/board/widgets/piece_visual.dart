import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/piece_set_scope.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/widgets.dart';

/// One-shot effects a piece can play, triggered by changing their token.
enum PieceEffect {
  /// "Not my turn yet": rotate 0→+6→−6→+4→0°, 300 ms.
  wiggle,

  /// Gentle miss on a tap: hop 8 % of the square, 180 ms.
  hop,

  /// Surprised lion in check: hop 10 % of the square, 200 ms.
  checkHop,

  /// Landing squash after a move (x 1.06 / y 0.92 → 1), 120 ms.
  squash,

  /// Landing wobble after a spring back (±4°), 160 ms.
  wobble,
}

/// A request to play [effect]; a new [token] replays it.
@immutable
class EffectRequest {
  const EffectRequest(this.effect, this.token);
  final PieceEffect effect;
  final int token;

  @override
  bool operator ==(Object other) =>
      other is EffectRequest && other.effect == effect && other.token == token;

  @override
  int get hashCode => Object.hash(effect, token);
}

/// Draws one piece with lift, effects, outline flash and the promotion
/// transformation, and fades from one [PieceSet] to the other when the scope
/// changes. Reduced motion replaces movement with outline flashes
/// and crossfades (docs/ux/board.md §6).
class PieceVisual extends StatefulWidget {
  const PieceVisual({
    required this.piece,
    required this.squareSize,
    required this.reduceMotion,
    this.lifted = false,
    this.effect,
    this.morphFrom,
    this.morphToken = 0,
    super.key,
  });

  final Piece piece;
  final double squareSize;
  final bool reduceMotion;
  final bool lifted;
  final EffectRequest? effect;

  /// Piece shown before a promotion; with a new [morphToken] the visual
  /// transforms from it into [piece].
  final Piece? morphFrom;
  final int morphToken;

  @override
  State<PieceVisual> createState() => _PieceVisualState();
}

class _PieceVisualState extends State<PieceVisual>
    with TickerProviderStateMixin {
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    reverseDuration: const Duration(milliseconds: 120),
    value: widget.lifted && !widget.reduceMotion ? 1 : 0,
  );
  late final AnimationController _fx = AnimationController(vsync: this);
  late final AnimationController _flash = AnimationController(vsync: this);
  late final AnimationController _morph = AnimationController(
    vsync: this,
    value: 1,
  );
  late final AnimationController _setFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
    value: 1,
  );

  /// The set in the scope; `null` before the first build.
  PieceSet? _pieces;
  PieceEffect? _runningEffect;
  int _flashCount = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pieces = PieceSetScope.of(context);
    if (_pieces != null && _pieces != pieces) {
      unawaited(_setFade.forward(from: 0));
    }
    _pieces = pieces;
  }

  @override
  void didUpdateWidget(PieceVisual old) {
    super.didUpdateWidget(old);
    if (old.lifted != widget.lifted) {
      if (widget.reduceMotion) {
        _lift.value = 0;
      } else if (widget.lifted) {
        unawaited(_lift.forward());
      } else {
        unawaited(_lift.reverse());
      }
    }
    final effect = widget.effect;
    if (effect != null && effect != old.effect) _play(effect.effect);
    if (widget.morphToken != old.morphToken && widget.morphFrom != null) {
      _morph.duration = Duration(
        milliseconds: widget.reduceMotion ? 250 : 550,
      );
      unawaited(_morph.forward(from: 0));
    }
  }

  void _play(PieceEffect effect) {
    if (widget.reduceMotion) {
      switch (effect) {
        case PieceEffect.wiggle:
          _flashCount = 2;
          _flash.duration = const Duration(milliseconds: 300);
          unawaited(_flash.forward(from: 0));
        case PieceEffect.wobble:
          _flashCount = 1;
          _flash.duration = const Duration(milliseconds: 200);
          unawaited(_flash.forward(from: 0));
        case PieceEffect.hop || PieceEffect.checkHop || PieceEffect.squash:
          break;
      }
      return;
    }
    _runningEffect = effect;
    _fx.duration = Duration(
      milliseconds: switch (effect) {
        PieceEffect.wiggle => 300,
        PieceEffect.hop => 180,
        PieceEffect.checkHop => 200,
        PieceEffect.squash => 120,
        PieceEffect.wobble => 160,
      },
    );
    unawaited(_fx.forward(from: 0));
  }

  @override
  void dispose() {
    _lift.dispose();
    _fx.dispose();
    _flash.dispose();
    _morph.dispose();
    _setFade.dispose();
    super.dispose();
  }

  static final _wiggle = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 6), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 6, end: -6), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -6, end: 4), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 4, end: 0), weight: 1),
  ]);

  static final _wobble = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 4), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 4, end: -4), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -4, end: 0), weight: 1),
  ]);

  /// Up and back down; `t` 0..1 → 0..1..0 with an ease-out rise.
  static double _hopCurve(double t) {
    final half = t < 0.5 ? t * 2 : (1 - t) * 2;
    return Curves.easeOutQuad.transform(half);
  }

  Matrix4 _effectTransform(double s) {
    final effect = _runningEffect;
    final t = _fx.value;
    if (effect == null || !_fx.isAnimating && t >= 1) return Matrix4.identity();
    final m = Matrix4.identity();
    switch (effect) {
      case PieceEffect.wiggle:
        final deg = _wiggle.transform(Curves.easeInOut.transform(t));
        m.rotateZ(deg * math.pi / 180);
      case PieceEffect.wobble:
        m.rotateZ(_wobble.transform(t) * math.pi / 180);
      case PieceEffect.hop:
        m.translateByDouble(0, -0.08 * s * _hopCurve(t), 0, 1);
      case PieceEffect.checkHop:
        m.translateByDouble(0, -0.10 * s * _hopCurve(t), 0, 1);
      case PieceEffect.squash:
        final k = 1 - Curves.easeOut.transform(t);
        m.scaleByDouble(1 + 0.06 * k, 1 - 0.08 * k, 1, 1);
    }
    return m;
  }

  double get _flashValue {
    if (!_flash.isAnimating) return 0;
    final cycle = (_flash.value * _flashCount) % 1;
    return math.sin(cycle * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    final costume = CostumeScope.of(context);
    final pieces = PieceSetScope.of(context);
    final s = widget.squareSize;
    return AnimatedBuilder(
      animation: Listenable.merge([_lift, _fx, _flash, _morph, _setFade]),
      builder: (context, _) {
        final lift = widget.reduceMotion
            ? 0.0
            : Curves.easeOutBack.transform(_lift.value);
        Widget paintAs(Piece piece, PieceSet pieces) => CustomPaint(
          size: Size.square(s),
          painter: AnimalPiecePainter(
            piece: piece,
            colors: colors,
            lift: lift.clamp(0, 1),
            outlineFlash: _flashValue,
            costume: costume,
            pieces: pieces,
          ),
        );
        // The old look fades only near the end, so the square never shows
        // through both.
        final fade = _setFade.value;
        Widget paint(Piece piece) => fade >= 1
            ? paintAs(piece, pieces)
            : Stack(
                children: [
                  Opacity(
                    opacity: (2 - 2 * fade).clamp(0, 1),
                    child: paintAs(piece, pieces.other),
                  ),
                  Opacity(
                    opacity: (2 * fade).clamp(0, 1),
                    child: paintAs(piece, pieces),
                  ),
                ],
              );

        var body = paint(widget.piece);
        final morphFrom = widget.morphFrom;
        if (morphFrom != null && _morph.isAnimating) {
          body = _morphed(morphFrom, paint);
        }

        final scale = 1 + 0.12 * lift;
        final transform = Matrix4.identity()
          ..translateByDouble(0, -0.06 * s * lift, 0, 1)
          ..multiply(_effectTransform(s));
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: transform,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.bottomCenter,
            child: body,
          ),
        );
      },
    );
  }

  Widget _morphed(Piece from, Widget Function(Piece) paint) {
    final t = _morph.value;
    if (widget.reduceMotion) {
      return Stack(
        children: [
          Opacity(opacity: 1 - t, child: paint(from)),
          Opacity(opacity: t, child: paint(widget.piece)),
          const Positioned.fill(child: _Sparkles(progress: 0.5)),
        ],
      );
    }
    // 0..300 of 550 ms: shrink to 0.6 with a 180° spin; then grow.
    const split = 300 / 550;
    if (t < split) {
      final p = Curves.easeIn.transform(t / split);
      return Stack(
        children: [
          Transform.rotate(
            angle: math.pi * p,
            child: Transform.scale(scale: 1 - 0.4 * p, child: paint(from)),
          ),
          Positioned.fill(child: _Sparkles(progress: p)),
        ],
      );
    }
    final p = (t - split) / (1 - split);
    final grow = 0.6 + 0.4 * Curves.easeOutBack.transform(p);
    return Transform.scale(
      scale: grow,
      child: Stack(
        children: [
          Opacity(opacity: (1 - p * 3).clamp(0, 1), child: paint(from)),
          Opacity(opacity: (p * 3).clamp(0, 1), child: paint(widget.piece)),
        ],
      ),
    );
  }
}

/// A swirl of small 4-point sparkles (promotion, glow corners).
class _Sparkles extends StatelessWidget {
  const _Sparkles({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: SparklePainter(progress: progress, count: 6));
}

/// Small 4-point stars on a circle; [progress] rotates them.
class SparklePainter extends CustomPainter {
  const SparklePainter({
    required this.progress,
    this.count = 4,
    this.color = const Color(0xFFFFF6B0),
    this.radiusFactor = 0.42,
  });

  final double progress;
  final int count;
  final Color color;
  final double radiusFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * radiusFactor;
    final star = size.shortestSide * 0.07;
    final fill = Paint()..color = color;
    final edge = Paint()
      ..color = const Color(0xFFE0A800)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < count; i++) {
      final a = progress * math.pi + i * 2 * math.pi / count;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      final path = fourPointStar(p, star);
      canvas
        ..drawPath(path, fill)
        ..drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(SparklePainter old) =>
      old.progress != progress || old.count != count;
}

/// A 4-point sparkle centred at [c].
Path fourPointStar(Offset c, double r) {
  final k = r * 0.3;
  return Path()
    ..moveTo(c.dx, c.dy - r)
    ..lineTo(c.dx + k, c.dy - k)
    ..lineTo(c.dx + r, c.dy)
    ..lineTo(c.dx + k, c.dy + k)
    ..lineTo(c.dx, c.dy + r)
    ..lineTo(c.dx - k, c.dy + k)
    ..lineTo(c.dx - r, c.dy)
    ..lineTo(c.dx - k, c.dy - k)
    ..close();
}
