import 'dart:async';

import 'package:chess_paws/core/board/board_input_gate.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The activities on screen now: a lesson, a mini-game, the daily quest, a
/// game. While there is one, reaching the limit closes nothing.
class PlayActivities extends ChangeNotifier {
  var _count = 0;

  bool get isRunning => _count > 0;

  void _add(int change) {
    _count += change;
    notifyListeners();
  }
}

/// Not disposed with the scope: the last activity may go a moment later, and
/// it holds nothing but its listeners.
final playActivitiesProvider = Provider<PlayActivities>(
  (ref) => PlayActivities(),
);

/// What an activity tells its [ActivityLimit] about the play.
class ActivityEvents {
  _ActivityLimitState? _limit;

  /// Today's limit is reached: there will be no next level.
  bool get limitReached => _limit?._status.limitReached ?? false;

  /// The activity should end at the next natural pause.
  bool get wantsPause => _limit?._status.shouldFindPause ?? false;

  /// Nothing moves and nothing is asked of the child right now. Returns
  /// whether the activity ends here; then it must not go on.
  bool naturalPause() => _limit?._naturalPause() ?? false;

  /// Something moved on the board.
  void moved() => _limit?._restartQuiet();

  /// The play is over (a win, or any end of a full game) and its reward is
  /// or will be shown. [told] completes when stars, new rewards and praise
  /// are done.
  void finished(Future<void> told) => _limit?._finished(told);

  /// The play goes on after all (another run, a move taken back).
  void resumed() => _limit?._resumed();

  /// The child asks for another run. With the limit reached the activity
  /// ends instead, and this returns `true`.
  bool endsInsteadOfAnotherRun() => _limit?._endIfReached() ?? false;
}

/// Lets an activity go on after the daily limit, for at most ten minutes
/// (docs/ux/parent_zone.md §10). The one place where the limit meets a
/// lesson, a mini-game, the daily quest and a full game.
///
/// Leaving needs nothing from here: the router replaces every other child
/// screen with bedtime while the limit is reached.
class ActivityLimit extends ConsumerStatefulWidget {
  const ActivityLimit({
    required this.events,
    required this.onStop,
    required this.child,
    this.isQuiet,
    this.interruptedEntry,
    super.key,
  });

  /// No touch and no movement for this long is a natural pause.
  static const quietTime = Duration(seconds: 3);

  /// How long a reward stays after everything has been told…
  static const rewardLinger = Duration(seconds: 5);

  /// …and in all.
  static const rewardAtMost = Duration(seconds: 20);

  /// Longer than any move animation of the board.
  static const settleTime = Duration(milliseconds: 400);

  final ActivityEvents events;

  /// The activity ends: no sound, no voice, no reply, and nothing is stored
  /// that counts against the child.
  final VoidCallback onStop;

  /// Whether [quietTime] counts now; `null` = only
  /// [ActivityEvents.naturalPause] does.
  final bool Function()? isQuiet;

  /// What Uhu says after an interruption; `null` = [BedtimeEntry.played].
  final BedtimeEntry Function()? interruptedEntry;
  final Widget child;

  @override
  ConsumerState<ActivityLimit> createState() => _ActivityLimitState();
}

class _ActivityLimitState extends ConsumerState<ActivityLimit> {
  late final PlayActivities _activities = ref.read(playActivitiesProvider);
  late ScreenTimeStatus _status;
  late final AppLifecycleListener _lifecycle;
  _SeenTimer? _quiet;
  Timer? _settle;
  _SeenTimer? _reward;
  _SeenTimer? _linger;
  var _hidden = false;
  var _fingers = 0;

  /// The play is over; its reward comes before bedtime.
  var _isFinished = false;
  var _rewardSeen = false;
  var _run = 0;
  var _ended = false;

  @override
  void initState() {
    super.initState();
    widget.events._limit = this;
    _activities._add(1);
    _lifecycle = AppLifecycleListener(
      onHide: () => _setHidden(hidden: true),
      onShow: () => _setHidden(hidden: false),
    );
    _status = ref.read(screenTimeProvider);
    ref.listenManual(screenTimeProvider, (_, status) {
      if (!mounted) return;
      setState(() => _status = status);
      _check();
    });
    if (_status.shouldFindPause) scheduleMicrotask(_check);
  }

  @override
  void didUpdateWidget(ActivityLimit old) {
    super.didUpdateWidget(old);
    if (old.events == widget.events) return;
    if (old.events._limit == this) old.events._limit = null;
    widget.events._limit = this;
  }

  @override
  void dispose() {
    if (widget.events._limit == this) widget.events._limit = null;
    _lifecycle.dispose();
    _settle?.cancel();
    for (final timer in [_quiet, _reward, _linger]) {
      timer?.cancel();
    }
    _activities._add(-1);
    super.dispose();
  }

  /// Quiet and rewards are for the child to see: time does not pass for them
  /// while the app is hidden.
  void _setHidden({required bool hidden}) {
    _hidden = hidden;
    for (final timer in [_quiet, _reward, _linger]) {
      hidden ? timer?.stop() : timer?.goOn();
    }
  }

  _SeenTimer _seenTimer(Duration time, VoidCallback onEnd) {
    final timer = _SeenTimer(ref.read(monotonicClockProvider), time, onEnd);
    if (!_hidden) timer.goOn();
    return timer;
  }

  void _check() {
    if (!mounted || _ended) return;
    if (!_status.shouldFindPause) {
      _quiet?.cancel();
      _quiet = null;
      return;
    }
    if (_status.graceOver) {
      if (_isFinished) {
        if (_rewardSeen) _interrupt();
        return;
      }
      _interrupt(settle: true);
    } else if (_quiet == null) {
      _restartQuiet();
    }
  }

  void _restartQuiet() {
    _quiet?.cancel();
    _quiet = null;
    final isQuiet = widget.isQuiet;
    if (_ended || isQuiet == null || !_status.shouldFindPause) return;
    _quiet = _seenTimer(ActivityLimit.quietTime, () {
      if (_fingers > 0 || _isFinished || !isQuiet()) return _restartQuiet();
      _interrupt();
    });
  }

  bool _naturalPause() {
    if (_ended) return true;
    if (_isFinished || _fingers > 0 || !_status.shouldFindPause) return false;
    _interrupt();
    return true;
  }

  void _finished(Future<void> told) {
    if (_isFinished || _ended) return;
    _isFinished = true;
    final run = ++_run;
    void seen() {
      if (!mounted || run != _run) return;
      _rewardSeen = true;
      _check();
    }

    _reward = _seenTimer(ActivityLimit.rewardAtMost, seen);
    unawaited(
      told.whenComplete(() {
        if (!mounted || run != _run) return;
        _linger = _seenTimer(ActivityLimit.rewardLinger, seen);
      }),
    );
  }

  void _resumed() {
    if (!_isFinished) return;
    _run++;
    _isFinished = false;
    _rewardSeen = false;
    _reward?.cancel();
    _linger?.cancel();
    _check();
  }

  bool _endIfReached() {
    if (_ended) return true;
    if (!_status.limitReached) return false;
    _end();
    context.go(AppRoutes.bedtime);
    return true;
  }

  /// With [settle], a piece still flies home and a move still ends.
  void _interrupt({bool settle = false}) {
    if (_ended) return;
    final entry = _isFinished
        ? BedtimeEntry.played
        : widget.interruptedEntry?.call() ?? BedtimeEntry.played;
    void go() {
      if (mounted) context.go(AppRoutes.bedtimeAfter(entry));
    }

    _end();
    if (settle) {
      _settle = Timer(ActivityLimit.settleTime, go);
    } else {
      // Pauses are found in the middle of an update of the activity.
      scheduleMicrotask(go);
    }
  }

  void _end() {
    _quiet?.cancel();
    setState(() => _ended = true);
    widget.onStop();
  }

  void _pointer(int change) {
    _fingers += change;
    if (_fingers < 0) _fingers = 0;
    _restartQuiet();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // The system back gesture must not show the map for a moment.
    canPop: !_status.limitReached,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_ended) _endIfReached();
    },
    child: Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _pointer(1),
      onPointerUp: (_) => _pointer(-1),
      onPointerCancel: (_) => _pointer(-1),
      child: IgnorePointer(
        ignoring: _ended,
        child: BoardInputGate(enabled: !_ended, child: widget.child),
      ),
    ),
  );
}

/// A timer that can stand still and go on.
class _SeenTimer {
  _SeenTimer(this._clock, this._left, this._onEnd);

  final Duration Function() _clock;
  final VoidCallback _onEnd;
  Duration _left;
  Duration? _since;
  Timer? _timer;

  void goOn() {
    if (_timer != null || _left.isNegative) return;
    _since = _clock();
    _timer = Timer(_left, () {
      _left = const Duration(microseconds: -1);
      _onEnd();
    });
  }

  void stop() {
    final since = _since;
    if (_timer == null || since == null || _left.isNegative) return;
    cancel();
    final left = _left - (_clock() - since);
    _left = left.isNegative ? Duration.zero : left;
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
