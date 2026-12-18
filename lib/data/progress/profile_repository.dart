import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Who the child is (PROJECT_BRIEF §3.7). The animal and the age mode live
/// in the profile's settings.
@immutable
class ChildProfile {
  const ChildProfile({this.name, this.age});

  static const empty = ChildProfile();

  /// Longest name a grown-up can type.
  static const maxNameLength = 20;

  /// Youngest and oldest age the app is made for.
  static const minAge = 3;
  static const maxAge = 10;

  /// Name or nickname; `null` = not given. Stays on the device (D-027).
  final String? name;

  /// Age in years ([minAge]–[maxAge]); `null` = not given.
  final int? age;

  @override
  bool operator ==(Object other) =>
      other is ChildProfile && other.name == name && other.age == age;

  @override
  int get hashCode => Object.hash(name, age);

  /// Never prints the name (D-026: logs carry no stored values).
  @override
  String toString() =>
      'ChildProfile(name: ${name == null ? 'none' : 'set'}, age: $age)';
}

/// Child profiles, keyed by `profileId` (one in the MVP).
class ProfileRepository {
  ProfileRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  Stream<ChildProfile> watch(String profileId) {
    final query = _db.select(_db.profiles)
      ..where((p) => p.profileId.equals(profileId));
    return query.watchSingleOrNull().map(_toProfile);
  }

  Future<ChildProfile> load(String profileId) async {
    final query = _db.select(_db.profiles)
      ..where((p) => p.profileId.equals(profileId));
    return _toProfile(await query.getSingleOrNull());
  }

  /// Trims [name] and cuts it to [ChildProfile.maxNameLength]; an empty
  /// name removes it.
  Future<void> setName(String profileId, String? name) {
    final clean = cleanName(name);
    return _upsert(profileId, ProfilesCompanion(name: Value(clean)));
  }

  /// [age] must be within [ChildProfile.minAge]–[ChildProfile.maxAge];
  /// `null` removes it.
  Future<void> setAge(String profileId, int? age) {
    if (age != null &&
        (age < ChildProfile.minAge || age > ChildProfile.maxAge)) {
      throw ArgumentError.value(age, 'age', 'out of range');
    }
    return _upsert(profileId, ProfilesCompanion(age: Value(age)));
  }

  /// Sets [age] and the age mode made for it ([AgeMode.forAge]) together.
  Future<void> setAgeAndMode(String profileId, int age) =>
      _db.transaction(() async {
        await setAge(profileId, age);
        await SettingsRepository(
          _db,
          now: _now,
        ).setAgeMode(profileId, AgeMode.forAge(age));
      });

  Future<void> _upsert(String profileId, ProfilesCompanion change) {
    final now = _now();
    final insert = change.copyWith(
      profileId: Value(profileId),
      createdAt: Value(now),
      updatedAt: Value(now),
    );
    final update = change.copyWith(updatedAt: Value(now));
    return _db
        .into(_db.profiles)
        .insert(
          insert,
          onConflict: DoUpdate((_) => update, target: [_db.profiles.profileId]),
        );
  }

  static ChildProfile _toProfile(ProfileRow? row) => row == null
      ? ChildProfile.empty
      : ChildProfile(name: row.name, age: row.age);
}

/// [name] trimmed, inner whitespace collapsed, at most
/// [ChildProfile.maxNameLength] characters (whole graphemes); `null` when
/// nothing is left.
String? cleanName(String? name) {
  final trimmed = name?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
  if (trimmed.isEmpty) return null;
  final chars = trimmed.characters;
  return chars.length <= ChildProfile.maxNameLength
      ? trimmed
      : chars.take(ChildProfile.maxNameLength).toString().trimRight();
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
  ),
);

/// The default profile's child (until profiles can be switched).
final childProfileProvider = StreamProvider<ChildProfile>(
  (ref) => ref.watch(profileRepositoryProvider).watch(kDefaultProfileId),
);
