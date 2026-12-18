import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScreenTimeTracker', () {
    late AppDatabase db;
    late UsageRepository usage;
    late SettingsRepository settings;
    late DateTime now;
    late List<Bedtime> heard;
    late ScreenTimeTracker tracker;

    setUp(() {
      db = AppDatabase.inMemory();
      usage = UsageRepository(db);
      settings = SettingsRepository(db);
      now = DateTime(2026, 12, 18, 10);
      heard = [];
      tracker = ScreenTimeTracker(
        usage: usage,
        settings: settings,
        clock: () => now,
        onBedtime: heard.add,
        tick: const Duration(milliseconds: 20),
      );
    });
    tearDown(() async {
      await tracker.stop();
      await db.close();
    });

    Future<void> tickWith(Duration time) async {
      now = now.add(time);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }

    Future<DayUsage> day(String d) =>
        usage.watchDay(kDefaultProfileId, d).first;

    test('counts foreground time and reports bedtime at the limit', () async {
      await settings.setDailyLimit(kDefaultProfileId, 15);
      tracker.start();
      await tickWith(const Duration(minutes: 5));
      await tickWith(const Duration(minutes: 5));
      expect((await day('2026-12-18')).seconds, 600);
      expect(heard.last.due, isFalse);
      await tickWith(const Duration(minutes: 5));
      expect((await day('2026-12-18')).seconds, 900);
      expect(heard.last.due, isTrue);
      expect(heard.last.insistent, isFalse);
    });

    test('a grown-up raising the limit wakes the forest at once', () async {
      await settings.setDailyLimit(kDefaultProfileId, 15);
      tracker.start();
      await tickWith(const Duration(minutes: 5));
      await tickWith(const Duration(minutes: 5));
      await tickWith(const Duration(minutes: 5));
      expect(heard.last.due, isTrue);
      await settings.setDailyLimit(kDefaultProfileId, 30);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(heard.last.due, isFalse);
      await usage.addExtraMinutes(kDefaultProfileId, '2026-12-18', 15);
      await settings.setDailyLimit(kDefaultProfileId, 15);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(heard.last.due, isFalse);
    });

    test('hidden time is not counted', () async {
      tracker.start();
      await tickWith(const Duration(minutes: 1));
      final binding = TestWidgetsFlutterBinding.instance;
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(binding.handleAppLifecycleStateChanged);
      await tickWith(const Duration(minutes: 30));
      expect((await day('2026-12-18')).seconds, 60);
      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(binding.handleAppLifecycleStateChanged);
      await tickWith(const Duration(minutes: 1));
      expect((await day('2026-12-18')).seconds, 120);
    });

    test('a new day starts from zero; midnight splits a step', () async {
      await settings.setDailyLimit(kDefaultProfileId, 15);
      now = DateTime(2026, 12, 18, 23, 48);
      tracker.start();
      for (var i = 0; i < 4; i++) {
        await tickWith(const Duration(minutes: 5));
      }
      expect((await day('2026-12-18')).seconds, 12 * 60);
      expect((await day('2026-12-19')).seconds, 8 * 60);
      expect(heard.last.due, isFalse);
    });

    test('a long sleep is counted as one step at most', () async {
      tracker.start();
      await tickWith(const Duration(hours: 2));
      expect(
        (await day('2026-12-18')).seconds,
        UsageRepository.maxStep.inSeconds,
      );
    });

    test('stop saves the last bit and ends counting', () async {
      tracker.start();
      now = now.add(const Duration(seconds: 7));
      await tracker.stop();
      expect((await day('2026-12-18')).seconds, 7);
      await tickWith(const Duration(minutes: 5));
      expect((await day('2026-12-18')).seconds, 7);
      expect(tracker.running, isFalse);
    });

    test('time while held for a grown-up is not counted', () async {
      tracker.start();
      await tickWith(const Duration(minutes: 1));
      tracker.hold(held: true);
      await tickWith(const Duration(minutes: 4));
      expect((await day('2026-12-18')).seconds, 60);
      tracker.hold(held: false);
      await tickWith(const Duration(minutes: 1));
      expect((await day('2026-12-18')).seconds, 120);
    });

    test('a night across midnight counts one step in all', () async {
      now = DateTime(2026, 12, 18, 22);
      tracker.start();
      await tickWith(const Duration(hours: 10));
      final before = (await day('2026-12-18')).seconds;
      final after = (await day('2026-12-19')).seconds;
      expect(before + after, UsageRepository.maxStep.inSeconds);
    });

    test('back from the background on a new day, that day decides', () async {
      await settings.setDailyLimit(kDefaultProfileId, 15);
      await usage.addTime(
        kDefaultProfileId,
        '2026-12-19',
        UsageRepository.maxStep,
      );
      await usage.addTime(
        kDefaultProfileId,
        '2026-12-19',
        UsageRepository.maxStep,
      );
      await usage.addTime(
        kDefaultProfileId,
        '2026-12-19',
        UsageRepository.maxStep,
      );
      tracker.start();
      await tickWith(const Duration(minutes: 1));
      expect(heard.last.due, isFalse);
      final binding = TestWidgetsFlutterBinding.instance;
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(binding.handleAppLifecycleStateChanged);
      now = DateTime(2026, 12, 19, 9);
      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(binding.handleAppLifecycleStateChanged);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(heard.last.due, isTrue);
    });

    test('old days are removed on start', () async {
      const second = Duration(seconds: 1);
      await usage.addTime(kDefaultProfileId, '2026-12-01', second);
      await usage.addTime(kDefaultProfileId, '2026-12-05', second);
      await usage.addTime(kDefaultProfileId, '2026-12-17', second);
      tracker.start();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final days = await (db.select(
        db.appUsage,
      )..orderBy([(t) => OrderingTerm(expression: t.day)])).get();
      expect(days.map((d) => d.day), ['2026-12-05', '2026-12-17']);
    });
  });

  group('bedtimeRedirect', () {
    const due = Bedtime(due: true);
    const insistent = Bedtime(due: true, overtime: Bedtime.grace);

    test('awake: stays, and leaves the bedtime screen', () {
      expect(bedtimeRedirect('/', Bedtime.awake), isNull);
      expect(bedtimeRedirect('/lesson/board_j1', Bedtime.awake), isNull);
      expect(bedtimeRedirect(AppRoutes.bedtime, Bedtime.awake), AppRoutes.map);
    });

    test('due: only what was under way may finish, until grace ends', () {
      for (final calm in ['/', '/minigames', '/play', '/album', '/daily']) {
        expect(bedtimeRedirect(calm, due), AppRoutes.bedtime, reason: calm);
      }
      for (final playing in [
        '/lesson/board_j1',
        '/minigames/play/cc_j1',
        '/play/wolf',
        '/daily/play',
        '/playground',
      ]) {
        expect(isPlayingPath(playing), isTrue, reason: playing);
        expect(
          bedtimeRedirect(playing, due, finishing: playing),
          isNull,
          reason: playing,
        );
        expect(
          bedtimeRedirect(playing, insistent, finishing: playing),
          AppRoutes.bedtime,
          reason: playing,
        );
      }
      // Starting something new is not finishing.
      expect(
        bedtimeRedirect(
          '/lesson/board_j2',
          due,
          finishing: '/lesson/board_j1',
        ),
        AppRoutes.bedtime,
      );
      expect(bedtimeRedirect('/lesson/board_j1', due), AppRoutes.bedtime);
    });

    test('uncounted places', () {
      for (final path in [
        AppRoutes.grownUps,
        AppRoutes.welcome,
        AppRoutes.bedtime,
      ]) {
        expect(isUncountedPath(path), isTrue, reason: path);
      }
      expect(isUncountedPath('/lesson/board_j1'), isFalse);
      expect(isUncountedPath(AppRoutes.map), isFalse);
    });

    test('grown-ups, first launch and bedtime itself are never moved', () {
      for (final path in [
        AppRoutes.grownUps,
        AppRoutes.welcome,
        AppRoutes.bedtime,
      ]) {
        expect(bedtimeRedirect(path, insistent), isNull, reason: path);
      }
    });
  });
}
