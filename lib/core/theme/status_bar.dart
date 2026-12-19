import 'package:flutter/services.dart';

/// Color of the clock and battery signs. Nothing else of the system's bars
/// is changed.
abstract final class StatusBar {
  /// Dark signs, for light screens.
  static const onLight = SystemUiOverlayStyle(
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
  );

  /// Light signs, for the dusk of bedtime.
  static const onDark = SystemUiOverlayStyle(
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  );
}
