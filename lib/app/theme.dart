import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/material.dart';

/// Builds the app theme. Light only for now: a bright forest world.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ForestPalette.playGreen,
    primary: ForestPalette.playGreen,
    onPrimary: ForestPalette.cream,
    secondaryContainer: ForestPalette.sage,
    onSecondaryContainer: ForestPalette.ink,
    surface: ForestPalette.cream,
    onSurface: ForestPalette.ink,
  );

  const minButton = Size(TapTargets.standard, TapTargets.standard);
  final roundedShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Nunito',
    scaffoldBackgroundColor: scheme.surface,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.comfortable,
    extensions: const [ChessPawsColors.glade],
    // Buttons keep the standard density: "comfortable" draws a 48 pt button
    // only 44 pt tall.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.standard,
        minimumSize: minButton,
        shape: roundedShape,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        visualDensity: VisualDensity.standard,
        minimumSize: minButton,
        shape: roundedShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.standard,
        minimumSize: minButton,
      ),
    ),
  );
}
