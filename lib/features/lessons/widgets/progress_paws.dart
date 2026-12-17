import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Row of paw prints, one per task (lesson.md §3.1). Not interactive.
class ProgressPaws extends StatelessWidget {
  const ProgressPaws({
    required this.total,
    required this.done,
    required this.current,
    required this.mode,
    super.key,
  });

  final int total;
  final int done;

  /// Index of the task in progress (`total` on the reward).
  final int current;
  final AgeMode mode;

  @override
  Widget build(BuildContext context) {
    final toddler = mode == AgeMode.toddler;
    final size = toddler ? 28.0 : 20.0;
    final gap = toddler ? 12.0 : 8.0;
    final label = AppLocalizations.of(
      context,
    ).lessonProgress((current + 1).clamp(1, total < 1 ? 1 : total), total);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: gap / 2),
                child: _Paw(
                  key: ValueKey('paw-$i'),
                  size: size,
                  state: i < done
                      ? _PawState.done
                      : (i == current ? _PawState.current : _PawState.upcoming),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _PawState { done, current, upcoming }

class _Paw extends StatefulWidget {
  const _Paw({required this.size, required this.state, super.key});

  final double size;
  final _PawState state;

  @override
  State<_Paw> createState() => _PawWidgetState();
}

class _PawWidgetState extends State<_Paw> with TickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _stamp = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Paw old) {
    super.didUpdateWidget(old);
    if (old.state != _PawState.done && widget.state == _PawState.done) {
      _stamp.forward(from: 0).ignore();
    }
    _sync();
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.state == _PawState.current &&
        !reduced &&
        !debugDisableIdleLoops) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true).ignore();
    } else {
      _breath
        ..stop()
        ..value = 0;
    }
    if (reduced) _stamp.duration = const Duration(milliseconds: 150);
  }

  @override
  void dispose() {
    _breath.dispose();
    _stamp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: Listenable.merge([_breath, _stamp]),
      builder: (context, _) {
        final stampT = Curves.easeOutBack.transform(_stamp.value);
        final scale = widget.state == _PawState.done && !reduced
            ? 1.4 - 0.4 * stampT
            : 1 + 0.1 * _breath.value;
        return Transform.scale(
          scale: scale,
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _PawPainter(
              state: widget.state,
              fill: widget.state == _PawState.done ? _stamp.value : 0,
              thick: reduced,
            ),
          ),
        );
      },
    );
  }
}

class _PawPainter extends CustomPainter {
  const _PawPainter({
    required this.state,
    required this.fill,
    required this.thick,
  });

  final _PawState state;
  final double fill;
  final bool thick;

  @override
  void paint(Canvas canvas, Size size) {
    if (state == _PawState.done) {
      // Painted at full scale (paintPawprint uses 60 % of the box).
      canvas
        ..save()
        ..translate(-size.width / 3, -size.height / 3)
        ..scale(5 / 3);
      paintPawprint(
        canvas,
        size,
        Color.lerp(
          Colors.transparent,
          ForestPalette.starFill,
          fill.clamp(0, 1),
        )!,
      );
      canvas.restore();
      return;
    }
    final color = state == _PawState.current
        ? ForestPalette.ink
        : ForestPalette.ink.withValues(alpha: 0.35);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = state == _PawState.current ? (thick ? 3.5 : 2.5) : 2;
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, s * 0.16),
        width: s * 0.5,
        height: s * 0.4,
      ),
      stroke,
    );
    const toes = [(-0.33, -0.08), (-0.12, -0.3), (0.12, -0.3), (0.33, -0.08)];
    for (final (dx, dy) in toes) {
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(s * dx, s * dy),
          width: s * 0.18,
          height: s * 0.24,
        ),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_PawPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.fill != fill ||
      oldDelegate.thick != thick;
}
