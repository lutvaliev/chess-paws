import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/playground/beaver` and `/playground/pony`: one Sun piece moving forever
/// on a small board (toddler mode by default, no kings, no goal).
class SandboxScreen extends ConsumerWidget {
  const SandboxScreen({required this.board, super.key});

  final SandboxBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(sandboxProvider(board));
    final controller = ref.read(sandboxProvider(board).notifier);
    final settings = ref.watch(playgroundSettingsProvider);
    final ageMode = settings.ageFor(AgeMode.toddler);
    final size = ageMode.minTapTarget;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: ageMode,
              onHome: () => context.go(AppRoutes.map),
              // TODO(voice): replay the last Uhu line once voice exists.
              onRepeat: () => ref.read(sfxServiceProvider).play(Sfx.select),
            ),
            Expanded(
              child: BoardThemeScope(
                themeId: ref.watch(boardThemeProvider),
                child: ChessBoard(
                  position: state.position,
                  lastMove: state.lastMove,
                  interactiveSides: InteractiveSides.sun,
                  ageMode: ageMode,
                  showCoordinates: settings.showCoordinates,
                  onMove: controller.play,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  minimumSize: Size.square(size),
                  fixedSize: Size.square(size),
                ),
                iconSize: size * 0.55,
                tooltip: l10n.playgroundRestart,
                onPressed: controller.restart,
                icon: const Icon(Icons.replay_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
