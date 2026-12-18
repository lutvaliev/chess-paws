import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/carrot_basket.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:chess_paws/features/minigames/minigame_controller.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays one mini-game level, from its intro to the reward. Where the level
/// comes from, what a win saves and how the reward looks is up to the host
/// (the mini-games and the daily quest).
class MinigamePlay extends ConsumerStatefulWidget {
  const MinigamePlay({
    required this.level,
    required this.mode,
    required this.onWon,
    required this.onHome,
    required this.reward,
    super.key,
  });

  final MinigameLevel level;
  final AgeMode mode;

  /// Saves the win; called once. Must not throw. Returns lines about new
  /// rewards, which Uhu says after the level's outro.
  final Future<List<String>> Function(int stars) onWon;

  /// The Home button during the level; Uhu is already quiet.
  final VoidCallback onHome;

  /// Builds the reward. `leave` silences Uhu and then navigates.
  final Widget Function(
    int stars,
    void Function(VoidCallback navigate) leave,
    VoidCallback repeat,
  )
  reward;

  @override
  ConsumerState<MinigamePlay> createState() => _MinigamePlayState();
}

class _MinigamePlayState extends ConsumerState<MinigamePlay> {
  late final MinigameController _controller;
  var _rewardStars = 0;

  @override
  void initState() {
    super.initState();
    _controller = MinigameController(
      level: widget.level,
      mode: widget.mode,
      voice: ref.read(voiceServiceProvider),
      sfx: ref.read(sfxServiceProvider),
      haptics: ref.read(hapticsServiceProvider),
      onWon: (stars) {
        _rewardStars = stars;
        _controller.rewardLines = widget.onWon(stars);
      },
    )..addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_controller.start());
    });
  }

  void _leaveTo(void Function() navigate) {
    _controller.leave();
    navigate();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // System back gesture: Uhu stops talking here too.
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _controller.leave();
    },
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final state = _controller.state;
    final l10n = AppLocalizations.of(context);
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    final spoken = state.spokenKey == null
        ? null
        : lines?.text(state.spokenKey!, lang);

    if (state.phase == MinigamePhase.reward) {
      return SafeArea(
        child: widget.reward(
          _rewardStars == 0 ? state.stars : _rewardStars,
          _leaveTo,
          _controller.repeat,
        ),
      );
    }

    return SafeArea(
      child: Column(
        children: [
          BoardTopBar(
            ageMode: widget.mode,
            onHome: () => _leaveTo(widget.onHome),
            onRepeat: _controller.repeat,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UhuView(size: 64),
                const SizedBox(width: 8),
                Expanded(
                  child: spoken == null || widget.mode == AgeMode.toddler
                      ? const SizedBox(height: 48)
                      : Semantics(
                          liveRegion: true,
                          label: l10n.lessonUhuSays(spoken),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: ForestPalette.sage,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                spoken,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: ForestPalette.ink),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (state.carrotsTotal > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: CarrotBasket(
                total: state.carrotsTotal,
                collected: state.carrotsTotal - state.carrotsLeft,
                height: 56,
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _Board(controller: _controller, mode: widget.mode),
            ),
          ),
          if (state.countMode) _CountPad(onCount: _controller.onCount),
        ],
      ),
    );
  }
}

class _Board extends ConsumerWidget {
  const _Board({required this.controller, required this.mode});

  final MinigameController controller;
  final AgeMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = controller.state;
    final colors = ChessPawsColors.of(context);
    final decorations = <Square, Widget>{
      for (final e in state.decorations.entries)
        e.key: BoardDecoration(kinds: e.value, pawColor: colors.sunScarf),
    };
    return BoardThemeScope(
      themeId: ref.watch(boardThemeProvider),
      child: ChessBoard(
        position: state.position,
        lastMove: state.lastMove,
        interactiveSides: state.moveMode
            ? (state.childSide == Side.white
                  ? InteractiveSides.sun
                  : InteractiveSides.moon)
            : InteractiveSides.none,
        ageMode: mode,
        showCoordinates: mode == AgeMode.junior,
        glowSquares: state.glowSquares,
        decorations: decorations,
        enabled: state.boardEnabled,
        tapMode: state.tapMode,
        onSquareTap: controller.onTap,
        onMove: controller.onMove,
        onIllegalAttempt: (_, _) => controller.onIllegal(),
        movableSquares: state.movableSquares,
      ),
    );
  }
}

class _CountPad extends StatelessWidget {
  const _CountPad({required this.onCount});

  final ValueChanged<int> onCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var n = 0; n <= 8; n++)
            Semantics(
              button: true,
              label: l10n.minigameCountOption(n),
              child: InkWell(
                onTap: () => onCount(n),
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: ForestPalette.sage,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      '$n',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: ForestPalette.ink,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
