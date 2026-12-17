import 'dart:async';
import 'dart:io';

import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/voice/default_voice_service.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// Audio / TTS backend whose lines last [duration] (fake time).
class _Backend implements VoiceAudioBackend, TtsBackend {
  final Duration duration = const Duration(seconds: 1);
  final played = <String>[];
  final spoken = <(String, String)>[];
  int stops = 0;
  Set<String> ttsLanguages = {'en', 'ru'};
  Completer<bool>? _pending;
  Timer? _timer;

  Future<bool> _run() {
    final c = _pending = Completer<bool>();
    _timer = Timer(duration, () {
      if (!c.isCompleted) c.complete(true);
    });
    return c.future;
  }

  @override
  Future<bool> play(String bundlePath) {
    played.add(bundlePath);
    return _run();
  }

  @override
  Future<bool> isLanguageAvailable(String language) async =>
      ttsLanguages.contains(language);

  @override
  Future<bool> speak(String text, String language) {
    spoken.add((text, language));
    return _run();
  }

  @override
  Future<void> stop() async {
    stops++;
    _timer?.cancel();
    final c = _pending;
    if (c != null && !c.isCompleted) c.complete(false);
  }
}

class _Session implements AudioSessionPlatform {
  final modes = <AudioSessionMode>[];
  @override
  Future<void> apply(AudioSessionMode mode) async => modes.add(mode);
}

/// Applies modes after 100 ms (a slow platform channel).
class _SlowSession implements AudioSessionPlatform {
  final modes = <AudioSessionMode>[];
  @override
  Future<void> apply(AudioSessionMode mode) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    modes.add(mode);
  }
}

final _lines = VoiceLines.parse('''
{"schemaVersion": 1, "lines": {
  "uhu.a": {"en": "Bring the Beaver to the flag.", "ru": "Приведи бобра к флажку."},
  "uhu.b": {"en": "Second line."},
  "uhu.praise": {"en": "Great job!", "ru": "Молодец!"},
  "uhu.hint": {"en": "Hmm, not there.", "ru": "Хм, не туда."},
  "uhu.long": {"en": "${'x' * 50}"}
}}''');

class _Rig {
  _Rig(
    this.async, {
    this.language = 'en',
    Set<String> files = const {},
    this.noVoice = false,
  }) {
    final start = DateTime(2026);
    service = DefaultVoiceService(
      lines: Future.value(_lines),
      language: () => language,
      audio: backend,
      tts: backend,
      bundledAssets: () async => files,
      sfx: sfx,
      session: AudioSessionCoordinator(session),
      simulateNoVoice: () => noVoice,
      now: () => start.add(async.elapsed),
    );
    service.speakingChanges.listen(speaking.add);
  }

  final FakeAsync async;
  final backend = _Backend();
  final sfx = FakeSfx();
  final session = _Session();
  final speaking = <bool>[];
  late final DefaultVoiceService service;
  String language;
  bool noVoice;

  VoiceOutcome? outcome(Future<VoiceOutcome> f) {
    VoiceOutcome? o;
    unawaited(f.then((v) => o = v));
    async.flushMicrotasks();
    return o;
  }

  void ms(int n) => async.elapse(Duration(milliseconds: n));
}

void main() {
  group('sources (D-008, D-017)', () {
    test('a bundled file wins over TTS', () {
      fakeAsync((async) {
        final r = _Rig(async, files: {'assets/audio/en/uhu.a.m4a'});
        final f = r.service.say(['uhu.a']);
        r.ms(1001);
        expect(r.outcome(f), VoiceOutcome.played);
        expect(r.backend.played, ['assets/audio/en/uhu.a.m4a']);
        expect(r.backend.spoken, isEmpty);
      });
    });

    test('TTS in the current language when there is no file', () {
      fakeAsync((async) {
        final r = _Rig(async, language: 'ru');
        final f = r.service.say(['uhu.a']);
        r.ms(1001);
        expect(r.outcome(f), VoiceOutcome.played);
        expect(r.backend.spoken.single, ('Приведи бобра к флажку.', 'ru'));
      });
    });

    test('never another language: no text or no voice → unavailable', () {
      fakeAsync((async) {
        // ru text missing for uhu.b (en exists, ru TTS exists).
        final r = _Rig(async, language: 'ru');
        final lines = <VoiceLine?>[];
        r.service.lineChanges.listen(lines.add);
        final f = r.service.say(['uhu.b']);
        r.ms(10);
        expect(lines.first!.audible, isFalse);
        expect(lines.first!.text, isNull);
        expect(lines.first!.duration, const Duration(seconds: 2));
        expect(r.outcome(f), isNull, reason: 'runs for the simulated time');
        r.ms(2000);
        expect(r.outcome(f), VoiceOutcome.unavailable);
        expect(r.backend.spoken, isEmpty);
        // az: text exists? no; and no az TTS voice either.
        r.language = 'az';
        final g = r.service.say(['uhu.a']);
        r.ms(2001);
        expect(r.outcome(g), VoiceOutcome.unavailable);
        expect(r.backend.spoken, isEmpty);
      });
    });

    test('simulated duration is max(2 s, 60 ms × characters)', () {
      expect(simulatedLineDuration('Hi'), const Duration(seconds: 2));
      expect(simulatedLineDuration('x' * 50), const Duration(seconds: 3));
      expect(simulatedLineDuration(null), const Duration(seconds: 2));
    });

    test('"simulate no voice" forces the visual path', () {
      fakeAsync((async) {
        final r = _Rig(
          async,
          noVoice: true,
          files: {'assets/audio/en/uhu.a.m4a'},
        );
        final f = r.service.say(['uhu.a']);
        r.ms(10);
        expect(r.service.currentLine!.audible, isFalse);
        expect(r.service.currentLine!.text, 'Bring the Beaver to the flag.');
        r.ms(2000);
        expect(r.outcome(f), VoiceOutcome.unavailable);
        expect(r.backend.played, isEmpty);
        expect(r.sfx.duckChanges, isEmpty, reason: 'nothing audible to duck');
      });
    });
  });

  group('playback rules (lesson.md §8.1)', () {
    test('a new line interrupts the current one', () {
      fakeAsync((async) {
        final r = _Rig(async);
        final a = r.service.say(['uhu.a']);
        r.ms(500);
        final b = r.service.say(['uhu.b']);
        r.ms(1);
        expect(r.outcome(a), VoiceOutcome.interrupted);
        expect(r.backend.stops, greaterThan(0));
        r.ms(1000);
        expect(r.outcome(b), VoiceOutcome.played);
      });
    });

    test('instruction during praise is queued; latest wins', () {
      fakeAsync((async) {
        final r = _Rig(async);
        final praise = r.service.say(
          ['uhu.praise'],
          kind: VoiceLineKind.praise,
        );
        r.ms(100);
        final first = r.service.say(['uhu.a']);
        r.ms(100);
        final second = r.service.say(['uhu.b']);
        r.ms(1);
        expect(r.outcome(first), VoiceOutcome.dropped);
        expect(r.outcome(praise), isNull, reason: 'praise not cut');
        r.ms(800);
        expect(r.outcome(praise), VoiceOutcome.played);
        expect(r.service.isSpeaking, isTrue);
        expect(r.speaking, [true], reason: 'no gap between queued lines');
        r.ms(1001);
        expect(r.outcome(second), VoiceOutcome.played);
        expect(r.backend.spoken.map((s) => s.$1), [
          'Great job!',
          'Second line.',
        ]);
        expect(r.service.lastInstruction, ['uhu.b']);
      });
    });

    test('feedback < 1 s into an instruction is dropped, later it cuts in', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.long']));
        r.ms(500);
        final early = r.service.say(['uhu.hint'], kind: VoiceLineKind.feedback);
        expect(r.outcome(early), VoiceOutcome.dropped);
        r.ms(600);
        final late = r.service.say(['uhu.hint'], kind: VoiceLineKind.feedback);
        r.ms(1001);
        expect(r.outcome(late), VoiceOutcome.played);
      });
    });

    test('the same key within 500 ms is ignored', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.hint'], kind: VoiceLineKind.feedback));
        r.ms(300);
        final again = r.service.say(
          ['uhu.hint'],
          kind: VoiceLineKind.feedback,
        );
        expect(r.outcome(again), VoiceOutcome.dropped);
        r.ms(300);
        final later = r.service.say(
          ['uhu.hint'],
          kind: VoiceLineKind.feedback,
        );
        r.ms(1);
        expect(r.outcome(later), isNull, reason: 'playing');
      });
    });

    test('several keys play in order as one utterance', () {
      fakeAsync((async) {
        final r = _Rig(async);
        final f = r.service.say(['uhu.a', 'uhu.b']);
        r.ms(1001);
        expect(r.outcome(f), isNull);
        r.ms(1001);
        expect(r.outcome(f), VoiceOutcome.played);
        expect(r.backend.spoken, hasLength(2));
      });
    });

    test('stop stops at once and clears the queue', () {
      fakeAsync((async) {
        final r = _Rig(async);
        final p = r.service.say(['uhu.praise'], kind: VoiceLineKind.praise);
        final q = r.service.say(['uhu.a']);
        r.service.stop();
        r.ms(1);
        expect(r.outcome(p), VoiceOutcome.interrupted);
        expect(r.outcome(q), VoiceOutcome.dropped);
        expect(r.service.isSpeaking, isFalse);
        r.ms(5000);
        expect(r.backend.spoken, isEmpty);
      });
    });
  });

  group('repeat (lesson.md §8.2)', () {
    test('replays only the last remembered instruction', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(1100);
        unawaited(r.service.say(['uhu.b'], remember: false));
        r.ms(1100);
        unawaited(r.service.say(['uhu.praise'], kind: VoiceLineKind.praise));
        r.ms(1100);
        unawaited(r.service.say(['uhu.hint'], kind: VoiceLineKind.feedback));
        r.ms(1100);
        final f = r.service.repeatLast();
        r.ms(1001);
        expect(r.outcome(f), VoiceOutcome.played);
        expect(r.backend.spoken.last.$1, 'Bring the Beaver to the flag.');
      });
    });

    test('repeat interrupts praise and ignores the debounce', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(100);
        unawaited(r.service.repeatLast());
        r.ms(1);
        expect(r.backend.spoken, hasLength(2));
      });
    });

    test('reset forgets the instruction', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.service.reset();
        expect(r.outcome(r.service.repeatLast()), VoiceOutcome.dropped);
      });
    });
  });

  group('ducking and audio session (lesson.md §8.3, D-017)', () {
    test('SFX ducked while audible, restored 200 ms after the line', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(10);
        expect(r.sfx.duckChanges, [true]);
        expect(r.session.modes, [AudioSessionMode.voice]);
        r.ms(1000);
        expect(r.service.isSpeaking, isFalse);
        expect(r.sfx.duckChanges, [true]);
        r.ms(150);
        expect(r.sfx.duckChanges, [true]);
        r.ms(100);
        expect(r.sfx.duckChanges, [true, false]);
        expect(r.session.modes, [
          AudioSessionMode.voice,
          AudioSessionMode.ambient,
        ]);
      });
    });

    test('back-to-back lines keep the duck (no flapping)', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(1050);
        unawaited(r.service.say(['uhu.b']));
        r.ms(1400);
        expect(r.sfx.duckChanges, [true, false]);
      });
    });

    test('suspend (app hidden, D-020): stops now, session back to ambient', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(300);
        expect(r.session.modes, [AudioSessionMode.voice]);
        r.service.suspend();
        r.ms(1);
        expect(r.service.isSpeaking, isFalse);
        expect(r.backend.stops, greaterThan(0));
        expect(r.sfx.duckChanges, [true, false], reason: 'no unduck delay');
        expect(r.session.modes, [
          AudioSessionMode.voice,
          AudioSessionMode.ambient,
        ]);
        r.ms(1000);
        expect(r.sfx.duckChanges, [true, false]);
        expect(r.service.lastInstruction, ['uhu.a'], reason: 'Repeat works');
      });
    });

    test('while suspended nothing is said, even after 60 s (D-020)', () {
      fakeAsync((async) {
        final r = _Rig(async);
        r.service.suspend();
        expect(r.service.isSuspended, isTrue);
        final f = r.service.say(['uhu.a']);
        expect(r.outcome(f), VoiceOutcome.dropped);
        expect(r.outcome(r.service.repeatLast()), VoiceOutcome.dropped);
        r.ms(60000);
        expect(r.backend.spoken, isEmpty);
        expect(r.backend.played, isEmpty);
        expect(r.speaking, isEmpty);
        // Back in the foreground: Repeat plays the remembered instruction.
        r.service.resumeFromBackground();
        final again = r.service.repeatLast();
        r.ms(1001);
        expect(r.outcome(again), VoiceOutcome.played);
        expect(r.backend.spoken.single.$1, 'Bring the Beaver to the flag.');
      });
    });

    test('the session is voice before an audible line starts (iOS)', () {
      fakeAsync((async) {
        final session = _SlowSession();
        final backend = _Backend();
        final service = DefaultVoiceService(
          lines: Future.value(_lines),
          language: () => 'en',
          audio: backend,
          tts: backend,
          bundledAssets: () async => const {},
          sfx: FakeSfx(),
          session: AudioSessionCoordinator(session),
          simulateNoVoice: () => false,
        );
        unawaited(service.say(['uhu.a']));
        async.elapse(const Duration(milliseconds: 50));
        expect(backend.spoken, isEmpty, reason: 'session not switched yet');
        async.elapse(const Duration(milliseconds: 100));
        expect(session.modes, [AudioSessionMode.voice]);
        expect(backend.spoken, hasLength(1));
      });
    });

    test('isSpeaking stream', () {
      fakeAsync((async) {
        final r = _Rig(async);
        unawaited(r.service.say(['uhu.a']));
        r.ms(1100);
        expect(r.speaking, [true, false]);
      });
    });
  });

  test('voice lines parse: notes dropped, empty text = missing', () {
    final lines = VoiceLines.parse(
      '{"schemaVersion":1,"lines":{"uhu.x":{"en":"Hi","ru":"","notes":"n"}}}',
    );
    expect(lines.text('uhu.x', 'en'), 'Hi');
    expect(lines.text('uhu.x', 'ru'), isNull);
    expect(lines.text('uhu.x', 'notes'), isNull);
    expect(
      () => VoiceLines.parse('{"schemaVersion":2,"lines":{}}'),
      throwsFormatException,
    );
    expect(
      () => VoiceLines.parse('{"schemaVersion":1,"lines":{"x":{}}}'),
      throwsFormatException,
    );
  });

  test('the real voice_lines.json parses', () {
    // Read as it is at test time (maintained by localization).
    final lines = VoiceLines.parse(
      File(VoiceLines.bundleKey).readAsStringSync(),
    );
    expect(lines.keys, isNotEmpty);
    expect(lines.text('uhu.common.praise.1', 'en'), isNotNull);
  });
}
