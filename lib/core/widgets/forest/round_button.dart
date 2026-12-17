import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A round, icon-only kid button (Play, Next, Map, Retry, Replay). The
/// whole [diameter] is the tap target. Press: scale 0.92 (none with
/// reduced motion), `sfx.ui.tap` and a light haptic unless [sound] is
/// given (`null` sound = silent).
class RoundButton extends ConsumerStatefulWidget {
  const RoundButton({
    required this.diameter,
    required this.label,
    required this.onPressed,
    required this.child,
    this.fill = ForestPalette.stone,
    this.outline = ForestPalette.ink,
    this.sound = Sfx.uiTap,
    super.key,
  });

  final double diameter;

  /// Screen-reader label (the button shows no text).
  final String label;
  final VoidCallback onPressed;
  final Widget child;
  final Color fill;
  final Color outline;
  final Sfx? sound;

  @override
  ConsumerState<RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends ConsumerState<RoundButton> {
  var _pressed = false;

  void _tap() {
    final sound = widget.sound;
    if (sound != null) ref.read(sfxServiceProvider).play(sound);
    ref.read(hapticsServiceProvider).play(Haptic.light);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final d = widget.diameter;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: _tap,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.92 : 1,
          duration: const Duration(milliseconds: 100),
          child: SizedBox.square(
            dimension: d,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pressed && reduced
                    ? Color.lerp(widget.fill, Colors.white, 0.3)
                    : widget.fill,
                border: Border.all(
                  color: widget.outline,
                  width: d >= 80 ? 3 : 2,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x26000000), offset: Offset(0, 3)),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(d * 0.2),
                child: Center(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white rounded play triangle (lesson.md §4).
class PlayTriangle extends StatelessWidget {
  const PlayTriangle({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _PlayPainter(), size: Size.infinite);
}

class _PlayPainter extends CustomPainter {
  const _PlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final path = Path()
      ..moveTo(c.dx - s * 0.28, c.dy - s * 0.38)
      ..lineTo(c.dx + s * 0.42, c.dy)
      ..lineTo(c.dx - s * 0.28, c.dy + s * 0.38)
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.12
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PlayPainter oldDelegate) => false;
}
