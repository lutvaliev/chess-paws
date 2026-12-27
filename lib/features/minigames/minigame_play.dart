import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/carrot_basket.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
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

  /// Builds the reward. `leave` silences Uhu and then navigates; with
  /// `homeOnly` the house is its only button, because the daily limit is
  /// reached.
  final Widget Function(
    int stars,
    void Function(VoidCallback navigate) leave,
    VoidCallback repeat, {
    required bool homeOnly,
  })
  reward;

  @override
  ConsumerState<MinigamePlay> createState() => _MinigamePlayState();
}

class _MinigamePlayState extends ConsumerState<MinigamePlay> {
  late final MinigameController _controller;
  final _events = ActivityEvents();
  var _rewardStars = 0;

  /// The limit was reached before the reward appeared; decided once, so no
  /// button disappears under a finger.
  var _homeOnly = false;
  Position? _position;

  /// The child has left; a second tap on the way out changes nothing.
  var _left = false;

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
        _homeOnly = _events.limitReached;
        _events.finished(_controller.told);
        _controller.rewardLines = widget.onWon(stars);
      },
      onNaturalPause: _events.naturalPause,
    )..addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_controller.start());
    });
  }

  void _leaveTo(void Function() navigate) {
    if (_left) return;
    _left = true;
    _controller.leave();
    if (!_events.endsInsteadOfAnotherRun()) navigate();
  }

  void _onChange() {
    if (!mounted) return;
    final position = _controller.state.position;
    if (position != _position) {
      _position = position;
      _events.moved();
    }
    setState(() {});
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
      if (!didPop) return;
      _left = true;
      _controller.leave();
    },
    child: ActivityLimit(
      events: _events,
      isQuiet: () => true,
      onStop: () {
        _left = true;
        _controller.leave();
      },
      child: _content(context),
    ),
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
          homeOnly: _homeOnly,
        ),
      );
    }

    if (widget.level is CountThreatsLevel) {
      return SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: widget.mode,
              onHome: () => _leaveTo(widget.onHome),
              onRepeat: _controller.repeat,
            ),
            Expanded(
              child: _CountLayout(
                question: spoken,
                board: _Board(controller: _controller, mode: widget.mode),
                onCount: state.countMode ? _controller.onCount : null,
              ),
            ),
          ],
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
                  child: spoken == null
                      ? const SizedBox(height: 48)
                      : Semantics(
                          liveRegion: true,
                          label: l10n.lessonUhuSays(spoken),
                          excludeSemantics: true,
                          // 3–5: only for a screen reader, no text is shown.
                          child: widget.mode == AgeMode.toddler
                              ? const SizedBox(height: 48)
                              : DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: ForestPalette.sage,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      spoken,
                                      textScaler: UhuBubble.scalerOf(context),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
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
    final l10n = AppLocalizations.of(context);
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
        showCoordinates: ref.watch(
          currentSettingsProvider.select((s) => s.coordinates),
        ),
        glowSquares: state.glowSquares,
        decorations: decorations,
        decorationLabels: {
          for (final e in state.decorations.entries)
            e.key: ?decorationLabel(l10n, e.value),
        },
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

/// The question, the board and the answers 0–8. The board comes first: the
/// question and the buttons get what it can spare. Nothing moves when the
/// buttons appear after the intro.
class _CountLayout extends StatelessWidget {
  const _CountLayout({
    required this.question,
    required this.board,
    required this.onCount,
  });

  final String? question;
  final Widget board;

  /// `null`: too early to answer, the buttons are not shown yet.
  final ValueChanged<int>? onCount;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final oneRow = c.maxWidth >= 9 * 64 + 8 * _gap + 24;
      final rows = oneRow ? 1 : 2;
      const questionHeight = 96.0;
      // What is left next to a board as wide as the screen.
      final spare =
          (c.maxHeight - questionHeight - c.maxWidth - (rows + 1) * _gap) /
          rows;
      final button = oneRow
          ? 64.0
          : math.min(spare, (c.maxWidth - 24 - 4 * _gap) / 5).clamp(48.0, 64.0);
      return Column(
        children: [
          SizedBox(
            height: questionHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const UhuView(size: 64),
                  const SizedBox(width: 8),
                  Expanded(
                    child: question == null
                        ? const SizedBox.shrink()
                        : _Question(
                            text: question!,
                            maxHeight: questionHeight,
                          ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: board,
            ),
          ),
          Visibility(
            visible: onCount != null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: Column(
                spacing: _gap,
                children: [
                  for (final numbers
                      in oneRow
                          ? const [
                              [0, 1, 2, 3, 4, 5, 6, 7, 8],
                            ]
                          : const [
                              [0, 1, 2, 3, 4],
                              [5, 6, 7, 8],
                            ])
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: _gap,
                      children: [
                        for (final n in numbers)
                          _CountButton(
                            n: n,
                            size: button,
                            onTap: () => onCount?.call(n),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The text gets smaller rather than take room from the board.
class _Question extends StatelessWidget {
  const _Question({required this.text, required this.maxHeight});

  final String text;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final style = DefaultTextStyle.of(context).style.merge(
      const TextStyle(
        height: bubbleLineHeight,
        fontWeight: FontWeight.w600,
        color: ForestPalette.ink,
      ),
    );
    return Semantics(
      liveRegion: true,
      label: AppLocalizations.of(context).lessonUhuSays(text),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ForestPalette.sage,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              child: Text(
                text,
                textScaler: scaler,
                style: style.copyWith(
                  fontSize: fitBubbleFont(
                    text,
                    scaler,
                    style: style,
                    width: c.maxWidth - 2,
                    height: maxHeight - 16,
                    largest: 17,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountButton extends StatelessWidget {
  const _CountButton({
    required this.n,
    required this.size,
    required this.onTap,
  });

  final int n;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppLocalizations.of(context).minigameCountOption(n),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: ForestPalette.sage,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          // The label already says the number.
          child: ExcludeSemantics(
            child: Text(
              '$n',
              textScaler: UhuBubble.scalerOf(context),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: ForestPalette.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
