import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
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
    this.languageCode,
    this.animal,
    this.onboarded = false,
    this.costumeId,
    this.boardThemeId,
    this.sounds = true,
    this.music = true,
    this.voice = true,
    this.dailyLimitMinutes,
  });

  factory StoredSettings._fromRow(ProfileSettingsRow row) => StoredSettings(
    ageMode: row.ageMode,
    subtitles: row.subtitles,
    mapGreeted: row.mapGreeted,
    languageCode: row.languageCode,
    animal: row.animal,
    onboarded: row.onboarded,
    costumeId: row.costume,
    boardThemeId: row.boardTheme,
    sounds: row.sounds,
    music: row.music,
    voice: row.voice,
    dailyLimitMinutes: row.dailyLimitMinutes,
  );

  /// Defaults before anything was saved (D-017: age mode 6–10).
  static const defaults = StoredSettings();

  final AgeMode ageMode;
  final bool subtitles;
  final bool mapGreeted;

  /// Language picked by a grown-up; `null` = follow the device.
  final String? languageCode;

  /// The animal the child picked, if any.
  final ForestAnimal? animal;

  /// The first-launch screens were finished.
  final bool onboarded;

  /// Stored costume id, `null` = none. It may name a costume that no longer
  /// exists: screens use `wornCostumeProvider` instead.
  final String? costumeId;

  /// Stored board theme id, `null` = default. It may name a theme that no
  /// longer exists: screens use `boardThemeProvider` instead.
  final String? boardThemeId;

  /// Sound effects and haptics.
  final bool sounds;

  /// Background music (stored for when music is bundled).
  final bool music;

  /// Uhu's voice; off = pictures and bubbles only (D-017).
  final bool voice;

  /// Daily screen-time limit in minutes; `null` = no limit.
  final int? dailyLimitMinutes;

  @override
  bool operator ==(Object other) =>
      other is StoredSettings &&
      other.ageMode == ageMode &&
      other.subtitles == subtitles &&
      other.mapGreeted == mapGreeted &&
      other.languageCode == languageCode &&
      other.animal == animal &&
      other.onboarded == onboarded &&
      other.costumeId == costumeId &&
      other.boardThemeId == boardThemeId &&
      other.sounds == sounds &&
      other.music == music &&
      other.voice == voice &&
      other.dailyLimitMinutes == dailyLimitMinutes;

  @override
  int get hashCode => Object.hash(
    ageMode,
    subtitles,
    mapGreeted,
    languageCode,
    animal,
    onboarded,
    costumeId,
    boardThemeId,
    sounds,
    music,
    voice,
    dailyLimitMinutes,
  );

  @override
  String toString() =>
      'StoredSettings(${ageMode.name}, subtitles: $subtitles, '
      'mapGreeted: $mapGreeted, language: $languageCode, '
      'animal: ${animal?.name}, onboarded: $onboarded, '
      'costume: $costumeId, theme: $boardThemeId, sounds: $sounds, '
      'music: $music, voice: $voice, limit: $dailyLimitMinutes)';
}

/// Daily limits a grown-up can pick, in minutes (PROJECT_BRIEF §3.6).
const List<int> dailyLimitChoices = [15, 30, 45, 60];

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
      (row) =>
          row == null ? StoredSettings.defaults : StoredSettings._fromRow(row),
    );
  }

  /// One-shot read (a plain query, no stream).
  Future<StoredSettings> load(String profileId) async {
    final row = await (_db.select(
      _db.profileSettings,
    )..where((s) => s.profileId.equals(profileId))).getSingleOrNull();
    return row == null ? StoredSettings.defaults : StoredSettings._fromRow(row);
  }

  Future<void> setAgeMode(String profileId, AgeMode mode) =>
      _upsert(profileId, ProfileSettingsCompanion(ageMode: Value(mode)));

  Future<void> setSubtitles(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(subtitles: Value(enabled)));

  Future<void> setMapGreeted(String profileId) => _upsert(
    profileId,
    const ProfileSettingsCompanion(mapGreeted: Value(true)),
  );

  /// Sets the app language (a code from `supportedAppLocales`).
  Future<void> setLanguage(String profileId, String languageCode) => _upsert(
    profileId,
    ProfileSettingsCompanion(languageCode: Value(languageCode)),
  );

  Future<void> setAnimal(String profileId, ForestAnimal animal) =>
      _upsert(profileId, ProfileSettingsCompanion(animal: Value(animal)));

  /// Marks the first-launch screens as finished (`false`: debug only).
  Future<void> setOnboarded(String profileId, {required bool done}) =>
      _upsert(profileId, ProfileSettingsCompanion(onboarded: Value(done)));

  /// Puts on the costume [costumeId]; `null` takes it off.
  Future<void> setCostume(String profileId, String? costumeId) =>
      _upsert(profileId, ProfileSettingsCompanion(costume: Value(costumeId)));

  /// Sets the board theme; `null` goes back to the default.
  Future<void> setBoardTheme(String profileId, String? themeId) =>
      _upsert(profileId, ProfileSettingsCompanion(boardTheme: Value(themeId)));

  Future<void> setSounds(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(sounds: Value(enabled)));

  Future<void> setMusic(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(music: Value(enabled)));

  Future<void> setVoice(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(voice: Value(enabled)));

  /// Sets the daily limit to one of [dailyLimitChoices]; `null` = no limit.
  Future<void> setDailyLimit(String profileId, int? minutes) {
    if (minutes != null && !dailyLimitChoices.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes', 'not a limit choice');
    }
    return _upsert(
      profileId,
      ProfileSettingsCompanion(dailyLimitMinutes: Value(minutes)),
    );
  }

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

/// Settings read once before the first frame (see `main`), so the app opens
/// in the right language and on the right screen without a flash. `null` in
/// tests or when the database could not be read: the app then opens the map.
final bootSettingsProvider = Provider<StoredSettings?>((ref) => null);
