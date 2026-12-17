import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How a piece travels to a new square (docs/ux/board.md §6).
enum MotionKind {
  /// Appear at the target at once.
  jump,

  /// Tap-tap move: 220 ms easeInOutCubic (castling king: 260 ms).
  slide,

  /// Drop: from the finger to the square centre, 120 ms easeOut.
  snap,

  /// Return home after an illegal drop / cancel: 280 ms easeOutBack.
  spring,

  /// Castling rook: hop over in a low arc, 260 ms after 60 ms.
  arc,

  /// Reduced motion: fade out at the origin, in at the target, 150 ms.
  crossfade,
}

/// What a landing looks like once the motion completes.
enum Landing { none, squash, wobble }

/// A request to move the sprite; a new [token] restarts it.
@immutable
class PieceMotion {
  const PieceMotion({
    required this.token,
    required this.kind,
    this.from,
    this.landing = Landing.none,
    this.durationMs,
  });

  final int token;
  final MotionKind kind;

  /// Board-local top-left to start from; `null` = where it is now.
  final Offset? from;
  final Landing landing;

  /// Overrides the default duration of [kind].
  final int? durationMs;

  int get _defaultMs => switch (kind) {
    MotionKind.jump => 0,
    MotionKind.slide => 220,
    MotionKind.snap => 120,
    MotionKind.spring => 280,
    MotionKind.arc => 320,
    MotionKind.crossfade => 150,
  };

  Duration get duration => Duration(milliseconds: durationMs ?? _defaultMs);

  @override
  bool operator ==(Object other) =>
      other is PieceMotion && other.token == token && other.kind == kind;

  @override
  int get hashCode => Object.hash(token, kind);
}

/// Positions a piece on the board and animates it between squares.
///
/// Must be a direct child (through stateless/stateful widgets only) of the
/// board's [Stack]. [fastForward] completes any running motion at once
/// (§5.6: a new touch finishes the running animation).
class PieceSprite extends StatefulWidget {
  const PieceSprite({
    required this.target,
    required this.squareSize,
    required this.child,
    required this.fastForward,
    this.motion,
    this.hidden = false,
    this.onLanded,
    super.key,
  });

  /// Board-local top-left of the square the piece belongs to.
  final Offset target;
  final double squareSize;
  final PieceMotion? motion;
  final bool hidden;
  final Listenable fastForward;
  final Widget child;

  /// Called when a motion ends, with its landing.
  final void Function(Landing landing)? onLanded;

  @override
  State<PieceSprite> createState() => _PieceSpriteState();
}

class _PieceSpriteState extends State<PieceSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  )..addStatusListener(_onStatus);
  late Offset _from = widget.target;
  MotionKind _kind = MotionKind.jump;
  Landing _landing = Landing.none;

  @override
  void initState() {
    super.initState();
    widget.fastForward.addListener(_finish);
    final motion = widget.motion;
    if (motion != null && motion.from != null) _start(motion);
  }

  @override
  void didUpdateWidget(PieceSprite old) {
    super.didUpdateWidget(old);
    if (old.fastForward != widget.fastForward) {
      old.fastForward.removeListener(_finish);
      widget.fastForward.addListener(_finish);
    }
    final motion = widget.motion;
    if (motion != null && motion != old.motion) {
      _start(motion, current: _currentOffset(old.target));
    } else if (old.target != widget.target) {
      // Layout or orientation changed: no travel animation.
      _controller.value = 1;
      _kind = MotionKind.jump;
    }
  }

  void _start(PieceMotion motion, {Offset? current}) {
    _from = motion.from ?? current ?? widget.target;
    _kind = motion.kind;
    _landing = motion.landing;
    if (_kind == MotionKind.jump || _from == widget.target) {
      _controller.value = 1;
      return;
    }
    _controller.duration = motion.duration;
    unawaited(_controller.forward(from: 0));
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _landing != Landing.none) {
      final landing = _landing;
      _landing = Landing.none;
      widget.onLanded?.call(landing);
    }
  }

  void _finish() {
    if (_controller.isAnimating) _controller.value = 1;
  }

  Curve get _curve => switch (_kind) {
    MotionKind.slide => Curves.easeInOutCubic,
    MotionKind.snap => Curves.easeOut,
    MotionKind.spring => Curves.easeOutBack,
    MotionKind.arc => const Interval(60 / 320, 1, curve: Curves.easeInOutCubic),
    MotionKind.jump || MotionKind.crossfade => Curves.linear,
  };

  Offset _currentOffset(Offset target) {
    final t = _controller.value;
    if (t >= 1 || _kind == MotionKind.crossfade) return target;
    final p = _curve.transform(t);
    var o = Offset.lerp(_from, target, p)!;
    if (_kind == MotionKind.arc) {
      o -= Offset(0, 0.2 * widget.squareSize * math.sin(math.pi * p));
    }
    return o;
  }

  @override
  void dispose() {
    widget.fastForward.removeListener(_finish);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.squareSize;
    return Positioned(
      left: widget.target.dx,
      top: widget.target.dy,
      width: s,
      height: s,
      child: IgnorePointer(
        child: Visibility.maintain(
          visible: !widget.hidden,
          child: AnimatedBuilder(
            animation: _controller,
            child: widget.child,
            builder: (context, child) {
              final t = _controller.value;
              final fading = _kind == MotionKind.crossfade && t < 1;
              // Stable structure + keys: the piece's own animation state
              // survives the end of a crossfade.
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (fading)
                    Transform.translate(
                      key: const ValueKey('ghost'),
                      offset: _from - widget.target,
                      child: Opacity(opacity: 1 - t, child: child),
                    ),
                  Transform.translate(
                    key: const ValueKey('main'),
                    offset: fading
                        ? Offset.zero
                        : _currentOffset(widget.target) - widget.target,
                    child: Opacity(opacity: fading ? t : 1, child: child),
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
