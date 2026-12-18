import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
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

    test('due: calm screens go to bed, play may finish', () {
      for (final calm in ['/', '/minigames', '/play', '/album', '/daily']) {
        expect(bedtimeRedirect(calm, due), AppRoutes.bedtime, reason: calm);
      }
      for (final playing in [
        '/lesson/board_j1',
        '/minigames/play/cc_j1',
        '/play/wolf',
        '/daily/play',
      ]) {
        expect(bedtimeRedirect(playing, due), isNull, reason: playing);
        expect(
          bedtimeRedirect(playing, insistent),
          AppRoutes.bedtime,
          reason: playing,
        );
      }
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
