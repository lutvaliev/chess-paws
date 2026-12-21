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
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/grown_ups_screen.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/features/play_vs_ai/game_screen.dart';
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

/// The system ends the process in the background and hands the saved state
/// back when the child returns: the screen (route) comes back, the parent
/// zone never does, bedtime still wins.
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

  testWidgets('a lesson comes back after the process was ended', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);

    await killAndRestore(tester);
    expect(location(tester), AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);
    // "Back" still leads to the map below it.
    expect(find.byType(MapScreen, skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('a game keeps its lesson query when it comes back', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    final game = AppRoutes.playAgainst('hedgehog', lessonId: 'board_j1');
    await go(tester, game);
    expect(find.byType(GameScreen), findsOneWidget);

    await killAndRestore(tester);
    expect(location(tester), game);
    final screen = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(screen.opponentId, 'hedgehog');
    expect(screen.lessonId, 'board_j1');
    await close(tester);
  });

  for (final zone in [AppRoutes.grownUps, AppRoutes.grownUpsData]) {
    testWidgets('the parent zone ($zone) is never restored: the map opens', (
      tester,
    ) async {
      usePhoneScreen(tester);
      useReducedMotion(tester);
      addTearDown(db.close);
      await setUpFamily();
      await start(tester);
      await go(tester, zone);
      expect(find.byType(GrownUpsScreen), findsOneWidget);

      await killAndRestore(tester);
      expect(location(tester), AppRoutes.map);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.byType(GrownUpsScreen, skipOffstage: false), findsNothing);

      // Later the zone opens as usual (behind its gate).
      await go(tester, zone);
      expect(find.byType(GrownUpsScreen), findsOneWidget);
      await close(tester);
    });
  }

  testWidgets('the parent zone restored past the limit: bedtime', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15);
    await start(tester);
    await go(tester, AppRoutes.grownUps);

    await killAndRestore(
      tester,
      whileDead: () => ScreenTimeRepository(
        db,
      ).addSeconds(kDefaultProfileId, calendarDay(now), 15 * 60 + 1),
    );
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(find.byType(GrownUpsScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('a restored lesson goes to bedtime when the limit is reached', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15);
    await start(tester);
    await go(tester, AppRoutes.lesson('board_j1'));
    expect(find.byType(LessonScreen), findsOneWidget);

    await killAndRestore(
      tester,
      whileDead: () => ScreenTimeRepository(
        db,
      ).addSeconds(kDefaultProfileId, calendarDay(now), 15 * 60 + 1),
    );
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(find.byType(LessonScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('a fresh app (old saved state dropped) opens the map', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily();
    await start(tester);
    await go(tester, AppRoutes.lesson('board_j1'));
    await close(tester);

    await start(tester);
    expect(location(tester), AppRoutes.map);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(LessonScreen, skipOffstage: false), findsNothing);
    await close(tester);
  });

  testWidgets('a first normal start opens the welcome', (tester) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await start(tester);
    expect(location(tester), AppRoutes.welcome);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await close(tester);
  });
}
