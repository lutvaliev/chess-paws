import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/data/db/write_seal.dart';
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

  /// Games show real chess pieces instead of the animals (since v5, D-036).
  BoolColumn get classicPieces =>
      boolean().withDefault(const Constant(false))();

  /// Letters and numbers on the board edge, 6–10 (since v6, D-037).
  BoolColumn get coordinates => boolean().withDefault(const Constant(true))();

  /// The child's nickname; null = none (since v4, D-027). Shown only: never
  /// logged, never spoken.
  TextColumn get nickname => text().nullable()();

  /// Sound effects and haptics (since v4).
  BoolColumn get sounds => boolean().withDefault(const Constant(true))();

  /// Uhu's voice; ignored in the 3-5 mode (since v4).
  BoolColumn get voice => boolean().withDefault(const Constant(true))();

  /// Daily screen-time limit; null = off (since v4).
  IntColumn get dailyLimitMinutes => integer().nullable()();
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

/// Time in the app per local calendar day (D-027, since v4).
@DataClassName('ScreenTimeDayRow')
class ScreenTimeDays extends Table {
  TextColumn get profileId => text()();

  /// Local calendar day, `YYYY-MM-DD`.
  TextColumn get day => text()();
  IntColumn get secondsUsed => integer().withDefault(const Constant(0))();

  /// Minutes a grown-up added to the limit for this day.
  IntColumn get extraMinutes => integer().withDefault(const Constant(0))();

  /// A grown-up lifted the limit for this day.
  BoolColumn get limitLifted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, day};
}

/// Interrupted games against the computer, one per opponent (since v4).
@DataClassName('SavedGameRow')
class SavedGames extends Table {
  TextColumn get profileId => text()();
  TextColumn get opponentId => text()();

  /// UCI moves from the initial position, separated by spaces. The child is
  /// always White.
  TextColumn get moves => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, opponentId};
}

/// The app's local database (Drift on SQLite, D-001). Offline only.
@DriftDatabase(
  tables: [
    LessonResults,
    ProfileSettings,
    DailyQuests,
    SeenRewards,
    ScreenTimeDays,
    SavedGames,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : this._(e, WriteSeal());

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

  AppDatabase._(QueryExecutor e, this._seal) : super(e.interceptWith(_seal));

  final WriteSeal _seal;

  /// Bump together with a new step in [migration].
  @override
  int get schemaVersion => 6;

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
        await m.createTable(screenTimeDays);
        await m.createTable(savedGames);
        await _addMissingSettingsColumns(m, [
          profileSettings.nickname,
          profileSettings.sounds,
          profileSettings.voice,
          profileSettings.dailyLimitMinutes,
        ]);
      }
      if (from < 5) {
        await _addMissingSettingsColumns(m, [profileSettings.classicPieces]);
      }
      if (from < 6) {
        await _addMissingSettingsColumns(m, [profileSettings.coordinates]);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Changed or deleted values are overwritten in the file, so an old
      // nickname does not stay behind in free space.
      await customStatement('PRAGMA secure_delete = ON');
    },
  );

  /// Deletes every row of every table and leaves nothing recoverable in the
  /// database file or its journals (D-027).
  ///
  /// From the call on, every other write is refused. After success that is
  /// final, so nothing still running can store old data again: close this
  /// database and open a new one. After a failure the database can be used
  /// again and the call repeated.
  ///
  /// Throws a [DataEraseException], which never contains stored values.
  Future<void> eraseAllData() async {
    try {
      await _seal.seal();
      await _seal.bypass(() async {
        // Asks the file itself, so no table can be forgotten.
        final tables = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          r"AND name NOT LIKE 'sqlite\_%' ESCAPE '\'",
        ).map((r) => r.read<String>('name')).get();
        await transaction(() async {
          for (final table in tables) {
            await customStatement('DELETE FROM "$table"');
          }
        });
        // Rebuilds the file without the free pages of earlier versions.
        await customStatement('VACUUM');
        final checkpoint = await customSelect(
          'PRAGMA wal_checkpoint(TRUNCATE)',
        ).getSingle();
        if (checkpoint.data.values.first != 0) {
          throw StateError('The write-ahead log is busy');
        }
      });
    } on Object catch (e, stack) {
      _seal.unseal();
      // The rows may be gone already: screens must show what is there.
      markTablesUpdated(allTables);
      Error.throwWithStackTrace(DataEraseException(e.runtimeType), stack);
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
