import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

void main() {
  testWidgets('deleting all data leads to the first launch on an empty '
      'database', (tester) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    final feedback = TestFeedback();
    final first = AppDatabase.inMemory();
    final second = AppDatabase.inMemory();
    addTearDown(second.close);
    final settings = SettingsRepository(first);
    await settings.setOnboarded(kDefaultProfileId, done: true);
    await settings.setNickname(kDefaultProfileId, 'Nika');
    rootBundle.clear();
    await tester.pumpWidget(
      AppRoot(
        database: first,
        bootSettings: await settings.load(kDefaultProfileId),
        openDatabase: () => second,
        overrides: [
          sfxServiceProvider.overrideWithValue(feedback.sfx),
          hapticsServiceProvider.overrideWithValue(feedback.haptics),
          voiceServiceProvider.overrideWithValue(feedback.voice),
          dailyContentProvider.overrideWith((ref) async => easyDaily),
        ],
      ),
    );
    Future<void> advance() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await advance();
    expect(find.byType(MapScreen), findsOneWidget);
    ProviderContainer container() =>
        ProviderScope.containerOf(tester.element(find.byType(MapScreen)));
    final old = container();
    final eraser = old.read(dataEraserProvider);
    final guard = old.read(gateGuardProvider);
    final sounds = old.read(soundsEnabledProvider.notifier);
    expect(await sounds.set(enabled: false), isTrue);
    expect((await settings.load(kDefaultProfileId)).sounds, isFalse);

    await eraser.eraseAll();
    await advance();
    expect(await first.select(first.dailyQuests).get(), isEmpty);
    expect(await first.select(first.screenTimeDays).get(), isEmpty);
    final restarted = eraser.restart();
    await advance();
    await restarted;
    await advance();

    expect(find.byType(MapScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    final next = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    expect(next, isNot(same(old)));
    expect(next.read(routerProvider).state.uri.path, AppRoutes.welcome);
    expect(next.read(currentSettingsProvider).nickname, isNull);
    expect(next.read(soundsEnabledProvider), isTrue);
    expect(next.read(gateGuardProvider), same(guard));
    for (final table in second.allTables) {
      expect(await second.select(table).get(), isEmpty);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
