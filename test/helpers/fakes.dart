import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/feedback_store.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'fake_voice.dart';

/// Records sound effects instead of playing them.
class FakeSfx implements SfxService {
  final played = <Sfx>[];

  /// Ducking changes, in order.
  final duckChanges = <bool>[];

  @override
  void play(Sfx sfx) => played.add(sfx);

  @override
  void setDucked({required bool ducked}) => duckChanges.add(ducked);
}

/// Records haptics instead of vibrating.
class FakeHaptics implements HapticsService {
  final played = <Haptic>[];

  @override
  void play(Haptic haptic) => played.add(haptic);
}

/// Fakes for one test, plus the provider overrides that install them:
/// sounds, haptics, Uhu's voice and an in-memory database.
class TestFeedback {
  TestFeedback({FakeVoice? voice}) : voice = voice ?? FakeVoice();

  final sfx = FakeSfx();
  final haptics = FakeHaptics();
  final FakeVoice voice;

  List<Override> get overrides => [
    sfxServiceProvider.overrideWithValue(sfx),
    hapticsServiceProvider.overrideWithValue(haptics),
    voiceServiceProvider.overrideWithValue(voice),
    ...feedbackStoreOverrides,
    appDatabaseProvider.overrideWith((ref) {
      final db = AppDatabase.inMemory();
      ref.onDispose(db.close);
      return db;
    }),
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
