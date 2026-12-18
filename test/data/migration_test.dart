import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _v2Columns = ['language_code', 'animal', 'onboarded'];
const _v3Columns = ['costume', 'board_theme'];
const _v3Tables = ['daily_quests', 'seen_rewards'];

void main() {
  for (final (name, version, columns, tables) in [
    ('v1', 1, [..._v2Columns, ..._v3Columns], _v3Tables),
    (
      'v1 interrupted after the first v2 column',
      1,
      ['animal', 'onboarded', ..._v3Columns],
      _v3Tables,
    ),
    ('v1 interrupted between the steps', 1, _v3Columns, _v3Tables),
    ('v2', 2, _v3Columns, _v3Tables),
    ('v2 interrupted after the first table', 2, _v3Columns, ['seen_rewards']),
    (
      'v2 interrupted after the first column',
      2,
      ['board_theme'],
      const <String>[],
    ),
    ('v2 interrupted at the very end', 2, const <String>[], const <String>[]),
  ]) {
    test(
      '$name → v3 keeps stars and settings',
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
  final progress = await ProgressRepository(db).load(kDefaultProfileId);
  expect(progress['board_t1']!.bestStars, 3);
  expect(raw.select('PRAGMA user_version').single.values.single, 3);

  await repo.setLanguage(kDefaultProfileId, 'ru');
  await repo.setCostume(kDefaultProfileId, 'scarf');
  await repo.setBoardTheme(kDefaultProfileId, 'winter');
  final changed = await repo.load(kDefaultProfileId);
  expect(changed.languageCode, 'ru');
  expect(changed.costumeId, 'scarf');
  expect(changed.boardThemeId, 'winter');
  expect(await db.select(db.dailyQuests).get(), isEmpty);
  expect(await db.select(db.seenRewards).get(), isEmpty);
}
