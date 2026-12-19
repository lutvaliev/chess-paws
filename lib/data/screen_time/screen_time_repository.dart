import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Time in the app on one day, and what a grown-up allowed on top.
@immutable
class DayUsage {
  const DayUsage({
    required this.day,
    this.secondsUsed = 0,
    this.extraMinutes = 0,
    this.limitLifted = false,
  });

  /// Local calendar day, `YYYY-MM-DD`.
  final String day;
  final int secondsUsed;
  final int extraMinutes;
  final bool limitLifted;

  @override
  bool operator ==(Object other) =>
      other is DayUsage &&
      other.day == day &&
      other.secondsUsed == secondsUsed &&
      other.extraMinutes == extraMinutes &&
      other.limitLifted == limitLifted;

  @override
  int get hashCode => Object.hash(day, secondsUsed, extraMinutes, limitLifted);

  @override
  String toString() =>
      'DayUsage($day, $secondsUsed s, +$extraMinutes min, '
      'lifted: $limitLifted)';
}

/// Screen time per profile and day. Writes return the new state of the day.
/// Only the [historyDays] most recent stored days are kept. Counted, not cut by
/// date: a device clock set ahead for a while must not delete today.
class ScreenTimeRepository {
  ScreenTimeRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Today and the six days before.
  static const historyDays = 7;

  final AppDatabase _db;
  final DateTime Function() _now;

  Future<DayUsage> load(String profileId, String day) async {
    final row =
        await (_db.select(_db.screenTimeDays)..where(
              (t) => t.profileId.equals(profileId) & t.day.equals(day),
            ))
            .getSingleOrNull();
    return row == null ? DayUsage(day: day) : _toUsage(row);
  }

  /// Adds [seconds] to what is stored for [day].
  Future<DayUsage> addSeconds(String profileId, String day, int seconds) =>
      _change(
        profileId,
        day,
        (old) => ScreenTimeDaysCompanion(
          secondsUsed: Value(old.secondsUsed + seconds),
        ),
      );

  /// Sets what a grown-up allows on [day]; `null` leaves a value as it is.
  Future<DayUsage> setAllowance(
    String profileId,
    String day, {
    int? extraMinutes,
    bool? limitLifted,
  }) => _change(
    profileId,
    day,
    (_) => ScreenTimeDaysCompanion(
      extraMinutes: Value.absentIfNull(extraMinutes),
      limitLifted: Value.absentIfNull(limitLifted),
    ),
  );

  /// Stores a new daily limit and, in the same step, starts [day] without
  /// extra minutes or a lift.
  Future<DayUsage> setLimit(String profileId, String day, int? minutes) =>
      _db.transaction(() async {
        await SettingsRepository(
          _db,
          now: _now,
        ).setDailyLimit(profileId, minutes);
        return setAllowance(
          profileId,
          day,
          extraMinutes: 0,
          limitLifted: false,
        );
      });

  /// The last [days] days, [today] first. Days without a record are there
  /// with zero.
  Future<List<DayUsage>> history(
    String profileId, {
    required String today,
    int days = historyDays,
  }) async {
    final last = calendarDayNumber(today);
    final wanted = [
      for (var i = 0; i < days; i++) calendarDayFromNumber(last - i),
    ];
    final rows =
        await (_db.select(_db.screenTimeDays)..where(
              (t) => t.profileId.equals(profileId) & t.day.isIn(wanted),
            ))
            .get();
    final stored = {for (final r in rows) r.day: _toUsage(r)};
    return [for (final day in wanted) stored[day] ?? DayUsage(day: day)];
  }

  Future<DayUsage> _change(
    String profileId,
    String day,
    ScreenTimeDaysCompanion Function(DayUsage old) change,
  ) => _db.transaction(() async {
    final row = change(await load(profileId, day)).copyWith(
      profileId: Value(profileId),
      day: Value(day),
      updatedAt: Value(_now()),
    );
    await _db.into(_db.screenTimeDays).insertOnConflictUpdate(row);
    // `YYYY-MM-DD` sorts like the dates. [day] itself always stays.
    final others =
        await (_db.select(_db.screenTimeDays)
              ..where(
                (t) => t.profileId.equals(profileId) & t.day.equals(day).not(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.day)]))
            .get();
    final old = [for (final r in others.skip(historyDays - 1)) r.day];
    if (old.isNotEmpty) {
      await (_db.delete(_db.screenTimeDays)..where(
            (t) => t.profileId.equals(profileId) & t.day.isIn(old),
          ))
          .go();
    }
    return load(profileId, day);
  });

  static DayUsage _toUsage(ScreenTimeDayRow r) => DayUsage(
    day: r.day,
    secondsUsed: r.secondsUsed,
    extraMinutes: r.extraMinutes,
    limitLifted: r.limitLifted,
  );
}

final screenTimeRepositoryProvider = Provider<ScreenTimeRepository>(
  (ref) => ScreenTimeRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Today's usage read once before the first frame (see `main`), so the app
/// can open on the right screen. `null` in tests or if it was not readable.
final bootUsageProvider = Provider<DayUsage?>((ref) => null);
