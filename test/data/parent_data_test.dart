import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/profile_repository.dart';
import 'package:chess_paws/data/progress/progress_report.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  group('ProfileRepository', () {
    test('empty until set; name is cleaned and cut', () async {
      final repo = ProfileRepository(db);
      expect(await repo.load(kDefaultProfileId), ChildProfile.empty);
      await repo.setName(kDefaultProfileId, '  Ay   sel  ');
      expect((await repo.load(kDefaultProfileId)).name, 'Ay sel');
      await repo.setName(kDefaultProfileId, 'A' * 40);
      expect(
        (await repo.load(kDefaultProfileId)).name,
        hasLength(ChildProfile.maxNameLength),
      );
      await repo.setName(kDefaultProfileId, '   ');
      expect((await repo.load(kDefaultProfileId)).name, isNull);
    });

    test('a long name is cut on whole characters', () {
      final name = '${'a' * 19}👩‍👧';
      expect(cleanName(name), name);
      expect(cleanName('${'a' * 20}👩‍👧'), 'a' * 20);
    });

    test('age is 3–10 or nothing; name and age are kept apart', () async {
      final repo = ProfileRepository(db);
      await repo.setName(kDefaultProfileId, 'Aysel');
      await repo.setAge(kDefaultProfileId, 7);
      expect(
        await repo.load(kDefaultProfileId),
        const ChildProfile(name: 'Aysel', age: 7),
      );
      expect(() => repo.setAge(kDefaultProfileId, 2), throwsArgumentError);
      expect(() => repo.setAge(kDefaultProfileId, 11), throwsArgumentError);
      await repo.setAge(kDefaultProfileId, null);
      expect(
        await repo.load(kDefaultProfileId),
        const ChildProfile(name: 'Aysel'),
      );
    });

    test('an age brings its age mode along', () async {
      final repo = ProfileRepository(db);
      final settings = SettingsRepository(db);
      expect(AgeMode.forAge(3), AgeMode.toddler);
      expect(AgeMode.forAge(5), AgeMode.toddler);
      expect(AgeMode.forAge(6), AgeMode.junior);
      expect(AgeMode.forAge(10), AgeMode.junior);
      await repo.setAgeAndMode(kDefaultProfileId, 4);
      expect((await repo.load(kDefaultProfileId)).age, 4);
      expect((await settings.load(kDefaultProfileId)).ageMode, AgeMode.toddler);
      await repo.setAgeAndMode(kDefaultProfileId, 8);
      expect((await settings.load(kDefaultProfileId)).ageMode, AgeMode.junior);
      await expectLater(
        repo.setAgeAndMode(kDefaultProfileId, 2),
        throwsArgumentError,
      );
      expect((await repo.load(kDefaultProfileId)).age, 8);
      expect((await settings.load(kDefaultProfileId)).ageMode, AgeMode.junior);
    });

    test('profiles are separate by profileId', () async {
      final repo = ProfileRepository(db);
      await repo.setName(kDefaultProfileId, 'Aysel');
      await repo.setName('other', 'Murad');
      expect((await repo.load(kDefaultProfileId)).name, 'Aysel');
      expect((await repo.load('other')).name, 'Murad');
    });

    test('toString never shows the name', () {
      expect(
        const ChildProfile(name: 'Aysel', age: 5).toString(),
        isNot(contains('Aysel')),
      );
    });
  });

  group('SettingsRepository (v4)', () {
    test('sounds, music, voice and the daily limit', () async {
      final repo = SettingsRepository(db);
      expect(await repo.load(kDefaultProfileId), StoredSettings.defaults);
      await repo.setSounds(kDefaultProfileId, enabled: false);
      await repo.setMusic(kDefaultProfileId, enabled: false);
      await repo.setVoice(kDefaultProfileId, enabled: false);
      await repo.setDailyLimit(kDefaultProfileId, 45);
      final s = await repo.load(kDefaultProfileId);
      expect([s.sounds, s.music, s.voice], [false, false, false]);
      expect(s.dailyLimitMinutes, 45);
      await repo.setDailyLimit(kDefaultProfileId, null);
      expect((await repo.load(kDefaultProfileId)).dailyLimitMinutes, isNull);
      expect(
        () => repo.setDailyLimit(kDefaultProfileId, 20),
        throwsArgumentError,
      );
    });
  });

  group('UsageRepository', () {
    test('adds time per day, caps one step, keeps extra minutes', () async {
      final repo = UsageRepository(db);
      await repo.addTime(
        kDefaultProfileId,
        '2026-12-18',
        const Duration(seconds: 20),
      );
      await repo.addTime(
        kDefaultProfileId,
        '2026-12-18',
        const Duration(hours: 3),
      );
      await repo.addTime(kDefaultProfileId, '2026-12-18', Duration.zero);
      await repo.addExtraMinutes(kDefaultProfileId, '2026-12-18', 15);
      final day = await repo.watchDay(kDefaultProfileId, '2026-12-18').first;
      expect(
        day,
        DayUsage(
          day: '2026-12-18',
          seconds: 20 + UsageRepository.maxStep.inSeconds,
          extraMinutes: 15,
        ),
      );
      expect(
        await repo.watchDay(kDefaultProfileId, '2026-12-17').first,
        const DayUsage(day: '2026-12-17'),
      );
    });

    test('the last seven days, oldest first, across a month end', () async {
      final repo = UsageRepository(db);
      await repo.addTime(
        kDefaultProfileId,
        '2026-11-28',
        const Duration(minutes: 1),
      );
      await repo.addTime(
        kDefaultProfileId,
        '2026-11-27',
        const Duration(minutes: 1),
      );
      await repo.addTime(
        kDefaultProfileId,
        '2026-12-02',
        const Duration(minutes: 2),
      );
      await repo.addTime('other', '2026-12-02', const Duration(minutes: 4));
      final week = await repo
          .watchRecent(kDefaultProfileId, '2026-12-03')
          .first;
      expect(week.map((d) => d.day), [
        '2026-11-27',
        '2026-11-28',
        '2026-11-29',
        '2026-11-30',
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
      ]);
      expect(week.map((d) => d.seconds), [60, 60, 0, 0, 0, 120, 0]);
    });
  });

  group('evaluateBedtime', () {
    DayUsage used(int minutes, {int extra = 0}) =>
        DayUsage(day: 'd', seconds: minutes * 60, extraMinutes: extra);

    test('no limit is never bedtime', () {
      expect(
        evaluateBedtime(limitMinutes: null, today: used(600)),
        Bedtime.awake,
      );
    });

    test('due at the limit, insistent after the grace time', () {
      expect(evaluateBedtime(limitMinutes: 15, today: used(14)).due, isFalse);
      final atLimit = evaluateBedtime(limitMinutes: 15, today: used(15));
      expect(atLimit.due, isTrue);
      expect(atLimit.insistent, isFalse);
      final late = evaluateBedtime(limitMinutes: 15, today: used(20));
      expect(late.overtime, Bedtime.grace);
      expect(late.insistent, isTrue);
    });

    test('extra minutes move the limit for that day', () {
      expect(
        evaluateBedtime(limitMinutes: 15, today: used(20, extra: 15)).due,
        isFalse,
      );
    });
  });

  group('eraseEverything', () {
    test('leaves every table empty and deletes securely', () async {
      await ProgressRepository(db).recordCompletion(
        profileId: kDefaultProfileId,
        lessonId: 'board_t1',
        stars: 2,
      );
      final settings = SettingsRepository(db);
      await settings.setAnimal(kDefaultProfileId, ForestAnimal.values.first);
      await settings.setOnboarded(kDefaultProfileId, done: true);
      await ProfileRepository(db).setName(kDefaultProfileId, 'Aysel');
      await UsageRepository(db).addTime(
        kDefaultProfileId,
        '2026-12-18',
        const Duration(minutes: 1),
      );
      await db
          .into(db.dailyQuests)
          .insert(
            DailyQuestsCompanion.insert(
              profileId: kDefaultProfileId,
              day: '2026-12-18',
              levelId: 'd1',
              updatedAt: DateTime(2026),
            ),
          );
      await db
          .into(db.seenRewards)
          .insert(
            SeenRewardsCompanion.insert(
              profileId: kDefaultProfileId,
              rewardId: 'sticker:x',
              updatedAt: DateTime(2026),
            ),
          );
      expect(db.allTables, hasLength(6));
      for (final table in db.allTables) {
        expect(
          await db.select(table).get(),
          isNotEmpty,
          reason: table.actualTableName,
        );
      }

      await db.eraseEverything();

      for (final table in db.allTables) {
        expect(
          await db.select(table).get(),
          isEmpty,
          reason: table.actualTableName,
        );
      }
      final secure = await db.customSelect('PRAGMA secure_delete').getSingle();
      expect(secure.data.values.single, 1);
      expect(await settings.load(kDefaultProfileId), StoredSettings.defaults);
    });
  });

  group('buildProgressReport', () {
    final chapters = ChapterCatalog([
      for (final (id, order) in [('board', 1), ('bunny', 2)])
        Chapter(
          id: id,
          order: order,
          ageModes: const {AgeMode.junior, AgeMode.toddler},
          titleVoiceKey: 'uhu.map.chapter.$id',
          icon: 'chapter.$id',
          tier: ContentTier.free,
          unlock: UnlockRule.previousLesson,
          lessons: {
            AgeMode.junior: ['${id}_j1', '${id}_j2'],
            AgeMode.toddler: ['${id}_t1'],
          },
        ),
    ]);
    final games = MinigameCatalog([
      const MinigameInfo(
        id: 'collect_carrots',
        type: MinigameType.collectCarrots,
        ageModes: {AgeMode.junior},
        tier: ContentTier.free,
        titleVoiceKey: 'uhu.minigame.collect_carrots.name',
        icon: 'game.carrots',
        levels: {
          AgeMode.junior: ['cc_j1', 'cc_j2', 'cc_j3'],
        },
      ),
    ]);
    LessonProgress result(String id, int stars) => LessonProgress(
      lessonId: id,
      bestStars: stars,
      completedAt: DateTime(2026),
      attempts: 1,
    );

    test('counts done items and single-star topics per mode', () {
      final report = buildProgressReport(
        chapters: chapters,
        games: games,
        mode: AgeMode.junior,
        results: {
          'board_j1': result('board_j1', 3),
          'board_j2': result('board_j2', 1),
          'bunny_j1': result('bunny_j1', 2),
          'cc_j1': result('cc_j1', 1),
          'cc_j2': result('cc_j2', 1),
          'board_t1': result('board_t1', 1),
          'play_wolf': result('play_wolf', 1),
        },
      );
      expect(report.lessonsDone, 3);
      expect(report.lessonsTotal, 4);
      expect(report.levelsDone, 2);
      expect(report.levelsTotal, 3);
      expect(report.weakTopics.map((t) => t.id), ['collect_carrots', 'board']);
      expect(report.chapters.last.isWeak, isFalse);
    });

    test('toddler mode sees only its own lessons and no junior games', () {
      final report = buildProgressReport(
        chapters: chapters,
        games: games,
        mode: AgeMode.toddler,
        results: {'board_j2': result('board_j2', 1)},
      );
      expect(report.lessonsTotal, 2);
      expect(report.lessonsDone, 0);
      expect(report.games, isEmpty);
      expect(report.weakTopics, isEmpty);
    });
  });
}
