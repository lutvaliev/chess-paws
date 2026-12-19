import 'dart:async';

import 'package:chess_paws/core/screen_time/screen_time_places.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_meter.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/core/screen_time/screen_time_places.dart';
export 'package:chess_paws/data/screen_time/screen_time_meter.dart'
    show ScreenTimePhase, ScreenTimeStatus;
export 'package:chess_paws/data/screen_time/screen_time_repository.dart'
    show DayUsage;

/// Today against the limit. Measured while a [ScreenTimeHost] is mounted.
final screenTimeProvider = NotifierProvider<ScreenTime, ScreenTimeStatus>(
  ScreenTime.new,
);

/// Today's time for the parent zone, up to now; `null` if it cannot be read.
final FutureProvider<DayUsage?> todayUsageProvider =
    FutureProvider.autoDispose<DayUsage?>((ref) async {
      ref.watch(screenTimeProvider);
      final screenTime = ref.read(screenTimeProvider.notifier);
      return await screenTime.save() ? screenTime.usage : null;
    });

/// The last 7 days, today first, up to now.
final FutureProvider<List<DayUsage>> usageHistoryProvider =
    FutureProvider.autoDispose<List<DayUsage>>((ref) async {
      ref.watch(screenTimeProvider);
      final repository = ref.watch(screenTimeRepositoryProvider);
      final screenTime = ref.read(screenTimeProvider.notifier);
      await screenTime.save();
      return repository.history(kDefaultProfileId, today: screenTime.usage.day);
    });

/// Minutes left today, rounded up; `null` without a limit.
int? minutesLeft(ScreenTimeStatus status, DayUsage today) {
  final limit = status.limitMinutes;
  if (limit == null || today.limitLifted) return null;
  final seconds = (limit + today.extraMinutes) * 60 - today.secondsUsed;
  return seconds <= 0 ? 0 : (seconds / 60).ceil();
}

/// Counts while the app is in the foreground and the place counts
/// ([ScreenTimeExempt]). If usage cannot be read or saved, there is no
/// limit: an error never shuts a child out.
class ScreenTime extends Notifier<ScreenTimeStatus> {
  /// At most this much is lost when the app is killed.
  static const saveEvery = Duration(seconds: 30);

  late ScreenTimeMeter _meter;
  late ScreenTimeRepository _repository;
  late ScreenTimePlaces _places;
  Timer? _timer;
  Future<void> _queue = Future.value();
  var _measuring = false;

  /// Saved by [setLimit], not yet heard back from the settings.
  ({int? minutes})? _chosenLimit;
  var _foreground = false;

  /// The choice that is being saved now, if any.
  ({int? minutes, Future<bool> saved})? _wantedLimit;

  @override
  ScreenTimeStatus build() {
    _repository = ref.watch(screenTimeRepositoryProvider);
    _places = ref.watch(screenTimePlacesProvider);
    _meter = ScreenTimeMeter(
      elapsed: ref.watch(monotonicClockProvider),
      now: ref.watch(clockProvider),
    )..limitMinutes = ref.read(currentSettingsProvider).dailyLimitMinutes;
    final boot = ref.read(bootUsageProvider);
    if (boot != null) _meter.setStored(boot);
    ref.listen(currentSettingsProvider.select((s) => s.dailyLimitMinutes), (
      _,
      minutes,
    ) {
      // Older choices can still arrive after a newer one was made.
      final chosen = _chosenLimit;
      if (chosen != null && chosen.minutes != minutes) return;
      _chosenLimit = null;
      _meter.limitMinutes = minutes;
      refresh();
    });
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    final lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _foreground = _isForeground(state);
        refresh();
      },
    );
    _places.addListener(_refreshSoon);
    ref.onDispose(() {
      _timer?.cancel();
      lifecycle.dispose();
      _places.removeListener(_refreshSoon);
    });
    return _meter.status;
  }

  /// Visible but without focus (a system dialog on top) still counts.
  static bool _isForeground(AppLifecycleState? state) => switch (state) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
    _ => false,
  };

  /// Today up to the last [save] or [refresh].
  DayUsage get usage => _meter.usage;

  /// Called by [ScreenTimeHost].
  void start() {
    _measuring = true;
    _refreshSoon();
  }

  /// Called by [ScreenTimeHost]. Stops at once; the state is left alone,
  /// because widgets are being torn down.
  void stop() {
    _measuring = false;
    _meter.isCounting = false;
    _timer?.cancel();
    unawaited(save());
  }

  /// 15 more minutes today; 15 full minutes from now if the time is up.
  /// Returns whether it was saved; if not, nothing changes.
  Future<bool> addExtraTime() => _enqueue(
    () => _repository.setAllowance(
      kDefaultProfileId,
      _meter.today,
      extraMinutes: _meter.nextExtraMinutes,
    ),
  );

  /// Lifts the limit for the rest of today, or takes the lift back. Extra
  /// minutes are kept. Returns whether it was saved.
  Future<bool> setLimitLifted({required bool lifted}) => _enqueue(
    () => _repository.setAllowance(
      kDefaultProfileId,
      _meter.today,
      limitLifted: lifted,
    ),
  );

  /// Chooses the daily limit (one of `dailyLimitChoices`, `null` = off). A
  /// new limit clears today's extra minutes and lift; the same one changes
  /// nothing. Returns whether it was saved.
  Future<bool> setLimit(int? minutes) async {
    final waiting = _wantedLimit;
    if (waiting != null && waiting.minutes == minutes) return waiting.saved;
    if (waiting == null && minutes == _meter.limitMinutes) return true;
    final saved = _enqueue(() async {
      final day = await _repository.setLimit(
        kDefaultProfileId,
        _meter.today,
        minutes,
      );
      _chosenLimit = (minutes: minutes);
      _meter.limitMinutes = minutes;
      return day;
    });
    final wanted = _wantedLimit = (minutes: minutes, saved: saved);
    final result = await saved;
    if (identical(_wantedLimit, wanted)) _wantedLimit = null;
    return result;
  }

  /// Stores the time up to now. Returns whether that worked; if not, it is
  /// tried again later.
  Future<bool> save() => _enqueue();

  /// Brings the state up to now, e.g. to notice a new day while nothing is
  /// counted.
  void refresh() {
    final counting = _measuring && _foreground && _places.counts;
    final changed = counting != _meter.isCounting;
    _meter.isCounting = counting;
    if (changed || !_meter.isTodayLoaded) unawaited(save());
    _publish();
  }

  /// A place changes while widgets are built or removed, when the state must
  /// not change.
  void _refreshSoon() => scheduleMicrotask(() {
    if (ref.mounted) refresh();
  });

  /// Saves the time up to now and then makes [change], one after the other.
  /// Never throws.
  Future<bool> _enqueue([Future<DayUsage> Function()? change]) {
    final result = _queue.then((_) async {
      try {
        _meter.sample();
        if (!_meter.isTodayLoaded) {
          _meter.setStored(
            await _repository.load(kDefaultProfileId, _meter.today),
          );
        }
        for (final MapEntry(key: day, value: seconds)
            in _meter.unsaved.entries) {
          _meter.markSaved(
            seconds,
            await _repository.addSeconds(kDefaultProfileId, day, seconds),
          );
        }
        if (change != null) _meter.setStored(await change());
        _meter.isReliable = true;
      } on Object catch (e) {
        debugPrint('Screen time: not saved: ${e.runtimeType}');
        _meter.isReliable = false;
      }
      final saved = _meter.isReliable;
      _publish();
      return saved;
    });
    _queue = result;
    return result;
  }

  void _publish() {
    if (!ref.mounted) return;
    state = _meter.status;
    _timer?.cancel();
    if (!_meter.isCounting) return;
    final next = _meter.untilNextPhase;
    _timer = Timer(next != null && next < saveEvery ? next : saveEvery, () {
      refresh();
      unawaited(save());
    });
  }
}

/// Measures screen time while mounted. One, around the whole app.
class ScreenTimeHost extends ConsumerStatefulWidget {
  const ScreenTimeHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ScreenTimeHost> createState() => _ScreenTimeHostState();
}

class _ScreenTimeHostState extends ConsumerState<ScreenTimeHost> {
  late final ScreenTime _screenTime;

  @override
  void initState() {
    super.initState();
    // Keeps the provider active: an unused one hears no changes.
    ref.listenManual(screenTimeProvider, (_, _) {});
    _screenTime = ref.read(screenTimeProvider.notifier)..start();
  }

  @override
  void dispose() {
    _screenTime.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
