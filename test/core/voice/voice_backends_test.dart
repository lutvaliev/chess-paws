import 'dart:async';

import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records calls; each call takes 1 ms (a platform channel round trip).
class _FakePlayer implements VoicePlayer {
  final calls = <String>[];
  final _complete = StreamController<void>.broadcast(sync: true);
  double volume = 1;

  Future<void> _call(String name) async {
    calls.add(name);
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }

  void finishFile() => _complete.add(null);

  @override
  Future<void> prepare() => _call('prepare');

  @override
  Future<void> setVolume(double v) {
    volume = v;
    return _call('volume $v');
  }

  @override
  Future<void> play(String bundlePath) => _call('play $bundlePath');

  @override
  Future<void> stop() => _call('stop');

  @override
  Stream<void> get onComplete => _complete.stream;

  @override
  Future<void> dispose() => _call('dispose');
}

class _NoSession implements AudioSessionPlatform {
  @override
  Future<void> apply(AudioSessionMode mode) async {}
}

void main() {
  late _FakePlayer player;

  AudioplayersVoiceBackend backend() => AudioplayersVoiceBackend(
    session: AudioSessionCoordinator(_NoSession()),
    createPlayer: () => player = _FakePlayer(),
  );

  test('a file played to the end completes true', () {
    fakeAsync((async) {
      final b = backend();
      bool? result;
      unawaited(b.play('a.m4a').then((v) => result = v));
      async.elapse(const Duration(milliseconds: 10));
      expect(player.calls, ['prepare', 'volume 1.0', 'play a.m4a']);
      player.finishFile();
      async.flushMicrotasks();
      expect(result, isTrue);
    });
  });

  test('stop fades out, stops, and completes the line false', () {
    fakeAsync((async) {
      final b = backend();
      bool? result;
      unawaited(b.play('a.m4a').then((v) => result = v));
      async.elapse(const Duration(milliseconds: 10));
      unawaited(b.stop());
      async.elapse(const Duration(milliseconds: 200));
      expect(result, isFalse);
      expect(player.calls.skip(3), ['volume 0.6', 'volume 0.3', 'stop']);
    });
  });

  test('an old fade-out never lowers or stops the next line (R3)', () {
    fakeAsync((async) {
      final b = backend();
      unawaited(b.play('a.m4a'));
      async.elapse(const Duration(milliseconds: 10));
      unawaited(b.stop());
      // The next line starts in the middle of the fade-out.
      async.elapse(const Duration(milliseconds: 20));
      bool? second;
      unawaited(b.play('b.m4a').then((v) => second = v));
      async.elapse(const Duration(milliseconds: 200));
      expect(player.calls.last, 'play b.m4a');
      expect(player.calls.where((c) => c == 'stop'), isEmpty);
      expect(player.volume, 1);
      // And its completer is not left hanging.
      player.finishFile();
      async.flushMicrotasks();
      expect(second, isTrue);
    });
  });

  test('stop during play setup: the line never starts, completes false', () {
    fakeAsync((async) {
      final b = backend();
      bool? result;
      unawaited(b.play('a.m4a').then((v) => result = v));
      unawaited(b.stop());
      async.elapse(const Duration(milliseconds: 200));
      expect(result, isFalse);
      expect(player.calls, isNot(contains('play a.m4a')));
    });
  });
}
