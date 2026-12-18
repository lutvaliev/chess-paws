import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/material.dart';

/// Gives the boards in [child] the colors of a board theme. Put it directly
/// around a `ChessBoard`: the rest of the app keeps its own colors
/// (docs/ux/rewards.md §5.3).
class BoardThemeScope extends StatelessWidget {
  const BoardThemeScope({
    required this.themeId,
    required this.child,
    this.blend = Duration.zero,
    super.key,
  });

  /// `meadow`, `winter` or `swamp`; `null` or unknown = meadow.
  final String? themeId;

  /// How long the colors blend when [themeId] changes (wardrobe preview).
  final Duration blend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedTheme(
      duration: blend,
      data: theme.copyWith(
        extensions: [
          for (final extension in theme.extensions.values)
            if (extension is! ChessPawsColors) extension,
          ChessPawsColors.boardTheme(themeId),
        ],
      ),
      child: child,
    );
  }
}
