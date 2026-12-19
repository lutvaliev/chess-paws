import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:flutter/foundation.dart';

/// How far today is past the limit (docs/ux/parent_zone.md §10).
enum ScreenTimePhase {
  /// Time is left, or there is no limit.
  open,

  /// The limit is reached: menus close, an activity goes on.
  reached,

  /// The last minute of the grace: an activity ends at its next natural
  /// pause.
  findPause,

  /// The grace is over: an activity ends now.
  over,
}

/// Where today stands against the daily limit (D-027).
@immutable
class ScreenTimeStatus {
  const ScreenTimeStatus({
    this.phase = ScreenTimePhase.open,
    this.limitMinutes,
    this.extraMinutes = 0,
    this.limitLifted = false,
    this.isKnown = false,
  });

  final ScreenTimePhase phase;

  /// The daily limit; `null` = off.
  final int? limitMinutes;

  /// Minutes a grown-up added for today.
  final int extraMinutes;

  /// A grown-up lifted the limit for today.
  final bool limitLifted;

  /// Today's time could be read and saved. If not, there is no limit.
  final bool isKnown;

  bool get limitReached => phase != ScreenTimePhase.open;

  /// From minute 9 after the limit on.
  bool get shouldFindPause => phase.index >= ScreenTimePhase.findPause.index;

  /// 10 minutes after the limit.
  bool get graceOver => phase == ScreenTimePhase.over;

  @override
  bool operator ==(Object other) =>
      other is ScreenTimeStatus &&
      other.phase == phase &&
      other.limitMinutes == limitMinutes &&
      other.extraMinutes == extraMinutes &&
      other.limitLifted == limitLifted &&
      other.isKnown == isKnown;

  @override
  int get hashCode =>
      Object.hash(phase, limitMinutes, extraMinutes, limitLifted, isKnown);

  @override
  String toString() =>
      'ScreenTimeStatus(${phase.name}, limit: $limitMinutes, '
      '+$extraMinutes, lifted: $limitLifted, known: $isKnown)';
}

/// Measures time and applies the limit. No timers, no database.
class ScreenTimeMeter {
  ScreenTimeMeter({
    required Duration Function() elapsed,
    required DateTime Function() now,
  }) : _elapsed = elapsed,
       _now = now {
    _today = calendarDay(_now());
  }

  static const findPauseAfter = Duration(minutes: 9);

  /// How long an activity may go on after the limit.
  static const grace = Duration(minutes: 10);

  /// Minutes added by one press.
  static const extraStep = 15;

  /// Monotonic, so changing the device clock adds or removes nothing. The
  /// device clock only says which day it is.
  final Duration Function() _elapsed;
  final DateTime Function() _now;

  /// Last known state in the database, by day.
  final _stored = <String, DayUsage>{};

  /// Time not yet in the database, by day.
  final _unsaved = <String, Duration>{};
  late String _today;
  Duration? _since;

  /// The daily limit; `null` = off.
  int? limitMinutes;

  /// The database works. Without it there is no limit.
  bool isReliable = true;

  /// The current day as of the last [sample].
  String get today => _today;

  /// What the database holds for [today] is known.
  bool get isTodayLoaded => _stored.containsKey(_today);

  /// Time is being counted.
  bool get isCounting => _since != null;

  set isCounting(bool value) {
    sample();
    _since = value ? (_since ?? _elapsed()) : null;
  }

  /// Takes the time since the last call into account.
  void sample() {
    final now = _now().toLocal();
    final today = calendarDay(now);
    final since = _since;
    if (since != null) {
      final elapsed = _elapsed();
      final spent = elapsed - since;
      _since = elapsed;
      if (today == _today) {
        _add(today, spent);
      } else {
        final sinceMidnight = now.difference(
          DateTime(now.year, now.month, now.day),
        );
        final after = sinceMidnight < spent ? sinceMidnight : spent;
        _add(_today, spent - after);
        _add(today, after);
      }
    }
    _today = today;
  }

  void _add(String day, Duration time) =>
      _unsaved[day] = (_unsaved[day] ?? Duration.zero) + time;

  /// Today's time so far.
  Duration get used =>
      Duration(seconds: _stored[_today]?.secondsUsed ?? 0) +
      (_unsaved[_today] ?? Duration.zero);

  /// Today as the parent zone shows it.
  DayUsage get usage => DayUsage(
    day: _today,
    secondsUsed: used.inSeconds,
    extraMinutes: _stored[_today]?.extraMinutes ?? 0,
    limitLifted: _stored[_today]?.limitLifted ?? false,
  );

  /// Time until the phase changes; `null` if it will not.
  Duration? get untilNextPhase {
    final allowed = _allowed;
    if (allowed == null) return null;
    for (final mark in [allowed, allowed + findPauseAfter, allowed + grace]) {
      if (used < mark) return mark - used;
    }
    return null;
  }

  ScreenTimeStatus get status {
    final allowed = _allowed;
    final today = usage;
    return ScreenTimeStatus(
      phase: allowed == null || used < allowed
          ? ScreenTimePhase.open
          : used < allowed + findPauseAfter
          ? ScreenTimePhase.reached
          : used < allowed + grace
          ? ScreenTimePhase.findPause
          : ScreenTimePhase.over,
      limitMinutes: limitMinutes,
      extraMinutes: today.extraMinutes,
      limitLifted: today.limitLifted,
      isKnown: _isKnown,
    );
  }

  /// Today's extra minutes after one more press of "add 15 minutes": on top
  /// of what is left, or 15 full minutes from now if nothing is.
  int get nextExtraMinutes {
    final extra = usage.extraMinutes;
    final over = used.inSeconds - ((limitMinutes ?? 0) + extra) * 60;
    return extra + extraStep + (over > 0 ? (over / 60).ceil() : 0);
  }

  /// Whole seconds not yet in the database, by day.
  Map<String, int> get unsaved => {
    for (final MapEntry(key: day, value: time) in _unsaved.entries)
      if (time.inSeconds > 0) day: time.inSeconds,
  };

  /// The database holds [stored] for its day.
  void setStored(DayUsage stored) => _stored[stored.day] = stored;

  /// [seconds] of [unsaved] were added; their day is now [stored].
  void markSaved(int seconds, DayUsage stored) {
    final day = stored.day;
    _add(day, -Duration(seconds: seconds));
    setStored(stored);
    if (day != _today) {
      _unsaved.remove(day);
      _stored.remove(day);
    }
  }

  bool get _isKnown => isReliable && isTodayLoaded;

  Duration? get _allowed {
    final limit = limitMinutes;
    final today = _stored[_today];
    if (limit == null || !_isKnown || today!.limitLifted) return null;
    return Duration(minutes: limit + today.extraMinutes);
  }
}
