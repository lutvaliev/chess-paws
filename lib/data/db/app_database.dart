import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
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
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId};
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
  tables: [LessonResults, ProfileSettings, DailyQuests, SeenRewards],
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
  int get schemaVersion => 3;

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
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
