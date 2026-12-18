import 'dart:async';

import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the daily limit is used up (PROJECT_BRIEF §3.6, D-027).
@immutable
class Bedtime {
  const Bedtime({this.due = false, this.overtime = Duration.zero});

  static const awake = Bedtime();

  /// Time a child may still finish what they are playing once the limit is
  /// reached. After it, bedtime comes even in the middle of a level.
  static const grace = Duration(minutes: 5);

  /// The limit is reached.
  final bool due;

  /// Time in the app beyond the limit.
  final Duration overtime;

  /// Bedtime may interrupt a level now.
  bool get insistent => due && overtime >= grace;

  @override
  bool operator ==(Object other) =>
      other is Bedtime && other.due == due && other.overtime == overtime;

  @override
  int get hashCode => Object.hash(due, overtime);

  @override
  String toString() => 'Bedtime(due: $due, overtime: $overtime)';
}

/// [today] measured against [limitMinutes] (`null` = no limit) plus the
/// extra minutes a grown-up gave for the day.
Bedtime evaluateBedtime({required int? limitMinutes, required DayUsage today}) {
  if (limitMinutes == null) return Bedtime.awake;
  final allowed = (limitMinutes + today.extraMinutes) * 60;
  final over = today.seconds - allowed;
  return over < 0
      ? Bedtime.awake
      : Bedtime(due: true, overtime: Duration(seconds: over));
}

/// The current [Bedtime]. Set by [ScreenTimeTracker]; awake while nothing
/// tracks (tests, before start).
final bedtimeProvider = NotifierProvider<BedtimeState, Bedtime>(
  BedtimeState.new,
);

class BedtimeState extends Notifier<Bedtime> {
  @override
  Bedtime build() => Bedtime.awake;

  // Riverpod notifiers expose intent-named methods by convention.
  // ignore: use_setters_to_change_properties
  void set(Bedtime value) => state = value;
}

/// Counts foreground time per day into [UsageRepository] and keeps
/// [bedtimeProvider] up to date. Time is stored every [tick] and whenever
/// the app is hidden, so a killed app loses at most one tick.
class ScreenTimeTracker {
  ScreenTimeTracker({
    required UsageRepository usage,
    required SettingsRepository settings,
    required DateTime Function() clock,
    required void Function(Bedtime) onBedtime,
    this.profileId = kDefaultProfileId,
    this.tick = const Duration(seconds: 20),
  }) : _usage = usage,
       _settings = settings,
       _clock = clock,
       _onBedtime = onBedtime;

  final UsageRepository _usage;
  final SettingsRepository _settings;
  final DateTime Function() _clock;
  final void Function(Bedtime) _onBedtime;
  final String profileId;
  final Duration tick;

  AppLifecycleListener? _lifecycle;
  Timer? _timer;
  DateTime? _since;
  StreamSubscription<StoredSettings>? _settingsSub;
  StreamSubscription<DayUsage>? _daySub;
  String? _day;
  int? _limit;
  DayUsage? _today;
  var _foreground = false;
  var _held = false;
  var _stopped = false;
  Future<void> _writing = Future.value();

  bool get running => _lifecycle != null && !_stopped;

  /// Starts counting (if the app is in the foreground) and watching.
  void start() {
    if (_lifecycle != null || _stopped) return;
    _lifecycle = AppLifecycleListener(
      onShow: _resume,
      onResume: _resume,
      onHide: _pause,
      onPause: _pause,
    );
    _settingsSub = _settings.watch(profileId).listen((s) {
      _limit = s.dailyLimitMinutes;
      _evaluate();
    }, onError: _logError);
    final today = calendarDay(_clock());
    _watchDay(today);
    _writing = _writing
        .then((_) => _usage.deleteBefore(profileId, today, keepDays: keepDays))
        .catchError(_logError);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) _resume();
  }

  /// Days of usage kept on the device, today included (D-027).
  static const keepDays = 14;

  /// While [held], time is not counted: a grown-up is in the parent area
  /// or setting the app up.
  void hold({required bool held}) {
    if (held == _held || _stopped) return;
    _held = held;
    if (held) {
      _stopCounting();
    } else if (_foreground) {
      _startCounting();
    }
  }

  /// Stores the time so far and stops for good (app restart, data erase).
  Future<void> stop() async {
    if (_stopped) return _writing;
    _stopCounting();
    _stopped = true;
    _lifecycle?.dispose();
    await _settingsSub?.cancel();
    await _daySub?.cancel();
    await _writing;
  }

  void _resume() {
    _foreground = true;
    if (!_held) _startCounting();
  }

  void _pause() {
    _foreground = false;
    _stopCounting();
  }

  void _startCounting() {
    if (_stopped || _since != null) return;
    // After a night in the background, today's row decides at once.
    final day = calendarDay(_clock());
    if (day != _day) _watchDay(day);
    _since = _clock();
    _timer = Timer.periodic(tick, (_) => _flush());
  }

  void _stopCounting() {
    _flush();
    _timer?.cancel();
    _timer = null;
    _since = null;
  }

  void _flush() {
    var since = _since;
    if (since == null || _stopped) return;
    final now = _clock();
    _since = now;
    if (!now.isAfter(since)) return;
    // A longer gap means the device slept: count one step at most.
    if (now.difference(since) > UsageRepository.maxStep) {
      since = now.subtract(UsageRepository.maxStep);
    }
    final day = calendarDay(now);
    final local = now.toLocal();
    final midnight = DateTime(local.year, local.month, local.day);
    // Time before midnight belongs to the day before.
    final parts = calendarDay(since) == day || !since.isBefore(midnight)
        ? [(day, now.difference(since))]
        : [
            (calendarDay(since), midnight.difference(since)),
            (day, local.difference(midnight)),
          ];
    for (final (d, time) in parts) {
      _writing = _writing
          .then((_) => _usage.addTime(profileId, d, time))
          .catchError(_logError);
    }
    if (day != _day) _watchDay(day);
  }

  void _watchDay(String day) {
    _day = day;
    _today = null;
    unawaited(_daySub?.cancel());
    _daySub = _usage.watchDay(profileId, day).listen((usage) {
      _today = usage;
      _evaluate();
    }, onError: _logError);
  }

  void _evaluate() {
    final today = _today;
    if (today == null || _stopped) return;
    _onBedtime(evaluateBedtime(limitMinutes: _limit, today: today));
  }

  /// Database errors can quote stored values: only the type is printed.
  static void _logError(Object e) =>
      debugPrint('Screen time: database error: ${e.runtimeType}');
}

/// The app's tracker. Started by the app shell in `main`, never in tests
/// that do not ask for it.
final screenTimeTrackerProvider = Provider<ScreenTimeTracker>((ref) {
  final tracker = ScreenTimeTracker(
    usage: ref.watch(usageRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
    onBedtime: (b) => ref.read(bedtimeProvider.notifier).set(b),
  );
  ref.onDispose(() => unawaited(tracker.stop()));
  return tracker;
});
