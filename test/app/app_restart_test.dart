import 'dart:async';

import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/data_deletion.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

class _Silent implements Opponent {
  @override
  Future<Move> requestMove(Game game) => Completer<Move>().future;
}

/// The app as `main` starts it, killed and started again on one database.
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

  Future<void> start(
    WidgetTester tester, {
    AppDatabase Function()? openDatabase,
  }) async {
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
        openDatabase: openDatabase ?? AppDatabase.inMemory,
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

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(Scaffold, skipOffstage: false).first),
  );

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

  void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('killed in a game past the limit: bedtime first; the next day '
      'the game goes on', (tester) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15, used: 14 * 60);
    await start(tester);
    expect(find.byType(MapScreen), findsOneWidget);
    container(
      tester,
    ).read(routerProvider).go(AppRoutes.playAgainst('hedgehog'));
    await advance(tester, 1);
    tester.widget<ChessBoard>(find.byType(ChessBoard)).onMove!(
      Move.fromUci('e2e4'),
    );
    await advance(tester, 1);
    await tester.pump(const Duration(minutes: 3));
    expect(find.byType(BedtimeScreen), findsNothing);

    await start(tester);
    expect(find.byType(BedtimeScreen), findsOneWidget);
    expect(find.byType(MapScreen, skipOffstage: false), findsNothing);

    now = DateTime(2026, 12, 19, 9);
    await start(tester);
    expect(find.byType(MapScreen), findsOneWidget);
    container(
      tester,
    ).read(routerProvider).go(AppRoutes.playAgainst('hedgehog'));
    await advance(tester, 1);
    expect(
      tester
          .widget<ChessBoard>(find.byType(ChessBoard))
          .position
          .pieceAt(Square.parse('e4')),
      isNotNull,
    );
    await close(tester);
  });

  testWidgets('a lift survives a restart and ends with the day', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15, used: 20 * 60);
    await ScreenTimeRepository(
      db,
    ).setAllowance(kDefaultProfileId, calendarDay(now), limitLifted: true);
    await start(tester);
    expect(find.byType(MapScreen), findsOneWidget);
    now = DateTime(2026, 12, 19, 9);
    await ScreenTimeRepository(
      db,
    ).addSeconds(kDefaultProfileId, calendarDay(now), 20 * 60);
    await start(tester);
    expect(find.byType(BedtimeScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('a corrupt stored game and corrupt settings start quietly', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    addTearDown(db.close);
    await setUpFamily(limit: 15);
    await db.customStatement(
      'UPDATE profile_settings SET daily_limit_minutes = -7',
    );
    await SavedGamesRepository(db).save(
      kDefaultProfileId,
      'hedgehog',
      Game.fromUci(Position.initial(), ['e2e4']),
    );
    for (final moves in ['e2e4 e2e4', 'e2e4 zz9', ' ', 'e2e4  e7e5', '😀']) {
      await db.customStatement('UPDATE saved_games SET moves = ?', [moves]);
      await start(tester);
      expect(find.byType(MapScreen), findsOneWidget);
      container(
        tester,
      ).read(routerProvider).go(AppRoutes.playAgainst('hedgehog'));
      await advance(tester, 1);
      expect(tester.takeException(), isNull, reason: moves);
      expect(find.byType(ChessBoard), findsOneWidget, reason: moves);
      await SavedGamesRepository(db).save(
        kDefaultProfileId,
        'hedgehog',
        Game.fromUci(Position.initial(), ['e2e4']),
      );
    }
    await close(tester);
  });

  group('delete all data', () {
    late AppDatabase next;

    Future<void> prepare(WidgetTester tester) async {
      usePhoneScreen(tester);
      useReducedMotion(tester);
      next = AppDatabase.inMemory();
      addTearDown(next.close);
      await setUpFamily(limit: 60, used: 5 * 60);
      await SettingsRepository(db).setNickname(kDefaultProfileId, 'Nika');
      await SavedGamesRepository(db).save(
        kDefaultProfileId,
        'hedgehog',
        Game.fromUci(Position.initial(), ['e2e4', 'e7e5']),
      );
      await start(tester, openDatabase: () => next);
    }

    testWidgets('hidden during it: starts anew, nothing is left, the old day '
        'and game do not come back', (tester) async {
      await prepare(tester);
      final old = container(tester);
      final games = old.read(unfinishedGamesProvider);
      await games.resume(ForestOpponent.hedgehog);
      final usage = old.read(screenTimeProvider.notifier);
      final deletion = old.read(dataDeletionProvider.notifier)..begin();
      unawaited(usage.save());
      unawaited(deletion.delete());
      unawaited(
        games.save(
          ForestOpponent.hedgehog,
          Game.fromUci(Position.initial(), ['d2d4']),
        ),
      );
      unawaited(usage.addExtraTime());
      deletion.unwatch();
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await tester.pump(const Duration(seconds: 10));
      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expect(find.byType(MapScreen), findsNothing);
      await advance(tester, 2);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      for (final table in next.allTables) {
        expect(
          await next.select(table).get(),
          isEmpty,
          reason: table.actualTableName,
        );
      }
      final fresh = container(tester);
      expect(fresh.read(currentSettingsProvider), StoredSettings.defaults);
      expect(
        fresh.read(unfinishedGamesProvider).known(ForestOpponent.hedgehog),
        isNull,
      );
      await close(tester);
    });

    testWidgets('a failure keeps everything; the app still stores', (
      tester,
    ) async {
      await prepare(tester);
      await db.customStatement(
        'CREATE TRIGGER stop BEFORE DELETE ON saved_games '
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
      final c = container(tester)..listen(dataDeletionProvider, (_, _) {});
      final deletion = c.read(dataDeletionProvider.notifier)..begin();
      await deletion.delete();
      expect(c.read(dataDeletionProvider), DeletionStep.failed);
      expect(c.read(currentSettingsProvider).nickname, 'Nika');
      await tester.pump(const Duration(seconds: 61));
      await advance(tester, 1);
      expect(
        (await ScreenTimeRepository(
          db,
        ).load(kDefaultProfileId, calendarDay(now))).secondsUsed,
        greaterThanOrEqualTo(5 * 60 + 55),
      );
      expect(c.read(screenTimeProvider).isKnown, isTrue);
      await db.customStatement('DROP TRIGGER stop');
      await deletion.delete();
      expect(c.read(dataDeletionProvider), DeletionStep.done);
      final restarted = deletion.restart();
      await advance(tester, 1);
      await restarted;
      await advance(tester, 1);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        container(tester).read(restartAppProvider),
        isNotNull,
      );
      await close(tester);
    });
  });
}
