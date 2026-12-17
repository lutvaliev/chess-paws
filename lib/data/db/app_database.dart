import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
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
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {profileId};
}

/// The app's local database (Drift on SQLite, D-001). Offline only.
@DriftDatabase(tables: [LessonResults, ProfileSettings])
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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Add one block per version, e.g.
      // if (from < 2) await m.addColumn(lessonResults, lessonResults.x);
      // Never drop progress: children's stars must survive updates.
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
