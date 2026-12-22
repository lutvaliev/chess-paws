import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/board/widgets/turn_badge.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/playground/full`: hotseat 8×8 game with turn badges, flip and restart.
class FullGameScreen extends ConsumerWidget {
  const FullGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(fullGameProvider);
    final controller = ref.read(fullGameProvider.notifier);
    final settings = ref.watch(playgroundSettingsProvider);
    final ageMode = settings.ageFor(AgeMode.junior);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final game = state.game;
    final outcome = game.outcome;
    final bottom = state.orientation.bottomSide;
    final toMove = game.position.sideToMove;

    ref.listen(fullGameProvider.select((s) => s.game.outcome), (prev, next) {
      if (prev != null || next == null) return;
      ref
          .read(sfxServiceProvider)
          .play(next.winner == null ? Sfx.draw : Sfx.win);
      ref.read(hapticsServiceProvider).play(Haptic.medium);
    });

    void home() => context.go(AppRoutes.map);

    Widget badge(Side side) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TurnBadge(
        side: side,
        active: outcome == null && toMove == side,
        bounceToken: state.badgeBounce,
      ),
    );

    final toolSize = ageMode.minTapTarget;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: ageMode,
              onHome: home,
              // TODO(voice): replay the last Uhu line once voice exists.
              onRepeat: () => ref.read(sfxServiceProvider).play(Sfx.select),
            ),
            badge(bottom.opposite),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    // Nothing for a screen reader behind the game-end card.
                    child: ExcludeSemantics(
                      excluding: outcome != null,
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: reduce ? 0 : 300),
                        // The outgoing board keeps fading out but takes no
                        // input: a finger still on it cannot make a move.
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.center,
                          children: [
                            for (final child in previous)
                              BoardInputGate(
                                key: child.key,
                                enabled: false,
                                child: IgnorePointer(child: child),
                              ),
                            if (current != null)
                              BoardInputGate(
                                key: current.key,
                                enabled: true,
                                child: IgnorePointer(
                                  ignoring: false,
                                  child: current,
                                ),
                              ),
                          ],
                        ),
                        child: BoardThemeScope(
                          key: ValueKey(state.orientation),
                          themeId: ref.watch(boardThemeProvider),
                          child: ChessBoard(
                            position: game.position,
                            lastMove: state.lastMove,
                            orientation: state.orientation,
                            ageMode: ageMode,
                            showCoordinates: settings.showCoordinates,
                            enabled: outcome == null,
                            onMove: controller.play,
                            onNotYourTurn: (_) => controller.bounceTurnBadge(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (outcome != null)
                    Positioned.fill(
                      child: GameEndOverlay(
                        outcome: outcome,
                        ageMode: ageMode,
                        onRestart: controller.restart,
                        onHome: home,
                      ),
                    ),
                ],
              ),
            ),
            badge(bottom),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      minimumSize: Size.square(toolSize),
                      fixedSize: Size.square(toolSize),
                    ),
                    iconSize: toolSize * 0.55,
                    tooltip: l10n.playgroundFlip,
                    onPressed: controller.flip,
                    icon: const Icon(Icons.sync_rounded),
                  ),
                  RestartWithConfirm(
                    size: toolSize,
                    onRestart: controller.restart,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
