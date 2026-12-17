import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/board/painters/team_badge_painter.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Team pill shown above/below the board in two-sided games (§4).
///
/// Active: full color, scale 1.1 and a slow breathing (1.0↔1.05, 1600 ms,
/// easeInOutSine). Inactive: 45 % opacity. A new [bounceToken] bounces the
/// badge 1.0→1.15→1.0 in 240 ms (when someone touched a piece out of turn);
/// with reduced motion it flashes instead and breathing is static.
class TurnBadge extends StatefulWidget {
  const TurnBadge({
    required this.side,
    required this.active,
    this.bounceToken = 0,
    super.key,
  });

  final Side side;
  final bool active;
  final int bounceToken;

  /// Pill height.
  static const double height = 48;

  @override
  State<TurnBadge> createState() => _TurnBadgeState();
}

class _TurnBadgeState extends State<TurnBadge> with TickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncBreathing();
  }

  @override
  void didUpdateWidget(TurnBadge old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _syncBreathing();
    if (old.bounceToken != widget.bounceToken && widget.active) {
      unawaited(_bounce.forward(from: 0));
    }
  }

  void _syncBreathing() {
    if (widget.active && !_reduceMotion) {
      if (!_breath.isAnimating) unawaited(_breath.repeat(reverse: true));
    } else {
      _breath
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ChessPawsColors.of(context);
    final teamColor = widget.side == Side.white
        ? colors.sunTeam
        : colors.moonTeam;
    final label = widget.active
        ? l10n.boardAnnounceTurn(teamId(widget.side))
        : teamName(l10n, widget.side);
    // Breathing repaints every frame: isolate it from the screen (R3).
    return RepaintBoundary(
      child: Semantics(
        container: true,
        liveRegion: widget.active,
        label: label,
        excludeSemantics: true,
        child: AnimatedOpacity(
          opacity: widget.active ? 1 : 0.45,
          duration: Duration(milliseconds: _reduceMotion ? 0 : 200),
          child: AnimatedBuilder(
            animation: Listenable.merge([_breath, _bounce]),
            builder: (context, child) {
              final breath = widget.active && !_reduceMotion
                  ? 0.05 * Curves.easeInOutSine.transform(_breath.value)
                  : 0.0;
              final b = _bounce.isAnimating
                  ? math.sin(_bounce.value * math.pi)
                  : 0.0;
              final scale = (widget.active ? 1.1 : 1.0) + breath;
              return Transform.scale(
                scale: _reduceMotion ? scale : scale + 0.15 * b,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _reduceMotion && b > 0.5
                        ? colors.hint
                        : teamColor.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(TurnBadge.height / 2),
                    border: Border.all(
                      color: widget.active ? teamColor : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: child,
                ),
              );
            },
            child: SizedBox(
              height: TurnBadge.height,
              width: TurnBadge.height * 2,
              child: Center(
                child: TeamBadge(side: widget.side, size: 34),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
