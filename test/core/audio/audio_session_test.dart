import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';

class _Platform implements AudioSessionPlatform {
  final applied = <AudioSessionMode>[];
  bool fail = false;

  @override
  Future<void> apply(AudioSessionMode mode) async {
    if (fail) throw Exception('session busy');
    applied.add(mode);
  }
}

void main() {
  test('one owner: ambient by default, voice while a line plays', () async {
    final p = _Platform();
    final s = AudioSessionCoordinator(p);
    await s.ensureInitialized();
    await s.ensureInitialized();
    expect(p.applied, [AudioSessionMode.ambient]);
    await s.beginVoice();
    await s.beginVoice(); // Nested.
    await s.endVoice();
    expect(s.mode, AudioSessionMode.voice);
    await s.endVoice();
    await s.endVoice(); // Extra end is harmless.
    expect(p.applied, [
      AudioSessionMode.ambient,
      AudioSessionMode.voice,
      AudioSessionMode.ambient,
    ]);
  });

  test('a failing platform never throws', () async {
    final p = _Platform()..fail = true;
    final s = AudioSessionCoordinator(p);
    await s.beginVoice();
    p.fail = false;
    await s.ensureInitialized();
    expect(p.applied, [AudioSessionMode.voice]);
  });
}
