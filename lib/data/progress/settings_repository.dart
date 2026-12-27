import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Minutes a grown-up can choose as the daily limit (D-027).
const dailyLimitChoices = [15, 30, 45, 60];

/// Longest nickname, in characters as people count them.
const maxNicknameLength = 12;

// Letters of every alphabet with their marks, space, hyphen, apostrophes
// (docs/ux/parent_zone.md §5.2).
//
// Marks count only on a letter. Whatever else goes takes its own marks with
// it, and the signs that only choose the look of an emoji or draw a key
// around a digit always go.
final _notInNickname = RegExp(
  r"[^\p{L}\p{M} \-'’]\p{M}*"
  r'|[\u{FE00}-\u{FE0F}\u{E0100}-\u{E01EF}\u{20D0}-\u{20FF}]'
  r"|(?<=^|[ \-'’])\p{M}+",
  unicode: true,
);
final _letter = RegExp(r'\p{L}', unicode: true);

/// What may stay in the nickname field while typing: allowed characters
/// only, at most [maxNicknameLength] of them. Spaces are not tidied yet.
String filterNicknameInput(String input) => input
    .replaceAll(RegExp(r'\s'), ' ')
    .replaceAll(_notInNickname, '')
    .characters
    .take(maxNicknameLength)
    .toString();

/// The nickname as it is stored; `null` if it has no letter.
String? normalizeNickname(String? input) {
  if (input == null) return null;
  final clean = filterNicknameInput(
    input
        .replaceAll(RegExp(r'\s'), ' ')
        .replaceAll(_notInNickname, '')
        .replaceAll(RegExp(' +'), ' ')
        .trim(),
  ).trimRight();
  return _letter.hasMatch(clean) ? clean : null;
}

/// Saving a setting failed. Holds only the type of the cause: the text of a
/// database error can contain the value.
class SettingsSaveException implements Exception {
  const SettingsSaveException(this.cause);

  final Type cause;

  @override
  String toString() => 'SettingsSaveException($cause)';
}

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
    this.pieces = PieceSet.animals,
    this.coordinates = true,
    this.nickname,
    this.sounds = true,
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
    pieces: row.classicPieces ? PieceSet.classic : PieceSet.animals,
    coordinates: row.coordinates,
    nickname: row.nickname,
    sounds: row.sounds,
    voice: row.voice,
    // Anything else counts as "off": a bad value must not lock a child out.
    dailyLimitMinutes: dailyLimitChoices.contains(row.dailyLimitMinutes)
        ? row.dailyLimitMinutes
        : null,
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

  /// How the pieces look in 6–10 games (D-036). Lessons and mini-games
  /// choose for themselves.
  final PieceSet pieces;

  /// Letters and numbers on the board edge in 6–10 games, mini-games and
  /// daily quests (D-037). Lessons choose for themselves.
  final bool coordinates;

  /// The child's nickname, `null` = none. Shown only: never log it and never
  /// pass it to the voice service (D-027).
  final String? nickname;

  /// Sound effects and haptics. Screens use `soundsEnabledProvider`.
  final bool sounds;

  /// The stored voice switch. It has no effect in the 3-5 mode: see
  /// `voiceMutedProvider`.
  final bool voice;

  /// Daily screen-time limit, one of [dailyLimitChoices]; `null` = off.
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
      other.pieces == pieces &&
      other.coordinates == coordinates &&
      other.nickname == nickname &&
      other.sounds == sounds &&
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
    pieces,
    coordinates,
    nickname,
    sounds,
    voice,
    dailyLimitMinutes,
  );

  /// Without the nickname, so it cannot get into a log.
  @override
  String toString() =>
      'StoredSettings(${ageMode.name}, subtitles: $subtitles, '
      'mapGreeted: $mapGreeted, language: $languageCode, '
      'animal: ${animal?.name}, onboarded: $onboarded, '
      'costume: $costumeId, theme: $boardThemeId, pieces: ${pieces.name}, '
      'coordinates: $coordinates, '
      'sounds: $sounds, voice: $voice, limit: $dailyLimitMinutes)';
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

  /// Sets how the pieces look in games.
  Future<void> setPieces(String profileId, PieceSet pieces) => _upsert(
    profileId,
    ProfileSettingsCompanion(classicPieces: Value(pieces == PieceSet.classic)),
  );

  /// Shows or hides the letters and numbers on the board edge.
  Future<void> setCoordinates(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(coordinates: Value(enabled)));

  /// Stores [normalizeNickname] of [nickname]; `null` or empty removes it.
  /// Throws a [SettingsSaveException], which never contains the nickname.
  Future<void> setNickname(String profileId, String? nickname) async {
    final value = normalizeNickname(nickname);
    try {
      await _upsert(
        profileId,
        ProfileSettingsCompanion(nickname: Value(value)),
      );
    } on Object catch (e, stack) {
      Error.throwWithStackTrace(SettingsSaveException(e.runtimeType), stack);
    }
  }

  Future<void> setSounds(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(sounds: Value(enabled)));

  Future<void> setVoice(String profileId, {required bool enabled}) =>
      _upsert(profileId, ProfileSettingsCompanion(voice: Value(enabled)));

  /// Sets the daily limit: one of [dailyLimitChoices], or `null` = off.
  /// Screens call `ScreenTime.setLimit`, which also clears today's extras.
  Future<void> setDailyLimit(String profileId, int? minutes) {
    if (minutes != null && !dailyLimitChoices.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes', 'Not a daily limit');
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

/// The settings in force right now: the stored ones, before they are loaded
/// (or if they cannot be) those read at the start, else the defaults.
final currentSettingsProvider = Provider<StoredSettings>(
  (ref) =>
      ref.watch(storedSettingsProvider).value ??
      ref.watch(bootSettingsProvider) ??
      StoredSettings.defaults,
);
