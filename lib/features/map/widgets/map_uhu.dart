import 'dart:math' as math;

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:flutter/material.dart';

/// Uhu on his tree stump next to the current stone (map.md §3–§5). When
/// [hopFrom] is given he hops from there to his spot ([hops] arcs, 280 ms
/// each), calling [onHop] on every landing; with reduced motion he fades
/// in instead.
class MapUhu extends StatefulWidget {
  const MapUhu({
    required this.size,
    required this.speaking,
    required this.dozing,
    required this.onTap,
    required this.label,
    this.hopFrom,
    this.hops = 1,
    this.onHop,
    this.onArrived,
    this.fadeIn = false,
    super.key,
  });

  final double size;
  final bool speaking;
  final bool dozing;
  final VoidCallback onTap;
  final String label;

  /// Offset (relative to the final spot) Uhu starts hopping from.
  final Offset? hopFrom;
  final int hops;
  final VoidCallback? onHop;
  final VoidCallback? onArrived;

  /// Appear with a 200 ms fade (moved across glades / reduced motion).
  final bool fadeIn;

  /// Height of Uhu plus his stump.
  static double heightFor(double size) => size + size * 0.3;

  @override
  State<MapUhu> createState() => _MapUhuState();
}

class _MapUhuState extends State<MapUhu> with TickerProviderStateMixin {
  AnimationController? _hop;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: widget.fadeIn ? 0 : 1,
  );
  var _landed = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.fadeIn && _fade.value == 0) {
      _fade.forward().then((_) => widget.onArrived?.call()).ignore();
    } else if (widget.hopFrom != null && _hop == null && !reduced) {
      final hops = widget.hops.clamp(1, 3);
      final hop = _hop = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 280 * hops),
      )..addListener(_onTick);
      hop.forward().then((_) => widget.onArrived?.call()).ignore();
    } else if (widget.hopFrom != null && reduced) {
      _fade.value = 0;
      _fade.forward().then((_) => widget.onArrived?.call()).ignore();
    }
  }

  void _onTick() {
    final hop = _hop;
    if (hop == null) return;
    final hops = widget.hops.clamp(1, 3);
    final landed = (hop.value * hops).floor();
    if (landed > _landed) {
      _landed = landed;
      widget.onHop?.call();
    }
  }

  @override
  void dispose() {
    _hop?.dispose();
    _fade.dispose();
    super.dispose();
  }

  Offset _offset() {
    final hop = _hop;
    final from = widget.hopFrom;
    if (hop == null || from == null || hop.isCompleted) return Offset.zero;
    final hops = widget.hops.clamp(1, 3);
    final t = hop.value;
    final base = Offset.lerp(from, Offset.zero, t)!;
    final local = (t * hops) % 1;
    return base - Offset(0, math.sin(local * math.pi) * widget.size * 0.35);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final content = SizedBox(
      width: s * 1.2,
      height: MapUhu.heightFor(s),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: s * 0.1,
            bottom: 0,
            width: s,
            height: s * 0.42,
            child: const ExcludeSemantics(
              child: CustomPaint(painter: _StumpPainter()),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: UhuView(
              size: s,
              speaking: widget.speaking,
              dozing: widget.dozing,
              onTap: widget.onTap,
              label: widget.label,
            ),
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([_fade, if (_hop != null) _hop]),
      builder: (context, child) => Transform.translate(
        offset: _offset(),
        child: Opacity(opacity: _fade.value, child: child),
      ),
      child: content,
    );
  }
}

class _StumpPainter extends CustomPainter {
  const _StumpPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.2,
        size.height * 0.25,
        size.width * 0.6,
        size.height * 0.75,
      ),
      const Radius.circular(8),
    );
    final top = Rect.fromLTWH(
      size.width * 0.2,
      size.height * 0.1,
      size.width * 0.6,
      size.height * 0.3,
    );
    final ring = Paint()
      ..color = ForestPalette.trunk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas
      ..drawRRect(body, Paint()..color = ForestPalette.trunk)
      ..drawOval(top, Paint()..color = ForestPalette.stumpTop)
      ..drawOval(top.deflate(top.height * 0.25), ring);
  }

  @override
  bool shouldRepaint(_StumpPainter oldDelegate) => false;
}
