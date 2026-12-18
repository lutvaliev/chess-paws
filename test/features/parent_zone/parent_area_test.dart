import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/erase_all.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/profile_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/parent_zone/parent_area.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  /// Passes the parental gate on `/grown-ups`.
  Future<void> openParentArea(AppHarness app) async {
    await app.go(AppRoutes.grownUps);
    final tester = app.tester;
    await tester.ensureVisible(find.byKey(const ValueKey('gate-hold')));
    await app.advance(0.3);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('gate-hold'))),
    );
    await app.advance(3.2);
    await gesture.up();
    await app.advance(0.5);
    final l10n = lookupAppLocalizations(const Locale('en'));
    final words = tester
        .widget<Text>(find.byKey(const ValueKey('gate-words')))
        .data;
    var number = 0;
    for (var t = 2; t <= 9; t++) {
      for (var o = 1; o <= 9; o++) {
        final w = l10n.numberTwoDigit(
          l10n.numberTens('n$t'),
          l10n.numberOnes('n$o'),
        );
        if (w == words) number = t * 10 + o;
      }
    }
    expect(number, isNonZero);
    for (final digit in '$number'.split('')) {
      await tester.ensureVisible(find.byKey(ValueKey('gate-$digit')));
      await tester.tap(find.byKey(ValueKey('gate-$digit')));
      await app.advance(0.2);
    }
    await app.advance(1);
    expect(find.byType(ParentArea), findsOneWidget);
  }

  Future<void> tapVisible(AppHarness app, String key) async {
    final finder = find.byKey(ValueKey(key));
    await app.tester.ensureVisible(finder);
    await app.advance(0.3);
    await app.tester.tap(finder);
    await app.advance(0.6);
  }

  testWidgets('profile, limit and switches are saved', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await openParentArea(app);
    final c = app.container;

    await tester.enterText(
      find.byKey(const ValueKey('parent-name')),
      ' Aysel ',
    );
    await app.advance(0.3);
    expect(
      await c.read(profileRepositoryProvider).load(kDefaultProfileId),
      const ChildProfile(name: 'Aysel'),
    );

    await tapVisible(app, 'age-years-4');
    var profile = await c
        .read(profileRepositoryProvider)
        .load(kDefaultProfileId);
    expect(profile.age, 4);
    var settings = await c
        .read(settingsRepositoryProvider)
        .load(kDefaultProfileId);
    expect(settings.ageMode, AgeMode.toddler, reason: 'age picks the mode');
    await tapVisible(app, 'age-junior');

    await tapVisible(app, 'limit-30');
    await tapVisible(app, 'toggle-sounds');
    await tapVisible(app, 'toggle-music');
    await tapVisible(app, 'toggle-voice');
    settings = await c.read(settingsRepositoryProvider).load(kDefaultProfileId);
    expect(settings.ageMode, AgeMode.junior);
    expect(settings.dailyLimitMinutes, 30);
    expect(
      [settings.sounds, settings.music, settings.voice],
      [
        false,
        false,
        false,
      ],
    );
    await tapVisible(app, 'limit-off');
    settings = await c.read(settingsRepositoryProvider).load(kDefaultProfileId);
    expect(settings.dailyLimitMinutes, isNull);
    profile = await c.read(profileRepositoryProvider).load(kDefaultProfileId);
    expect(profile.name, 'Aysel');

    await tapVisible(app, 'age-years-4');
    profile = await c.read(profileRepositoryProvider).load(kDefaultProfileId);
    expect(profile.age, isNull, reason: 'tapping the picked age removes it');
    expect(profile.name, 'Aysel');
  });

  testWidgets('limit choices are big enough to tap', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await openParentArea(app);
    for (final key in ['limit-off', 'limit-15', 'limit-60']) {
      expect(
        tester.getSize(find.byKey(ValueKey(key))).height,
        greaterThanOrEqualTo(48),
        reason: key,
      );
    }
  });

  testWidgets('small phone, largest text: everything fits or scrolls', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(size: const Size(320, 568), textScale: 2);
    await app.container
        .read(usageRepositoryProvider)
        .addTime(kDefaultProfileId, '2026-12-18', const Duration(minutes: 4));
    await openParentArea(app);
    for (final key in ['parent-time-week', 'parent-delete']) {
      await tapVisible(app, key);
    }
    await app.tester.tap(find.byKey(const ValueKey('parent-delete-cancel')));
    await app.advance(0.6);
    await app.go(AppRoutes.map);
    app.container.read(bedtimeProvider.notifier).set(const Bedtime(due: true));
    await app.advance(1);
    expect(find.byType(BedtimeScreen), findsOneWidget);
    await tapVisible(app, 'bedtime-grown-ups');
    expect(app.location, AppRoutes.grownUps);
  });

  testWidgets('a failed delete keeps everything and can be tried again', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(
      done: {'board_j1': 2},
      overrides: [
        eraseAllDataProvider.overrideWithValue(
          () async => throw StateError('disk full'),
        ),
      ],
    );
    await openParentArea(app);
    await tapVisible(app, 'parent-delete');
    await app.tester.tap(find.byKey(const ValueKey('parent-delete-confirm')));
    await app.advance(1);
    expect(
      find.text('Something went wrong. Nothing was deleted. Please try again.'),
      findsOneWidget,
    );
    expect(app.location, AppRoutes.grownUps);
    final db = app.container.read(appDatabaseProvider);
    expect(await db.select(db.lessonResults).get(), isNotEmpty);
    await app.advance(5);
    await tapVisible(app, 'parent-delete');
    expect(
      find.byKey(const ValueKey('parent-delete-confirm')),
      findsOneWidget,
    );
  });

  testWidgets('progress, weak topics and time', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: {'board_j1': 3, 'board_j2': 1});
    await app.container
        .read(usageRepositoryProvider)
        .addTime(kDefaultProfileId, '2026-12-18', const Duration(minutes: 4));
    await app.container
        .read(usageRepositoryProvider)
        .addTime(kDefaultProfileId, '2026-12-15', const Duration(minutes: 3));
    await openParentArea(app);

    final lessons = tester.widget<Text>(
      find.byKey(const ValueKey('parent-lessons-done')),
    );
    expect(lessons.data, startsWith('Lessons completed: 2 of '));
    expect(find.byKey(const ValueKey('parent-weak-board')), findsOneWidget);
    expect(find.byKey(const ValueKey('parent-weak-none')), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('parent-time-today'))).data,
      'Today: 4 min',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('parent-time-week'))).data,
      'Last 7 days: 7 min',
    );
  });

  testWidgets('a grown-up can add 15 minutes when time is up', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    final c = app.container;
    await c
        .read(settingsRepositoryProvider)
        .setDailyLimit(kDefaultProfileId, 15);
    for (var i = 0; i < 3; i++) {
      await c
          .read(usageRepositoryProvider)
          .addTime(kDefaultProfileId, '2026-12-18', const Duration(minutes: 5));
    }
    await openParentArea(app);
    expect(find.byKey(const ValueKey('parent-limit-reached')), findsOneWidget);
    expect(
      app.textIn(find.byKey(const ValueKey('parent-limit-extend')))?.data,
      'Add 15 minutes for today',
    );
    await tapVisible(app, 'parent-limit-extend');
    final db = c.read(appDatabaseProvider);
    final today = (await db.select(db.appUsage).get()).single;
    expect(today.extraMinutes, kExtendMinutes);
    expect(find.byKey(const ValueKey('parent-limit-extend')), findsNothing);
  });

  testWidgets('"Delete all data" asks, then leaves nothing', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: {'board_j1': 2}, daysDone: 2);
    final c = app.container;
    await c
        .read(settingsRepositoryProvider)
        .setOnboarded(kDefaultProfileId, done: true);
    await c.read(profileRepositoryProvider).setName(kDefaultProfileId, 'Aysel');
    await openParentArea(app);

    await tapVisible(app, 'parent-delete');
    await app.tester.tap(find.byKey(const ValueKey('parent-delete-cancel')));
    await app.advance(0.6);
    final db = c.read(appDatabaseProvider);
    expect(await db.select(db.lessonResults).get(), isNotEmpty);

    await tapVisible(app, 'parent-delete');
    await app.tester.tap(find.byKey(const ValueKey('parent-delete-confirm')));
    await app.advance(1.5);
    for (final table in db.allTables) {
      expect(
        await db.select(table).get(),
        isEmpty,
        reason: table.actualTableName,
      );
    }
    expect(app.location, AppRoutes.welcome);
  });

  group('bedtime', () {
    testWidgets('calm screens go to bed; Uhu speaks; no countdown', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.container
          .read(profileRepositoryProvider)
          .setName(kDefaultProfileId, 'Aysel');
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true));
      await app.advance(1);
      expect(app.location, AppRoutes.bedtime);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(app.feedback.voice.keys, contains(BedtimeScreen.voiceKey));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('bedtime-text'))).data,
        'Aysel, the animals are sleepy. See you tomorrow!',
      );
      expect(
        visibleText(tester).where((t) => RegExp(r'\d').hasMatch(t)),
        isEmpty,
      );

      // Other places lead back to bed.
      await app.go(AppRoutes.album);
      expect(app.location, AppRoutes.bedtime);

      // The grown-ups' door stays open.
      await app.tap('bedtime-grown-ups');
      expect(app.location, AppRoutes.grownUps);

      app.container.read(bedtimeProvider.notifier).set(Bedtime.awake);
      await app.go(AppRoutes.bedtime);
      expect(app.location, AppRoutes.map);
    });

    testWidgets('toddler bedtime has no text', (tester) async {
      final app = AppHarness(tester);
      await app.boot(mode: AgeMode.toddler);
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true));
      await app.advance(1);
      expect(find.byType(BedtimeScreen), findsOneWidget);
      expect(visibleText(tester), isEmpty);
    });

    testWidgets('a lesson may finish, until the grace time is over', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.lesson('board_j1'));
      expect(find.byType(LessonScreen), findsOneWidget);
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true));
      await app.advance(1);
      expect(find.byType(LessonScreen), findsOneWidget);
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true, overtime: Bedtime.grace));
      await app.advance(1);
      expect(app.location, AppRoutes.bedtime);
      expect(find.byType(LessonScreen), findsNothing);
      await app.advance(5);
    });

    testWidgets('only the lesson under way may finish, not a new one', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.lesson('board_j1'));
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true));
      await app.advance(1);
      expect(find.byType(LessonScreen), findsOneWidget);
      await app.go(AppRoutes.lesson('board_j2'));
      expect(app.location, AppRoutes.bedtime);
      await app.advance(5);
    });

    testWidgets('system back from a lesson lands in bed, not on the map', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.lesson('board_j1'));
      app.container
          .read(bedtimeProvider.notifier)
          .set(const Bedtime(due: true));
      await app.advance(1);
      expect(find.byType(LessonScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await app.advance(1);
      expect(app.location, AppRoutes.bedtime);
      await app.advance(5);
    });
  });
}
