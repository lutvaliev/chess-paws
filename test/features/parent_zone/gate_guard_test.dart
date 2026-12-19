import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('three misses pause for 30 s, then counting starts over', () {
    var elapsed = Duration.zero;
    final guard = GateGuard(() => elapsed);
    expect(guard.registerMiss(), isFalse);
    expect(guard.registerMiss(), isFalse);
    expect(guard.isPaused, isFalse);
    expect(guard.registerMiss(), isTrue);
    expect(guard.pauseLeft, GateGuard.pause);
    elapsed = const Duration(seconds: 29);
    expect(guard.pauseLeft, const Duration(seconds: 1));
    elapsed = const Duration(seconds: 30);
    expect(guard.isPaused, isFalse);
    expect(guard.registerMiss(), isFalse);
    expect(guard.registerMiss(), isFalse);
    guard.registerPass();
    expect(guard.registerMiss(), isFalse);
    expect(guard.registerMiss(), isFalse);
    expect(guard.registerMiss(), isTrue);
  });
}
