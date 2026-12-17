import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:flutter/material.dart';

/// Builds the app theme. Light only for now: a bright forest world.
ThemeData buildAppTheme() {
  const forest = Color(0xFF3F8F4F);
  final scheme = ColorScheme.fromSeed(
    seedColor: forest,
    surface: const Color(0xFFFFFBF2),
  );

  const minButton = Size(TapTargets.standard, TapTargets.standard);
  final roundedShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(24),
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.comfortable,
    extensions: const [ChessPawsColors.glade],
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minButton,
        shape: roundedShape,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: minButton),
    ),
  );
}
