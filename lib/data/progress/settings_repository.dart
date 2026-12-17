import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stored settings of one profile.
@immutable
class StoredSettings {
  const StoredSettings({
    this.ageMode = AgeMode.junior,
    this.subtitles = true,
    this.mapGreeted = false,
  });

  /// Defaults before anything was saved (D-017: age mode 6–10).
  static const defaults = StoredSettings();

  final AgeMode ageMode;
  final bool subtitles;
  final bool mapGreeted;

  @override
  bool operator ==(Object other) =>
      other is StoredSettings &&
      other.ageMode == ageMode &&
      other.subtitles == subtitles &&
      other.mapGreeted == mapGreeted;

  @override
  int get hashCode => Object.hash(ageMode, subtitles, mapGreeted);

  @override
  String toString() =>
      'StoredSettings(${ageMode.name}, subtitles: $subtitles, '
      'mapGreeted: $mapGreeted)';
}

/// Per-profile settings (age mode, subtitles, first map greeting).
class SettingsRepository {
  SettingsRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Settings of [profileId] ([StoredSettings.defaults] until saved).
  Stream<StoredSettings> watch(String profileId) {
    final query = _db.select(_db.profileSettings)
      ..where((s) => s.profileId.equals(profileId));
    return query.watchSingleOrNull().map(
      (row) => row == null
          ? StoredSettings.defaults
          : StoredSettings(
              ageMode: row.ageMode,
              subtitles: row.subtitles,
              mapGreeted: row.mapGreeted,
            ),
    );
  }

  /// One-shot read (a plain query, no stream).
  Future<StoredSettings> load(String profileId) async {
    final row = await (_db.select(
      _db.profileSettings,
    )..where((s) => s.profileId.equals(profileId))).getSingleOrNull();
    return row == null
        ? StoredSettings.defaults
        : StoredSettings(
            ageMode: row.ageMode,
            subtitles: row.subtitles,
            mapGreeted: row.mapGreeted,
          );
  }

  Future<void> setAgeMode(String profileId, AgeMode mode) =>
      _upsert(profileId, ProfileSettingsCompanion(ageMode: Value(mode)));

  Future<void> setSubtitles(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(subtitles: Value(enabled)));

  Future<void> setMapGreeted(String profileId) => _upsert(
    profileId,
    const ProfileSettingsCompanion(mapGreeted: Value(true)),
  );

  Future<void> _upsert(String profileId, ProfileSettingsCompanion change) {
    final row = change.copyWith(
      profileId: Value(profileId),
      updatedAt: Value(_now()),
    );
    return _db
        .into(_db.profileSettings)
        .insert(
          row,
          onConflict: DoUpdate(
            (_) => row,
            target: [_db.profileSettings.profileId],
          ),
        );
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(appDatabaseProvider)),
);

/// Settings of the default profile.
final storedSettingsProvider = StreamProvider<StoredSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(kDefaultProfileId),
);
