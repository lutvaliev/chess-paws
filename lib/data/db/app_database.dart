import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Best result per lesson and profile (D-001, D-017).
///
/// Every progress row is keyed by `profileId` and carries `updatedAt` so a
/// later cloud sync (D-002) can merge rows.
@DataClassName('LessonResultRow')
class LessonResults extends Table {
  TextColumn get profileId => text()();
  TextColumn get lessonId => text()();

  /// Best stars ever earned, 1–3 (never 0, never decreases).
  // Drift's documented way to add a CHECK on the column itself.
  // ignore: recursive_getters
  IntColumn get bestStars => integer().check(bestStars.isBetweenValues(1, 3))();

  /// When the lesson was last completed.
  DateTimeColumn get completedAt => dateTime()();

  /// How many times the lesson was completed (half-done lessons are never
  /// saved, lesson.md §2).
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, lessonId};
}

/// Per-profile settings.
@DataClassName('ProfileSettingsRow')
class ProfileSettings extends Table {
  TextColumn get profileId => text()();

  /// Default 6–10 (D-017).
  TextColumn get ageMode =>
      textEnum<AgeMode>().withDefault(Constant(AgeMode.junior.name))();

  /// Junior subtitles under Uhu (default on, lesson.md §3.2).
  BoolColumn get subtitles => boolean().withDefault(const Constant(true))();

  /// The first map greeting was played (map.md §6, `mapGreeted`).
  BoolColumn get mapGreeted => boolean().withDefault(const Constant(false))();

  /// App language (`az`, `ru`, `en`); null = follow the device (since v2).
  TextColumn get languageCode => text().nullable()();

  /// The animal the child picked (since v2).
  TextColumn get animal => textEnum<ForestAnimal>().nullable()();

  /// The first-launch screens were finished (since v2).
  BoolColumn get onboarded => boolean().withDefault(const Constant(false))();

  /// Id of the worn costume; null = none (since v3).
  TextColumn get costume => text().nullable()();

  /// Id of the board theme; null = the default one (since v3).
  TextColumn get boardTheme => text().nullable()();

  /// Sound effects and haptics (since v4).
  BoolColumn get sounds => boolean().withDefault(const Constant(true))();

  /// Background music (since v4; no music is bundled yet).
  BoolColumn get music => boolean().withDefault(const Constant(true))();

  /// Uhu's voice; off = the no-voice path of D-017 (since v4).
  BoolColumn get voice => boolean().withDefault(const Constant(true))();

  /// Daily screen-time limit in minutes; null = no limit (since v4).
  IntColumn get dailyLimitMinutes => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId};
}

/// The child behind a profile (D-027, since v4). The name never leaves the
/// device: no network, no logs, never spoken.
@DataClassName('ProfileRow')
class Profiles extends Table {
  TextColumn get profileId => text()();

  /// Name or nickname typed by a grown-up; null = not given.
  TextColumn get name => text().nullable()();

  /// Age in years, 3–10; null = not given.
  // Drift's documented way to add a CHECK on the column itself.
  // ignore: recursive_getters
  IntColumn get age => integer().nullable().check(age.isBetweenValues(3, 10))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId};
}

/// Time spent in the app per local calendar day (D-027, since v4).
@DataClassName('AppUsageRow')
class AppUsage extends Table {
  TextColumn get profileId => text()();

  /// Local calendar day, `YYYY-MM-DD`.
  TextColumn get day => text()();

  /// Seconds the app was in the foreground on that day.
  IntColumn get seconds => integer().withDefault(const Constant(0))();

  /// Minutes a grown-up added to that day's limit.
  IntColumn get extraMinutes => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, day};
}

/// The daily quest of each calendar day (D-026, since v3).
@DataClassName('DailyQuestRow')
class DailyQuests extends Table {
  TextColumn get profileId => text()();

  /// Local calendar day, `YYYY-MM-DD`.
  TextColumn get day => text()();
  TextColumn get levelId => text()();

  /// First completion on that day; null = not completed.
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, day};
}

/// Rewards the child has already looked at (D-026, since v3). Earning is
/// computed, only the "new" mark is stored.
@DataClassName('SeenRewardRow')
class SeenRewards extends Table {
  TextColumn get profileId => text()();

  /// `Reward.key`, e.g. `sticker:beaver`.
  TextColumn get rewardId => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, rewardId};
}

/// The app's local database (Drift on SQLite, D-001). Offline only.
@DriftDatabase(
  tables: [
    LessonResults,
    ProfileSettings,
    DailyQuests,
    SeenRewards,
    Profiles,
    AppUsage,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// In-memory database for tests.
  factory AppDatabase.inMemory() => AppDatabase(NativeDatabase.memory());

  /// The on-device database file (`chess_paws.sqlite` in the app support
  /// directory; not backed up to any server by us).
  factory AppDatabase.onDevice() => AppDatabase(
    LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File('${dir.path}/chess_paws.sqlite'),
      );
    }),
  );

  /// Bump together with a new step in [migration].
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Add one block per version.
      // Never drop progress: children's stars must survive updates.
      // The version number is written only after this returns. If the app is
      // killed in between, the steps run again: each must be repeatable.
      if (from < 2) {
        await _addMissingSettingsColumns(m, [
          profileSettings.languageCode,
          profileSettings.animal,
          profileSettings.onboarded,
        ]);
      }
      if (from < 3) {
        // createTable is CREATE TABLE IF NOT EXISTS.
        await m.createTable(dailyQuests);
        await m.createTable(seenRewards);
        await _addMissingSettingsColumns(m, [
          profileSettings.costume,
          profileSettings.boardTheme,
        ]);
      }
      if (from < 4) {
        await m.createTable(profiles);
        await m.createTable(appUsage);
        await _addMissingSettingsColumns(m, [
          profileSettings.sounds,
          profileSettings.music,
          profileSettings.voice,
          profileSettings.dailyLimitMinutes,
        ]);
        // Every existing profile gets its (empty) profile row.
        await customStatement(
          'INSERT OR IGNORE INTO profiles (profile_id, created_at, updated_at) '
          'SELECT profile_id, updated_at, updated_at FROM profile_settings',
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Deleted rows are overwritten with zeros, not just unlinked (D-027).
      await customStatement('PRAGMA secure_delete = ON');
    },
  );

  /// "Delete all data" (D-026, D-027): empties every table in one
  /// transaction, then rebuilds the file to shrink it. `secure_delete` has
  /// already overwritten the deleted rows, so a failed `VACUUM` (it needs
  /// free disk space) loses nothing. Callers stop everything that writes
  /// first.
  Future<void> eraseEverything() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
    try {
      await customStatement('VACUUM');
    } on Object catch (e) {
      // Only the type: database errors can quote stored values (D-026).
      debugPrint('Erase: VACUUM failed: ${e.runtimeType}');
    }
  }

  Future<void> _addMissingSettingsColumns(
    Migrator m,
    List<GeneratedColumn<Object>> columns,
  ) async {
    final rows = await customSelect(
      'PRAGMA table_info(profile_settings)',
    ).get();
    final existing = {for (final r in rows) r.read<String>('name')};
    await transaction(() async {
      for (final column in columns) {
        if (!existing.contains(column.name)) {
          await m.addColumn(profileSettings, column);
        }
      }
    });
  }
}
