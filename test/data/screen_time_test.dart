import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/data/screen_time/screen_time_meter.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails while [broken].
class _Repository extends ScreenTimeRepository {
  _Repository(super._db);

  bool broken = false;
  int writes = 0;

  @override
  Future<DayUsage> load(String profileId, String day) =>
      broken ? Future.error(StateError('x')) : super.load(profileId, day);

  @override
  Future<DayUsage> addSeconds(String profileId, String day, int seconds) {
    writes++;
    return broken
        ? Future.error(StateError('x'))
        : super.addSeconds(profileId, day, seconds);
  }

  @override
  Future<DayUsage> setAllowance(
    String profileId,
    String day, {
    int? extraMinutes,
    bool? limitLifted,
  }) => broken
      ? Future.error(StateError('x'))
      : super.setAllowance(
          profileId,
          day,
          extraMinutes: extraMinutes,
          limitLifted: limitLifted,
        );
}

void main() {
  group('meter', () {
    var elapsed = Duration.zero;
    var now = DateTime(2026, 12, 18, 10);
    late ScreenTimeMeter meter;

    void pass(Duration time) {
      elapsed += time;
      now = now.add(time);
      meter.sample();
    }

    setUp(() {
      elapsed = Duration.zero;
      now = DateTime(2026, 12, 18, 10);
      meter = ScreenTimeMeter(elapsed: () => elapsed, now: () => now)
        ..setStored(const DayUsage(day: '2026-12-18'))
        ..limitMinutes = 15
        ..isCounting = true;
    });

    test('phases at the limit, minute 9 and minute 10', () {
      for (final (minutes, phase) in [
        (14, ScreenTimePhase.open),
        (1, ScreenTimePhase.reached),
        (8, ScreenTimePhase.reached),
        (1, ScreenTimePhase.findPause),
        (1, ScreenTimePhase.over),
        (60, ScreenTimePhase.over),
      ]) {
        pass(Duration(minutes: minutes));
        expect(meter.status.phase, phase);
      }
      expect(meter.untilNextPhase, isNull);
    });

    test('changing the device clock changes no minutes', () {
      pass(const Duration(minutes: 5));
      now = now.add(const Duration(hours: 3));
      meter.sample();
      now = now.subtract(const Duration(hours: 5));
      meter.sample();
      expect(meter.used, const Duration(minutes: 5));
    });

    test('over midnight each day gets its part', () {
      now = DateTime(2026, 12, 18, 23, 59, 50);
      meter.sample();
      pass(const Duration(seconds: 30));
      expect(meter.today, '2026-12-19');
      expect(meter.unsaved, {'2026-12-18': 10, '2026-12-19': 20});
    });

    test('nothing counts while stopped', () {
      meter.isCounting = false;
      pass(const Duration(hours: 1));
      meter.isCounting = true;
      pass(const Duration(minutes: 1));
      expect(meter.used, const Duration(minutes: 1));
    });

    test('saving keeps the total and the part of a second', () {
      pass(const Duration(milliseconds: 2500));
      meter.markSaved(2, const DayUsage(day: '2026-12-18', secondsUsed: 2));
      expect(meter.used, const Duration(milliseconds: 2500));
      expect(meter.unsaved, isEmpty);
    });

    test('extra minutes: on top of what is left, else 15 from now', () {
      pass(const Duration(minutes: 5));
      expect(meter.nextExtraMinutes, 15);
      pass(const Duration(minutes: 17, seconds: 20));
      // 7:20 over the limit.
      expect(meter.nextExtraMinutes, 8 + 15);
      meter.setStored(const DayUsage(day: '2026-12-18', extraMinutes: 23));
      expect(meter.status.phase, ScreenTimePhase.open);
      expect(minutesLeft(meter.status, meter.usage), 16);
      expect(meter.nextExtraMinutes, 23 + 15);
    });

    test('unknown usage means no limit', () {
      pass(const Duration(hours: 2));
      expect(meter.status.graceOver, isTrue);
      meter.isReliable = false;
      expect(meter.status.limitReached, isFalse);
      expect(meter.status.isKnown, isFalse);
    });
  });

  test('history: 7 days, today first, also over a clock change', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = ScreenTimeRepository(db);
    await repo.addSeconds('p', '2026-03-29', 60);
    await repo.addSeconds('p', '2026-03-29', 5);
    await repo.addSeconds('p', '2026-03-20', 99);
    await repo.addSeconds('q', '2026-03-30', 99);
    final days = await repo.history('p', today: '2026-03-30');
    expect(days.map((d) => d.day), [
      for (var d = 30; d > 23; d--) '2026-03-$d',
    ]);
    expect(days.map((d) => d.secondsUsed), [0, 65, 0, 0, 0, 0, 0]);
  });

  test('only the 7 most recent days are kept, for each profile', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = ScreenTimeRepository(db);
    Future<Set<String>> days(String profile) async => {
      for (final r in await db.select(db.screenTimeDays).get())
        if (r.profileId == profile) r.day,
    };
    await repo.addSeconds('q', '2026-01-01', 60);
    // With gaps: days without play take no place.
    const played = [
      '2026-02-01',
      '2026-02-03',
      '2026-02-10',
      '2026-02-26',
      '2026-02-27',
      '2026-03-01',
      '2026-03-05',
      '2026-03-06',
    ];
    for (final day in played.take(7)) {
      await repo.addSeconds('p', day, 60);
    }
    expect(await days('p'), played.take(7).toSet());
    await repo.addSeconds('p', played.last, 60);
    expect(await days('p'), played.skip(1).toSet());
    expect(await days('q'), {'2026-01-01'});
  });

  test('a device clock that was ahead deletes nothing of today', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = ScreenTimeRepository(db);
    await repo.addSeconds('p', '2026-03-05', 60);
    for (var d = 1; d <= 6; d++) {
      await repo.addSeconds('p', '2027-01-0$d', 1);
      await repo.addSeconds('p', '2026-03-05', 1);
    }
    expect((await repo.load('p', '2026-03-05')).secondsUsed, 66);
    expect(await db.select(db.screenTimeDays).get(), hasLength(7));
  });

  group('provider', () {
    late AppDatabase db;
    late _Repository repository;
    late ProviderContainer container;
    late DateTime start;

    Future<void> boot(
      WidgetTester tester, {
      int? limit,
      int used = 0,
      Widget child = const SizedBox(),
    }) async {
      db = AppDatabase.inMemory();
      repository = _Repository(db);
      start = DateTime(2026, 12, 18, 10);
      final zero = tester.binding.clock.now();
      Duration elapsed() => tester.binding.clock.now().difference(zero);
      await SettingsRepository(db).setDailyLimit(kDefaultProfileId, limit);
      if (used > 0) {
        await repository.addSeconds(kDefaultProfileId, '2026-12-18', used);
      }
      repository.writes = 0;
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          screenTimeRepositoryProvider.overrideWithValue(repository),
          monotonicClockProvider.overrideWithValue(elapsed),
          clockProvider.overrideWithValue(() => start.add(elapsed())),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: ScreenTimeHost(child: child),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1));
    }

    ScreenTimeStatus status() => container.read(screenTimeProvider);
    ScreenTime notifier() => container.read(screenTimeProvider.notifier);
    Future<int> stored() async => (await repository.load(
      kDefaultProfileId,
      '2026-12-18',
    )).secondsUsed;

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    }

    void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('saves every 30 s, reaches the phases on time', (t) async {
      await boot(t, limit: 15);
      await t.pump(const Duration(seconds: 31));
      expect(await stored(), inInclusiveRange(29, 31));
      for (var i = 0; i < 14; i++) {
        await t.pump(const Duration(minutes: 1));
      }
      expect(status().limitReached, isFalse);
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      expect(status().limitReached, isTrue);
      expect(status().shouldFindPause, isFalse);

      expect(await notifier().addExtraTime(), isTrue);
      expect(status().limitReached, isFalse);
      expect(status().extraMinutes, inInclusiveRange(15, 16));
      await close(t);
    });

    testWidgets('no timer and no time in the background', (t) async {
      await boot(t);
      await t.pump(const Duration(seconds: 10));
      lifecycle(t, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await t.pump(const Duration(milliseconds: 1));
      expect(await stored(), inInclusiveRange(9, 10), reason: 'on pause');
      final writes = repository.writes;
      await t.pump(const Duration(hours: 2));
      expect(repository.writes, writes);
      lifecycle(t, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await t.pump(const Duration(seconds: 5));
      await notifier().save();
      expect(await stored(), inInclusiveRange(14, 15));
      await close(t);
    });

    testWidgets('an exempt place does not count', (t) async {
      final exempt = ValueNotifier(true);
      addTearDown(exempt.dispose);
      await boot(
        t,
        child: ValueListenableBuilder(
          valueListenable: exempt,
          builder: (_, value, _) => value
              ? const ScreenTimeExempt(child: SizedBox())
              : const SizedBox(),
        ),
      );
      await t.pump(const Duration(minutes: 5));
      expect(await stored(), 0);
      expect(repository.writes, 0);
      exempt.value = false;
      await t.pump();
      await t.pump(const Duration(seconds: 10));
      exempt.value = true;
      await t.pump();
      await t.pump(const Duration(minutes: 5));
      expect(await stored(), inInclusiveRange(9, 10));
      await close(t);
    });

    testWidgets('limit, lift and extras take effect at once', (t) async {
      await boot(t, used: 20 * 60);
      expect(status().limitReached, isFalse);
      expect(await notifier().setLimit(15), isTrue);
      expect(status().limitReached, isTrue);
      expect(await notifier().setLimitLifted(lifted: true), isTrue);
      expect(status().limitReached, isFalse);
      expect(status().limitLifted, isTrue);
      await notifier().setLimit(15);
      expect(status().limitLifted, isTrue, reason: 'the same choice');
      await notifier().setLimitLifted(lifted: false);
      expect(status().limitReached, isTrue);
      await notifier().addExtraTime();
      expect(status().extraMinutes, inInclusiveRange(20, 21));
      expect(status().limitReached, isFalse);
      await notifier().setLimit(30);
      expect(status().extraMinutes, 0);
      await notifier().setLimit(15);
      expect(status().limitReached, isTrue);
      // The setting alone, from elsewhere, works as well.
      await SettingsRepository(db).setDailyLimit(kDefaultProfileId, null);
      await t.pump(const Duration(milliseconds: 1));
      expect(status().limitReached, isFalse);
      await close(t);
    });

    testWidgets('a new day opens again, also while not counting', (t) async {
      await boot(
        t,
        limit: 15,
        used: 60 * 60,
        child: const ScreenTimeExempt(child: SizedBox()),
      );
      expect(status().graceOver, isTrue);
      start = start.add(const Duration(days: 1));
      notifier().refresh();
      expect(status().limitReached, isFalse);
      await t.pump(const Duration(milliseconds: 1));
      expect(status().isKnown, isTrue);
      await close(t);
    });

    testWidgets('the device clock a month ahead and back: what was played '
        'today is still known', (t) async {
      await boot(t, limit: 15, used: 20 * 60);
      expect(status().limitReached, isTrue);
      start = start.add(const Duration(days: 30));
      notifier().refresh();
      await t.pump(const Duration(seconds: 31));
      expect(status().limitReached, isFalse, reason: 'another day');
      start = start.subtract(const Duration(days: 30));
      notifier().refresh();
      await t.pump(const Duration(milliseconds: 1));
      expect(await stored(), greaterThanOrEqualTo(20 * 60));
      expect(status().limitReached, isTrue);
      await close(t);
    });

    testWidgets('a broken database lifts the limit, loses no time and '
        'reports failed changes', (t) async {
      await boot(t, limit: 15, used: 60 * 60);
      expect(status().graceOver, isTrue);
      repository.broken = true;
      await t.pump(const Duration(seconds: 31));
      expect(status().limitReached, isFalse);
      expect(status().isKnown, isFalse);
      expect(await notifier().addExtraTime(), isFalse);
      expect(status().extraMinutes, 0);
      container.listen(todayUsageProvider, (_, _) {});
      await t.pump(const Duration(milliseconds: 1));
      expect(container.read(todayUsageProvider).value, isNull);
      repository.broken = false;
      await t.pump(const Duration(seconds: 31));
      expect(await stored(), inInclusiveRange(3658, 3662));
      expect(status().graceOver, isTrue);
      await close(t);
    });
  });
}
