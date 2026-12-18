import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  for (final (name, missing) in [
    ('v1', ['language_code', 'animal', 'onboarded']),
    ('v1 interrupted after the first column', ['animal', 'onboarded']),
  ]) {
    test('$name → v2 keeps stars and settings', () => _migrate(missing));
  }
}

Future<void> _migrate(List<String> missing) async {
  // Build a real v1 file: today's tables without the v2 columns.
  final raw = sqlite3.openInMemory();
  addTearDown(raw.close);
  final v2 = AppDatabase(
    NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
  );
  await ProgressRepository(v2).recordCompletion(
    profileId: kDefaultProfileId,
    lessonId: 'board_t1',
    stars: 3,
  );
  await SettingsRepository(
    v2,
  ).setAgeMode(kDefaultProfileId, AgeMode.toddler);
  await v2.close();
  for (final column in missing) {
    raw.execute('ALTER TABLE profile_settings DROP COLUMN $column');
  }
  raw.execute('PRAGMA user_version = 1');

  final db = AppDatabase(
    NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
  );
  addTearDown(db.close);
  final settings = await SettingsRepository(db).load(kDefaultProfileId);
  expect(settings.ageMode, AgeMode.toddler);
  expect(settings.onboarded, isFalse);
  expect(settings.languageCode, isNull);
  final progress = await ProgressRepository(db).load(kDefaultProfileId);
  expect(progress['board_t1']!.bestStars, 3);
  await SettingsRepository(db).setLanguage(kDefaultProfileId, 'az');
  expect(
    (await SettingsRepository(db).load(kDefaultProfileId)).languageCode,
    'az',
  );
}
