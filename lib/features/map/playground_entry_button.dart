import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Round 96×96 entry to the temporary playground (docs/ux/board.md §8):
/// a small 3×3 checker with a paw print on top.
class PlaygroundEntryButton extends ConsumerWidget {
  const PlaygroundEntryButton({super.key});

  static const double size = 96;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ChessPawsColors.of(context);
    return Semantics(
      button: true,
      label: l10n.playgroundOpen,
      excludeSemantics: true,
      child: Material(
        color: Theme.of(context).colorScheme.primaryContainer,
        shape: const CircleBorder(),
        elevation: 3,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            ref.read(sfxServiceProvider).play(Sfx.select);
            ref.read(hapticsServiceProvider).play(Haptic.selection);
            context.go(AppRoutes.playground);
          },
          child: SizedBox.square(
            dimension: size,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: CustomPaint(painter: _CheckerPawPainter(colors)),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckerPawPainter extends CustomPainter {
  const _CheckerPawPainter(this.colors);

  final ChessPawsColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 3;
    for (var r = 0; r < 3; r++) {
      for (var f = 0; f < 3; f++) {
        canvas.drawRect(
          Rect.fromLTWH(f * s, r * s, s, s),
          Paint()
            ..color = (r + f).isOdd ? colors.darkSquare : colors.lightSquare,
        );
      }
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = colors.boardFrame,
    );
    // Paw print: pad + 4 toes.
    final paw = Paint()..color = colors.pieceOutline;
    final c = size.center(Offset.zero);
    final w = size.width;
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, w * 0.1),
        width: w * 0.36,
        height: w * 0.3,
      ),
      paw,
    );
    for (final (dx, dy) in const [
      (-0.24, -0.08),
      (-0.09, -0.2),
      (0.09, -0.2),
      (0.24, -0.08),
    ]) {
      canvas.drawCircle(c + Offset(dx * w, dy * w), w * 0.075, paw);
    }
  }

  @override
  bool shouldRepaint(_CheckerPawPainter old) => old.colors != colors;
}
