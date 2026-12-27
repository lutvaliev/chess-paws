import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  var clock = DateTime.utc(2026, 12);

  setUp(() {
    db = AppDatabase.inMemory();
    clock = DateTime.utc(2026, 12);
  });
  tearDown(() => db.close());

  group('ProgressRepository', () {
    ProgressRepository repo() => ProgressRepository(db, now: () => clock);

    test(
      'records completions, keeps the best stars, counts attempts',
      () async {
        final r = repo();
        expect(await r.load(kDefaultProfileId), isEmpty);
        await r.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: 'board_t1',
          stars: 2,
        );
        clock = clock.add(const Duration(days: 1));
        await r.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: 'board_t1',
          stars: 1,
        );
        final p = (await r.load(kDefaultProfileId))['board_t1']!;
        expect(p.bestStars, 2, reason: 'best kept on a worse replay');
        expect(p.attempts, 2);
        expect(p.completedAt.isAtSameMomentAs(clock), isTrue);
        await r.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: 'board_t1',
          stars: 3,
        );
        expect((await r.load(kDefaultProfileId))['board_t1']!.bestStars, 3);
      },
    );

    test('stars are clamped to 1–3 (never 0)', () async {
      final r = repo();
      await r.recordCompletion(profileId: 'p', lessonId: 'a', stars: 0);
      await r.recordCompletion(profileId: 'p', lessonId: 'b', stars: 9);
      final all = await r.load('p');
      expect(all['a']!.bestStars, 1);
      expect(all['b']!.bestStars, 3);
    });

    test('rows are keyed by profile', () async {
      final r = repo();
      await r.recordCompletion(profileId: 'p1', lessonId: 'x', stars: 3);
      expect(await r.load('p2'), isEmpty);
    });

    test('watch emits changes; reset and completeAll (debug)', () async {
      final r = repo();
      final seen = <int>[];
      final sub = r.watch('p').listen((m) => seen.add(m.length));
      await r.completeAll('p', ['a', 'b', 'c']);
      await pumpEventQueue();
      await r.reset('p');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, contains(3));
      expect(seen.last, 0);
    });

    test('the bestStars CHECK rejects invalid rows', () async {
      expect(
        () => db
            .into(db.lessonResults)
            .insert(
              LessonResultsCompanion.insert(
                profileId: 'p',
                lessonId: 'x',
                bestStars: 0,
                completedAt: clock,
                updatedAt: clock,
              ),
            ),
        throwsA(anything),
      );
    });
  });

  group('SettingsRepository', () {
    test('defaults: junior, subtitles on, not greeted (D-017)', () async {
      final s = await SettingsRepository(db).load(kDefaultProfileId);
      expect(s, StoredSettings.defaults);
      expect(s.ageMode, AgeMode.junior);
      expect(s.subtitles, isTrue);
      expect(s.mapGreeted, isFalse);
    });

    test('changes persist independently', () async {
      final r = SettingsRepository(db, now: () => clock);
      await r.setAgeMode(kDefaultProfileId, AgeMode.toddler);
      await r.setSubtitles(kDefaultProfileId, enabled: false);
      await r.setMapGreeted(kDefaultProfileId);
      await r.setAgeMode(kDefaultProfileId, AgeMode.toddler);
      expect(
        await r.load(kDefaultProfileId),
        const StoredSettings(
          ageMode: AgeMode.toddler,
          subtitles: false,
          mapGreeted: true,
        ),
      );
      final row = await db.select(db.profileSettings).getSingle();
      expect(row.updatedAt.isAtSameMomentAs(clock), isTrue);
    });

    test('costume, board theme and pieces are set and cleared', () async {
      final r = SettingsRepository(db);
      await r.setAgeMode(kDefaultProfileId, AgeMode.toddler);
      await r.setCostume(kDefaultProfileId, 'scarf');
      await r.setBoardTheme(kDefaultProfileId, 'winter');
      await r.setPieces(kDefaultProfileId, PieceSet.classic);
      expect(
        await r.load(kDefaultProfileId),
        const StoredSettings(
          ageMode: AgeMode.toddler,
          costumeId: 'scarf',
          boardThemeId: 'winter',
          pieces: PieceSet.classic,
        ),
      );
      await r.setPieces(kDefaultProfileId, PieceSet.animals);
      await r.setCostume(kDefaultProfileId, null);
      await r.setBoardTheme(kDefaultProfileId, null);
      expect(
        await r.load(kDefaultProfileId),
        const StoredSettings(ageMode: AgeMode.toddler),
      );
    });
  });

  test('board letters are on until switched off, per profile', () async {
    final r = SettingsRepository(db);
    expect((await r.load(kDefaultProfileId)).coordinates, isTrue);
    await r.setCoordinates(kDefaultProfileId, enabled: false);
    expect(
      await r.load(kDefaultProfileId),
      const StoredSettings(coordinates: false),
    );
    expect((await r.load('another')).coordinates, isTrue);
    await r.setCoordinates(kDefaultProfileId, enabled: true);
    expect(await r.load(kDefaultProfileId), StoredSettings.defaults);
  });

  test('schema version 6 with a migration strategy', () async {
    expect(db.schemaVersion, 6);
    expect(db.migration, isA<MigrationStrategy>());
    // Opening runs onCreate + beforeOpen.
    expect(await db.select(db.lessonResults).get(), isEmpty);
  });
}
