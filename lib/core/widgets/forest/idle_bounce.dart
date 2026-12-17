import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:flutter/widgets.dart';

/// The "play me" bounce of the current map stone and the Play button
/// (map.md §5): up [amplitude] pt and down in [hop], then [rest]. Each
/// change of [kick] adds one bigger hop of [kickAmplitude].
///
/// With reduced motion nothing moves (callers show a static ring instead).
class IdleBounce extends StatefulWidget {
  const IdleBounce({
    required this.child,
    this.amplitude = 10,
    this.kickAmplitude = 16,
    this.hop = const Duration(milliseconds: 900),
    this.rest = const Duration(milliseconds: 1400),
    this.phase = 0,
    this.enabled = true,
    this.kick = 0,
    super.key,
  });

  final Widget child;
  final double amplitude;
  final double kickAmplitude;
  final Duration hop;
  final Duration rest;

  /// 0–1 offset into the cycle so neighbours do not bounce in sync.
  final double phase;
  final bool enabled;

  /// Increment to trigger one bigger hop.
  final int kick;

  @override
  State<IdleBounce> createState() => _IdleBounceState();
}

class _IdleBounceState extends State<IdleBounce> with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: widget.hop + widget.rest,
  );
  late final AnimationController _kick = AnimationController(
    vsync: this,
    duration: widget.hop,
  );
  var _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(IdleBounce old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _sync();
    if (old.kick != widget.kick && !_reduced) {
      _kick.forward(from: 0).ignore();
    }
  }

  void _sync() {
    if (widget.enabled && !_reduced && !debugDisableIdleLoops) {
      if (!_loop.isAnimating) {
        _loop.value = widget.phase.clamp(0, 1);
        _loop.repeat().ignore();
      }
    } else {
      _loop
        ..stop()
        ..value = 0;
      _kick
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _kick.dispose();
    super.dispose();
  }

  double get _hopFraction =>
      widget.hop.inMicroseconds / (widget.hop + widget.rest).inMicroseconds;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _kick]),
      builder: (context, child) {
        final t = _loop.value / _hopFraction;
        final loopY = t < 1 ? math.sin(math.pi * t) * widget.amplitude : 0.0;
        final kickY = _kick.isAnimating
            ? math.sin(math.pi * _kick.value) * widget.kickAmplitude
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -math.max(loopY, kickY)),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
