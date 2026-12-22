import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/team_badge_painter.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Temporary playground menu (docs/ux/board.md §8): three icon-only cards.
class PlaygroundMenuScreen extends ConsumerWidget {
  const PlaygroundMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(playgroundSettingsProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: settings.ageFor(AgeMode.junior),
              onHome: () => context.go(AppRoutes.map),
              // TODO(voice): play `uhu.playground.intro` once voice exists.
              onRepeat: () => ref.read(sfxServiceProvider).play(Sfx.select),
            ),
            const _OwnerSwitches(),
            Expanded(
              // Cards shrink on short screens so all three stay visible
              // (Q3); they never go below a comfortable tap size.
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cardHeight = ((constraints.maxHeight - 64) / 3).clamp(
                    88.0,
                    140.0,
                  );
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _PlaygroundCard(
                        height: cardHeight,
                        label: l10n.playgroundFullGame,
                        route: AppRoutes.playgroundFull,
                        child: const _MiniBoard(
                          files: 8,
                          sunBadgeBottom: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PlaygroundCard(
                        height: cardHeight,
                        label: l10n.playgroundBeaver,
                        route: AppRoutes.playgroundBeaver,
                        child: const _MiniBoard(
                          files: 5,
                          piece: Piece.whiteRook,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PlaygroundCard(
                        height: cardHeight,
                        label: l10n.playgroundPony,
                        route: AppRoutes.playgroundPony,
                        child: const _MiniBoard(
                          files: 4,
                          piece: Piece.whiteKnight,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grown-up switches: age mode (none selected = spec default per board) and
/// coordinates.
class _OwnerSwitches extends ConsumerWidget {
  const _OwnerSwitches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(playgroundSettingsProvider);
    final controller = ref.read(playgroundSettingsProvider.notifier);
    final age = settings.ageOverride;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SegmentedButton<AgeMode>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: AgeMode.toddler,
                icon: const Icon(Icons.child_care_rounded),
                tooltip: l10n.playgroundAgeToddler,
              ),
              ButtonSegment(
                value: AgeMode.junior,
                icon: const Icon(Icons.school_rounded),
                tooltip: l10n.playgroundAgeJunior,
              ),
            ],
            selected: {?age},
            onSelectionChanged: (selection) => controller.setAgeOverride(
              selection.isEmpty ? null : selection.first,
            ),
          ),
          IconButton.outlined(
            isSelected: settings.showCoordinates,
            tooltip: l10n.playgroundCoordinates,
            onPressed: controller.toggleCoordinates,
            icon: const Icon(Icons.grid_off_rounded),
            selectedIcon: const Icon(Icons.grid_on_rounded),
          ),
        ],
      ),
    );
  }
}

class _PlaygroundCard extends ConsumerStatefulWidget {
  const _PlaygroundCard({
    required this.height,
    required this.label,
    required this.route,
    required this.child,
  });

  final double height;
  final String label;
  final String route;
  final Widget child;

  @override
  ConsumerState<_PlaygroundCard> createState() => _PlaygroundCardState();
}

class _PlaygroundCardState extends ConsumerState<_PlaygroundCard> {
  bool _pressed = false;

  Future<void> _open() async {
    ref.read(sfxServiceProvider).play(Sfx.select);
    ref.read(hapticsServiceProvider).play(Haptic.light);
    setState(() => _pressed = true);
    final reduce = MediaQuery.disableAnimationsOf(context);
    await Future<void>.delayed(Duration(milliseconds: reduce ? 0 : 100));
    if (!mounted) return;
    setState(() => _pressed = false);
    context.go(widget.route);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _open,
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.96 : 1,
        duration: const Duration(milliseconds: 100),
        child: Material(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _open,
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FittedBox(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drawn mini-illustration: a small checker, optionally with team badges or
/// one piece.
class _MiniBoard extends StatelessWidget {
  const _MiniBoard({
    required this.files,
    this.piece,
    this.sunBadgeBottom = false,
  });

  final int files;
  final Piece? piece;
  final bool sunBadgeBottom;

  static const double side = 100;

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    final piece = this.piece;
    final board = SizedBox.square(
      dimension: side,
      child: CustomPaint(painter: _CheckerPainter(files, colors)),
    );
    if (sunBadgeBottom) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          board,
          const SizedBox(width: 16),
          const Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TeamBadge(side: Side.black, size: 40),
              SizedBox(height: 40),
              TeamBadge(side: Side.white, size: 40),
            ],
          ),
        ],
      );
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        board,
        if (piece != null) AnimalPiece(piece: piece, size: side / files * 2),
      ],
    );
  }
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter(this.files, this.colors);

  final int files;
  final ChessPawsColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / files;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    canvas
      ..save()
      ..clipRRect(rrect);
    for (var r = 0; r < files; r++) {
      for (var f = 0; f < files; f++) {
        canvas.drawRect(
          Rect.fromLTWH(f * s, r * s, s, s),
          Paint()
            ..color = (r + f).isOdd ? colors.darkSquare : colors.lightSquare,
        );
      }
    }
    canvas
      ..restore()
      ..drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = colors.boardFrame,
      );
  }

  @override
  bool shouldRepaint(_CheckerPainter old) =>
      old.files != files || old.colors != colors;
}
