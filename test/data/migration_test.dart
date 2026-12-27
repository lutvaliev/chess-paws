import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _v2Columns = ['language_code', 'animal', 'onboarded'];
const _v3Columns = ['costume', 'board_theme'];
const _v4Columns = ['nickname', 'sounds', 'voice', 'daily_limit_minutes'];
const _v5Columns = ['classic_pieces'];
const _v6Columns = ['coordinates'];
const _v3Tables = ['daily_quests', 'seen_rewards'];
const _v4Tables = ['screen_time_days', 'saved_games'];

void main() {
  for (final (name, version, columns, tables) in [
    (
      'v1',
      1,
      [
        ..._v2Columns,
        ..._v3Columns,
        ..._v4Columns,
        ..._v5Columns,
        ..._v6Columns,
      ],
      [..._v3Tables, ..._v4Tables],
    ),
    (
      'v1 interrupted after the first v2 column',
      1,
      [
        'animal',
        'onboarded',
        ..._v3Columns,
        ..._v4Columns,
        ..._v5Columns,
        ..._v6Columns,
      ],
      [..._v3Tables, ..._v4Tables],
    ),
    (
      'v1 interrupted between the steps',
      1,
      [..._v3Columns, ..._v4Columns, ..._v5Columns, ..._v6Columns],
      [..._v3Tables, ..._v4Tables],
    ),
    (
      'v1 interrupted before the v4 step',
      1,
      [..._v4Columns, ..._v5Columns, ..._v6Columns],
      _v4Tables,
    ),
    (
      'v2',
      2,
      [..._v3Columns, ..._v4Columns, ..._v5Columns, ..._v6Columns],
      [..._v3Tables, ..._v4Tables],
    ),
    (
      'v2 interrupted after the first table',
      2,
      [..._v3Columns, ..._v4Columns, ..._v5Columns, ..._v6Columns],
      ['seen_rewards', ..._v4Tables],
    ),
    (
      'v2 interrupted after the first column',
      2,
      ['board_theme', ..._v4Columns, ..._v5Columns, ..._v6Columns],
      _v4Tables,
    ),
    ('v2 interrupted at the very end', 2, const <String>[], const <String>[]),
    ('v3', 3, [..._v4Columns, ..._v5Columns, ..._v6Columns], _v4Tables),
    (
      'v3 interrupted after the first table',
      3,
      [..._v4Columns, ..._v5Columns, ..._v6Columns],
      ['saved_games'],
    ),
    (
      'v3 interrupted after the first column',
      3,
      ['sounds', 'voice', 'daily_limit_minutes', ..._v5Columns, ..._v6Columns],
      const <String>[],
    ),
    ('v3 interrupted at the very end', 3, const <String>[], const <String>[]),
    ('v4', 4, [..._v5Columns, ..._v6Columns], const <String>[]),
    ('v4 interrupted before the v6 step', 4, _v6Columns, const <String>[]),
    ('v4 interrupted at the very end', 4, const <String>[], const <String>[]),
    ('v5', 5, _v6Columns, const <String>[]),
    ('v5 interrupted at the very end', 5, const <String>[], const <String>[]),
  ]) {
    test(
      '$name → v6 keeps stars and settings',
      () => _migrate(version, columns, tables),
    );
  }
}

/// Builds a real old file (today's tables without what came later), opens it
/// and checks that nothing was lost and the new parts work.
Future<void> _migrate(
  int version,
  List<String> missingColumns,
  List<String> missingTables,
) async {
  final raw = sqlite3.openInMemory();
  addTearDown(raw.close);
  AppDatabase open() =>
      AppDatabase(NativeDatabase.opened(raw, closeUnderlyingOnClose: false));

  final old = open();
  await ProgressRepository(old).recordCompletion(
    profileId: kDefaultProfileId,
    lessonId: 'board_t1',
    stars: 3,
  );
  final before = SettingsRepository(old);
  await before.setAgeMode(kDefaultProfileId, AgeMode.toddler);
  await before.setLanguage(kDefaultProfileId, 'az');
  await before.setOnboarded(kDefaultProfileId, done: true);
  await old.close();
  for (final column in missingColumns) {
    raw.execute('ALTER TABLE profile_settings DROP COLUMN $column');
  }
  for (final table in missingTables) {
    raw.execute('DROP TABLE $table');
  }
  raw.execute('PRAGMA user_version = $version');

  final db = open();
  addTearDown(db.close);
  final repo = SettingsRepository(db);
  final settings = await repo.load(kDefaultProfileId);
  expect(settings.ageMode, AgeMode.toddler);
  expect(
    settings.languageCode,
    missingColumns.contains('language_code') ? isNull : 'az',
  );
  expect(settings.onboarded, !missingColumns.contains('onboarded'));
  expect(settings.costumeId, isNull);
  expect(settings.boardThemeId, isNull);
  expect(settings.nickname, isNull);
  expect(settings.sounds, isTrue);
  expect(settings.voice, isTrue);
  expect(settings.dailyLimitMinutes, isNull);
  expect(settings.pieces, PieceSet.animals);
  expect(settings.coordinates, isTrue);
  final progress = await ProgressRepository(db).load(kDefaultProfileId);
  expect(progress['board_t1']!.bestStars, 3);
  expect(raw.select('PRAGMA user_version').single.values.single, 6);

  await repo.setLanguage(kDefaultProfileId, 'ru');
  await repo.setCostume(kDefaultProfileId, 'scarf');
  await repo.setBoardTheme(kDefaultProfileId, 'winter');
  await repo.setNickname(kDefaultProfileId, 'Nika');
  await repo.setSounds(kDefaultProfileId, enabled: false);
  await repo.setVoice(kDefaultProfileId, enabled: false);
  await repo.setDailyLimit(kDefaultProfileId, 30);
  await repo.setPieces(kDefaultProfileId, PieceSet.classic);
  await repo.setCoordinates(kDefaultProfileId, enabled: false);
  final changed = await repo.load(kDefaultProfileId);
  expect(changed.languageCode, 'ru');
  expect(changed.costumeId, 'scarf');
  expect(changed.boardThemeId, 'winter');
  expect(changed.nickname, 'Nika');
  expect(changed.sounds, isFalse);
  expect(changed.voice, isFalse);
  expect(changed.dailyLimitMinutes, 30);
  expect(changed.pieces, PieceSet.classic);
  expect(changed.coordinates, isFalse);
  expect(await db.select(db.dailyQuests).get(), isEmpty);
  expect(await db.select(db.seenRewards).get(), isEmpty);
  expect(await db.select(db.savedGames).get(), isEmpty);
  expect(
    await ScreenTimeRepository(
      db,
    ).addSeconds(kDefaultProfileId, '2026-12-18', 5),
    const DayUsage(day: '2026-12-18', secondsUsed: 5),
  );
}
