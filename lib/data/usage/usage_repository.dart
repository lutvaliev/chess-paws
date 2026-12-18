import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Time in the app on one local calendar day.
@immutable
class DayUsage {
  const DayUsage({required this.day, this.seconds = 0, this.extraMinutes = 0});

  /// `YYYY-MM-DD`.
  final String day;

  /// Seconds in the foreground.
  final int seconds;

  /// Minutes a grown-up added to the day's limit.
  final int extraMinutes;

  @override
  bool operator ==(Object other) =>
      other is DayUsage &&
      other.day == day &&
      other.seconds == seconds &&
      other.extraMinutes == extraMinutes;

  @override
  int get hashCode => Object.hash(day, seconds, extraMinutes);

  @override
  String toString() => 'DayUsage($day, ${seconds}s, +${extraMinutes}min)';
}

/// Time spent in the app per profile and day (D-027). Only foreground time
/// is counted, and only on this device.
class UsageRepository {
  UsageRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Most a single call may add: a longer gap means the app was asleep.
  static const maxStep = Duration(minutes: 5);

  /// Adds [time] (capped at [maxStep]) to [day].
  Future<void> addTime(String profileId, String day, Duration time) {
    final seconds = time.inSeconds.clamp(0, maxStep.inSeconds);
    if (seconds == 0) return Future.value();
    final now = _now();
    return _db
        .into(_db.appUsage)
        .insert(
          AppUsageCompanion.insert(
            profileId: profileId,
            day: day,
            seconds: Value(seconds),
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (old) => AppUsageCompanion.custom(
              seconds: old.seconds + Constant(seconds),
              updatedAt: Constant(now),
            ),
            target: [_db.appUsage.profileId, _db.appUsage.day],
          ),
        );
  }

  /// Adds [minutes] to [day]'s limit (a grown-up's "a little longer").
  Future<void> addExtraMinutes(String profileId, String day, int minutes) {
    final now = _now();
    return _db
        .into(_db.appUsage)
        .insert(
          AppUsageCompanion.insert(
            profileId: profileId,
            day: day,
            extraMinutes: Value(minutes),
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (old) => AppUsageCompanion.custom(
              extraMinutes: old.extraMinutes + Constant(minutes),
              updatedAt: Constant(now),
            ),
            target: [_db.appUsage.profileId, _db.appUsage.day],
          ),
        );
  }

  /// Deletes days of [profileId] older than the [keepDays] days up to and
  /// including [today].
  Future<void> deleteBefore(
    String profileId,
    String today, {
    required int keepDays,
  }) {
    final oldest = _dayBefore(today, keepDays - 1);
    return (_db.delete(_db.appUsage)..where(
          (u) =>
              u.profileId.equals(profileId) & u.day.isSmallerThanValue(oldest),
        ))
        .go();
  }

  /// [day]'s usage; an empty day until something was stored.
  Stream<DayUsage> watchDay(String profileId, String day) {
    final query = _db.select(_db.appUsage)
      ..where((u) => u.profileId.equals(profileId) & u.day.equals(day));
    return query.watchSingleOrNull().map(
      (row) => row == null ? DayUsage(day: day) : _toUsage(row),
    );
  }

  /// The [days] days up to and including [today], oldest first; days
  /// without a row are empty.
  Stream<List<DayUsage>> watchRecent(
    String profileId,
    String today, {
    int days = 7,
  }) {
    final wanted = [
      for (var i = days - 1; i >= 0; i--) _dayBefore(today, i),
    ];
    final query = _db.select(_db.appUsage)
      ..where(
        (u) =>
            u.profileId.equals(profileId) &
            u.day.isBetweenValues(
              wanted.first,
              wanted.last,
            ),
      );
    return query.watch().map((rows) {
      final byDay = {for (final r in rows) r.day: _toUsage(r)};
      return [for (final d in wanted) byDay[d] ?? DayUsage(day: d)];
    });
  }

  static String _dayBefore(String day, int days) {
    final date = DateTime.parse('${day}T12:00:00Z');
    return _utcDay(date.subtract(Duration(days: days)));
  }

  static DayUsage _toUsage(AppUsageRow r) =>
      DayUsage(day: r.day, seconds: r.seconds, extraMinutes: r.extraMinutes);
}

/// `YYYY-MM-DD` of a UTC [time], without converting to local time.
String _utcDay(DateTime time) {
  final month = '${time.month}'.padLeft(2, '0');
  final day = '${time.day}'.padLeft(2, '0');
  return '${'${time.year}'.padLeft(4, '0')}-$month-$day';
}

final usageRepositoryProvider = Provider<UsageRepository>(
  (ref) => UsageRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
  ),
);
