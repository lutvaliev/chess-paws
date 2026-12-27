import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/team_badge_painter.dart';
import 'package:chess_paws/core/board/piece_set_scope.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Restart with a small ✓ / ✕ confirmation (no timer, no pressure).
class RestartWithConfirm extends StatefulWidget {
  const RestartWithConfirm({
    required this.size,
    required this.onRestart,
    super.key,
  });

  final double size;
  final VoidCallback onRestart;

  @override
  State<RestartWithConfirm> createState() => _RestartWithConfirmState();
}

class _RestartWithConfirmState extends State<RestartWithConfirm> {
  bool _asking = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = IconButton.styleFrom(
      minimumSize: Size.square(widget.size),
      fixedSize: Size.square(widget.size),
    );
    final iconSize = widget.size * 0.55;
    if (!_asking) {
      return IconButton.filledTonal(
        style: style,
        iconSize: iconSize,
        tooltip: l10n.playgroundRestart,
        onPressed: () => setState(() => _asking = true),
        icon: const Icon(Icons.replay_rounded),
      );
    }
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(widget.size),
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filled(
              style: style,
              iconSize: iconSize,
              tooltip: l10n.playgroundRestartConfirm,
              onPressed: () {
                setState(() => _asking = false);
                widget.onRestart();
              },
              icon: const Icon(Icons.check_rounded),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              style: style,
              iconSize: iconSize,
              tooltip: l10n.playgroundRestartCancel,
              onPressed: () => setState(() => _asking = false),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

/// Game-end card over the board (§8). Checkmate: the winner's badge large
/// with confetti, the other team's lion bows. Draw: both badges. Both teams
/// are celebrated; no "you lost".
class GameEndOverlay extends StatefulWidget {
  const GameEndOverlay({
    required this.outcome,
    required this.ageMode,
    required this.onRestart,
    required this.onHome,
    this.rewards,
    super.key,
  });

  final GameOutcome outcome;
  final AgeMode ageMode;

  /// `null`: the house is the only button.
  final VoidCallback? onRestart;
  final VoidCallback onHome;

  /// What a win has earned, shown above the buttons.
  final Widget? rewards;

  @override
  State<GameEndOverlay> createState() => _GameEndOverlayState();
}

class _GameEndOverlayState extends State<GameEndOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      unawaited(_c.forward());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final winner = widget.outcome.winner;
    final message = winner == null
        ? l10n.gameEndDraw
        : l10n.gameEndWinner(teamId(winner));
    final size = widget.ageMode.minTapTarget;
    final style = IconButton.styleFrom(
      minimumSize: Size.square(size),
      fixedSize: Size.square(size),
    );

    final Widget hero;
    if (winner != null) {
      hero = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TeamBadge(side: winner, size: 120),
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Transform.rotate(
              alignment: Alignment.bottomCenter,
              // A friendly bow: lean forward and back up.
              angle: 0.35 * math.sin(_c.value * math.pi),
              child: child,
            ),
            child: AnimalPiece(
              piece: Piece(winner.opposite, PieceType.king),
              size: 64,
              pieces: PieceSetScope.of(context),
            ),
          ),
        ],
      );
    } else {
      hero = const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamBadge(side: Side.white, size: 96),
          SizedBox(width: 16),
          TeamBadge(side: Side.black, size: 96),
        ],
      );
    }

    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0x4D000000))),
        if (!_reduce && winner != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  painter: _ConfettiPainter(_c.value),
                ),
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, c) {
            final rewards = widget.rewards;
            // Small phone with rewards: everything a bit closer together.
            final tight = rewards != null && c.maxHeight < 440;
            final gap = SizedBox(height: tight ? 8 : 16);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Semantics(
                  liveRegion: true,
                  label: message,
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(tight ? 12 : 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // At large text sizes this part scrolls (Q2); the
                          // buttons always stay in view.
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ExcludeSemantics(
                                    child: SizedBox(
                                      height: tight ? 72 : null,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: hero,
                                      ),
                                    ),
                                  ),
                                  if (widget.ageMode == AgeMode.junior) ...[
                                    SizedBox(height: tight ? 8 : 12),
                                    ExcludeSemantics(
                                      child: Text(
                                        message,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge,
                                      ),
                                    ),
                                  ],
                                  if (rewards != null) ...[gap, rewards],
                                ],
                              ),
                            ),
                          ),
                          gap,
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.onRestart == null)
                                IconButton.filled(
                                  style: IconButton.styleFrom(
                                    fixedSize: Size.square(size * 1.5),
                                  ),
                                  iconSize: size * 0.82,
                                  tooltip: l10n.homeButtonLabel,
                                  onPressed: widget.onHome,
                                  icon: const Icon(Icons.home_rounded),
                                )
                              else ...[
                                IconButton.filled(
                                  style: style,
                                  iconSize: size * 0.55,
                                  tooltip: l10n.playgroundRestart,
                                  onPressed: widget.onRestart,
                                  icon: const Icon(Icons.replay_rounded),
                                ),
                                const SizedBox(width: 16),
                                IconButton.filledTonal(
                                  style: style,
                                  iconSize: size * 0.55,
                                  tooltip: l10n.homeButtonLabel,
                                  onPressed: widget.onHome,
                                  icon: const Icon(Icons.home_rounded),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.t);

  final double t;

  static const _colors = [
    Color(0xFFFFC861),
    Color(0xFF5B4BC4),
    Color(0xFF8DB46A),
    Color(0xFFFF8A65),
    Color(0xFFFFE066),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final random = math.Random(7);
    for (var i = 0; i < 40; i++) {
      final x = random.nextDouble() * size.width;
      final speed = 0.6 + random.nextDouble() * 0.6;
      final y = -20 + (size.height + 40) * t * speed;
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: 1 - t);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(t * 6 + i)
        ..drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
