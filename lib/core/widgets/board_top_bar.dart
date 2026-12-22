import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Top bar of every board screen (docs/ux/board.md §4): Home top-left,
/// Repeat (ear) top-right, always in the same place. 64 pt in toddler mode,
/// 48 pt otherwise. Place inside a [SafeArea].
class BoardTopBar extends StatelessWidget {
  const BoardTopBar({
    required this.ageMode,
    required this.onHome,
    required this.onRepeat,
    this.homeHint,
    this.center,
    this.showHome = true,
    super.key,
  });

  final AgeMode ageMode;
  final VoidCallback onHome;
  final VoidCallback onRepeat;

  /// Extra screen-reader hint for Home (map: "Back to Uhu").
  final String? homeHint;

  /// Optional middle content (lesson progress paws).
  final Widget? center;

  /// `false` hides Home and keeps its space (lesson reward: it has its own
  /// Map button).
  final bool showHome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = ageMode.minTapTarget;
    final style = IconButton.styleFrom(
      minimumSize: Size.square(size),
      fixedSize: Size.square(size),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          if (showHome)
            // Merged: the button is its own semantics node, and the hint alone
            // would be one more stop for a screen reader.
            MergeSemantics(
              child: Semantics(
                hint: homeHint,
                child: IconButton.filledTonal(
                  style: style,
                  iconSize: size * 0.55,
                  tooltip: l10n.homeButtonLabel,
                  onPressed: onHome,
                  icon: const Icon(Icons.home_rounded),
                ),
              ),
            )
          else
            SizedBox.square(dimension: size),
          Expanded(child: center ?? const SizedBox.shrink()),
          IconButton.filledTonal(
            style: style,
            iconSize: size * 0.55,
            tooltip: l10n.repeatButtonLabel,
            onPressed: onRepeat,
            icon: const Icon(Icons.hearing_rounded),
          ),
        ],
      ),
    );
  }
}
