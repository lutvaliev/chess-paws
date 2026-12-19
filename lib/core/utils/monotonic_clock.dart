import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Time since some fixed moment. Never jumps when the device clock is
/// changed; replaced in tests.
final monotonicClockProvider = Provider<Duration Function()>((ref) {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
});
