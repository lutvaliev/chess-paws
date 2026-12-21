import 'dart:async';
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
  }) : assert(hop > Duration.zero, 'A hop needs a duration.');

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
  // Only the hop ticks; the rest between hops is a timer, so a still child
  // is not rebuilt every frame.
  late final AnimationController _hop =
      AnimationController(vsync: this, duration: widget.hop)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && _looping) {
            _restFor(widget.rest);
          }
        });
  late final AnimationController _kick = AnimationController(
    vsync: this,
    duration: widget.hop,
  );
  Timer? _rest;
  var _looping = false;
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
    // A zero hop (asserted against) would divide by zero: stay still.
    if (widget.enabled &&
        widget.hop > Duration.zero &&
        !_reduced &&
        !debugDisableIdleLoops) {
      if (!_looping) {
        _looping = true;
        // Starts [phase] into the cycle of hop + rest.
        final cycle = widget.hop + widget.rest;
        final at = cycle * widget.phase.clamp(0, 1).toDouble();
        if (at < widget.hop) {
          _hop
              .forward(from: at.inMicroseconds / widget.hop.inMicroseconds)
              .ignore();
        } else {
          _restFor(cycle - at);
        }
      }
    } else {
      _looping = false;
      _rest?.cancel();
      _hop
        ..stop()
        ..value = 0;
      _kick
        ..stop()
        ..value = 0;
    }
  }

  void _restFor(Duration rest) {
    _rest?.cancel();
    _rest = Timer(rest, () {
      if (mounted && _looping) _hop.forward(from: 0).ignore();
    });
  }

  @override
  void dispose() {
    _looping = false;
    _rest?.cancel();
    _hop.dispose();
    _kick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_hop, _kick]),
      builder: (context, child) {
        final loopY = _hop.isAnimating
            ? math.sin(math.pi * _hop.value) * widget.amplitude
            : 0.0;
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
