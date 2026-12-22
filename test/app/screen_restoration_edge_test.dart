import 'dart:async';

import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/minigames/minigame_screen.dart';
import 'package:chess_paws/features/minigames/minigames_hub_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/grown_ups_screen.dart';
import 'package:chess_paws/features/parent_zone/licenses_screen.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/features/rewards/album_screen.dart';
import 'package:chess_paws/features/rewards/sticker_screen.dart';
import 'package:chess_paws/features/rewards/wardrobe_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

class _Silent implements Opponent {
  @override
  Future<Move> requestMove(Game game) => Completer<Move>().future;
}

/// Edge cases of route restoration after the system ended the process
/// (see screen_restoration_test.dart for the main rules).
void main() {
  late AppDatabase db;
  late DateTime now;
  var run = 0;

  setUp(() {
    db = AppDatabase.inMemory();
    now = DateTime(2026, 12, 18, 10);
  });

  Future<void> advance(WidgetTester tester, double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A new app (new providers, new router) on the same database, as after
  /// a process start.
  Future<void> start(WidgetTester tester) async {
    final feedback = TestFeedback();
    rootBundle.clear();
    await tester.pumpWidget(
      AppRoot(
        key: ValueKey(run++),
        database: db,
        bootSettings: await SettingsRepository(db).load(kDefaultProfileId),
        bootUsage: await ScreenTimeRepository(
          db,
        ).load(kDefaultProfileId, calendarDay(now)),
        openDatabase: AppDatabase.inMemory,
        overrides: [
          sfxServiceProvider.overrideWithValue(feedback.sfx),
          hapticsServiceProvider.overrideWithValue(feedback.haptics),
          voiceServiceProvider.overrideWithValue(feedback.voice),
          dailyContentProvider.overrideWith((ref) async => easyDaily),
          opponentFactoryProvider.overrideWithValue((_) => _Silent()),
          clockProvider.overrideWithValue(() => now),
          monotonicClockProvider.overrideWithValue(
            () => tester.binding.clock.now().difference(DateTime(2020)),
          ),
        ],
      ),
    );
    await advance(tester, 1);
  }

  GoRouter router(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(Scaffold, skipOffstage: false).first),
  ).read(routerProvider);

  String location(WidgetTester tester) =>
      router(tester).routerDelegate.currentConfiguration.uri.toString();

  Future<void> go(WidgetTester tester, String to) async {
    router(tester).go(to);
    await advance(tester, 1);
  }

  /// Like `WidgetTester.restartAndRestore`, but the new process also gets
  /// new providers: the saved state is all that survives.
  Future<void> killAndRestore(
    WidgetTester tester, {
    Future<void> Function()? whileDead,
  }) async {
    final saved = await tester.getRestorationData();
    await tester.pumpWidget(Container(key: UniqueKey()));
    await tester.pump();
    await whileDead?.call();
    tester.binding.restorationManager.restoreFrom(saved);
    await start(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await advance(tester, 1);
  }

  Future<void> setUpFamily({int? limit, int used = 0}) async {
    final settings = SettingsRepository(db);
    await settings.setOnboarded(kDefaultProfileId, done: true);
    await settings.setLanguage(kDefaultProfileId, 'en');
    final usage = ScreenTimeRepository(db);
    await usage.setLimit(kDefaultProfileId, calendarDay(now), limit);
    await usage.addSeconds(kDefaultProfileId, calendarDay(now), used);
  }

  setUp(() => run = 0);

  /// Restores [route] after a kill and checks where the app lands.
  Future<void> restoreAt(WidgetTester tester, String route) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, route);
    await killAndRestore(tester);
  }

  testWidgets('a mini-game level comes back; back leads to the hub', (
    tester,
  ) async {
    final level = AppRoutes.minigame('carrots_j1');
    await restoreAt(tester, level);
    expect(location(tester), level);
    expect(find.byType(MinigameScreen), findsOneWidget);
    expect(
      find.byType(MinigamesHubScreen, skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('an unknown mini-game level does not crash', (tester) async {
    await restoreAt(tester, AppRoutes.minigame('no_such_level'));
    await advance(tester, 2);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the daily play comes back', (tester) async {
    await restoreAt(tester, AppRoutes.dailyPlay);
    expect(location(tester), AppRoutes.dailyPlay);
    expect(find.byType(DailyPlayScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the wardrobe comes back', (tester) async {
    await restoreAt(tester, AppRoutes.wardrobe);
    expect(location(tester), AppRoutes.wardrobe);
    expect(find.byType(WardrobeScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('a found sticker comes back above the album', (tester) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    for (final id in ['bunny_j1', 'bunny_t1']) {
      await ProgressRepository(db, now: () => now).recordCompletion(
        profileId: kDefaultProfileId,
        lessonId: id,
        stars: 3,
      );
    }
    await start(tester);
    final sticker = AppRoutes.sticker('bunny');
    await go(tester, sticker);
    expect(find.byType(StickerScreen), findsOneWidget);

    await killAndRestore(tester);
    expect(location(tester), sticker);
    expect(find.byType(StickerScreen), findsOneWidget);
    expect(find.byType(AlbumScreen, skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('an unknown sticker restored goes to the album', (tester) async {
    await restoreAt(tester, AppRoutes.sticker('no_such_sticker'));
    await advance(tester, 1);
    expect(location(tester), AppRoutes.album);
    expect(find.byType(AlbumScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('a restored lesson whose id is unknown returns to the map', (
    tester,
  ) async {
    await restoreAt(tester, AppRoutes.lesson('no_such_lesson'));
    await advance(tester, 3);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('back after a restored lesson returns to the map', (
    tester,
  ) async {
    await restoreAt(tester, AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await advance(tester, 1);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(LessonScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('a restored bedtime opens the map once the limit is gone', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15, used: 15 * 60 + 1);
    await start(tester);
    expect(find.byType(BedtimeScreen), findsOneWidget);

    await killAndRestore(
      tester,
      whileDead: () => ScreenTimeRepository(
        db,
      ).setLimit(kDefaultProfileId, calendarDay(now), null),
    );
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('a restored welcome after the setup was finished: the map', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await start(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await killAndRestore(tester, whileDead: setUpFamily);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('the license page under the zone is never restored', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    final gate = AppHarness(tester);
    await go(tester, AppRoutes.grownUps);
    await gate.holdGate();
    await gate.typeAtGate(gate.gateNumber);
    await go(tester, AppRoutes.grownUpsData);
    await gate.tap('data-licenses');
    await advance(tester, 1);
    expect(find.byType(LicensesScreen), findsOneWidget);

    await killAndRestore(tester);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(LicensesScreen, skipOffstage: false), findsNothing);
    expect(find.byType(GrownUpsScreen, skipOffstage: false), findsNothing);

    // The zone opens again behind its gate, not already open.
    await go(tester, AppRoutes.grownUps);
    expect(find.byKey(const ValueKey('gate-hold')), findsOneWidget);
    await close(tester);
  });

  testWidgets('a restored child screen while the setup is not finished', (
    tester,
  ) async {
    // Only reachable if the setup flag is lost while a child screen is
    // open (e.g. the debug menu's "setup again"). Pins today's behavior: the
    // setup is skipped.
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, AppRoutes.lesson('board_j1'));

    await killAndRestore(
      tester,
      whileDead: () =>
          SettingsRepository(db).setOnboarded(kDefaultProfileId, done: false),
    );
    expect(tester.takeException(), isNull);
    // No redirect to the welcome: the restored screen opens (see report).
    expect(location(tester), AppRoutes.lesson('board_j1'));
    await close(tester);
  });

  testWidgets('a restart inside the app (data deleted) starts fresh', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LessonScreen)),
    );
    unawaited(container.read(restartAppProvider)());
    await advance(tester, 3);
    // The new app has default settings: the first launch.
    expect(location(tester), AppRoutes.welcome);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(LessonScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('a restart inside the app from the zone opens the welcome', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, AppRoutes.grownUpsData);
    expect(find.byType(GrownUpsScreen), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(GrownUpsScreen)),
    );
    unawaited(container.read(restartAppProvider)());
    await advance(tester, 3);
    expect(location(tester), AppRoutes.welcome);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('an unknown opponent restored does not crash', (tester) async {
    await restoreAt(tester, AppRoutes.playAgainst('no_such_animal'));
    await advance(tester, 2);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('killed twice: the lesson comes back both times', (
    tester,
  ) async {
    await restoreAt(tester, AppRoutes.lesson('board_j1'));
    await killAndRestore(tester);
    expect(location(tester), AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('killed again after the zone became the map: the map', (
    tester,
  ) async {
    await restoreAt(tester, AppRoutes.grownUpsTime);
    expect(location(tester), AppRoutes.map);
    await killAndRestore(tester);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(GrownUpsScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });
}
