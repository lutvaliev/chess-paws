import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Counts the misses at the parental gate for the whole app, so leaving and
/// reopening the gate gives no new tries (docs/ux/parent_zone.md §2.2).
class GateGuard {
  GateGuard(this._elapsed);

  static const missesUntilPause = 3;
  static const pause = Duration(seconds: 30);

  /// Monotonic: changing the device clock does not shorten the pause.
  final Duration Function() _elapsed;

  var _misses = 0;
  Duration? _pausedAt;

  /// Time until the gate may be tried again; zero = now.
  Duration get pauseLeft {
    final since = _pausedAt;
    if (since == null) return Duration.zero;
    final left = pause - (_elapsed() - since);
    return left > Duration.zero ? left : Duration.zero;
  }

  bool get isPaused => pauseLeft > Duration.zero;

  /// Counts a wrong answer. Returns whether the pause begins.
  bool registerMiss() {
    if (++_misses < missesUntilPause) return false;
    _misses = 0;
    _pausedAt = _elapsed();
    return true;
  }

  /// A correct answer.
  void registerPass() => _misses = 0;
}

/// One for the app run; `AppRoot` keeps it even when all data is deleted.
final gateGuardProvider = Provider<GateGuard>(
  (ref) => GateGuard(ref.watch(monotonicClockProvider)),
);
