import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// Records sound effects instead of playing them.
class FakeSfx implements SfxService {
  final played = <Sfx>[];

  @override
  void play(Sfx sfx) => played.add(sfx);
}

/// Records haptics instead of vibrating.
class FakeHaptics implements HapticsService {
  final played = <Haptic>[];

  @override
  void play(Haptic haptic) => played.add(haptic);
}

/// Fakes for one test, plus the provider overrides that install them.
class TestFeedback {
  final sfx = FakeSfx();
  final haptics = FakeHaptics();

  List<Override> get overrides => [
    sfxServiceProvider.overrideWithValue(sfx),
    hapticsServiceProvider.overrideWithValue(haptics),
  ];
}

/// Sets a phone-sized logical screen (default 375×667 pt) for the test.
void usePhoneScreen(WidgetTester tester, {Size size = const Size(375, 667)}) {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  addTearDown(tester.view.reset);
}

/// Turns on the platform "reduce motion" setting for the test.
void useReducedMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Wraps [child] in the app theme, English localizations and fakes.
Widget testApp(Widget child, TestFeedback feedback) {
  return ProviderScope(
    overrides: feedback.overrides,
    child: MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  );
}
