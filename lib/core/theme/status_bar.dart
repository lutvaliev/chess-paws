import 'package:flutter/services.dart';

/// Color of the clock and battery signs, over the app's own background: before
/// Android 15 the bar would otherwise be a grey strip. Nothing else of the
/// system's bars is changed.
abstract final class StatusBar {
  /// Dark signs, for light screens.
  static const onLight = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
  );

  /// Light signs, for the dusk of bedtime.
  static const onDark = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  );
}
