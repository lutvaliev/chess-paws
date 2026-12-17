// az has no bundled audio and usually no device TTS voice (D-017): every
// lesson line must fall back to the silent path WITH its az text (junior
// subtitles / toddler pictogram), never to another language's voice, and
// must still take time so the lesson paces itself.
import 'dart:async';
import 'dart:io';

import 'package:chess_paws/core/voice/default_voice_service.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// TTS for en / ru only; records anything played or spoken.
class _Backend implements VoiceAudioBackend, TtsBackend {
  final played = <String>[];
  final spoken = <(String, String)>[];

  @override
  Future<bool> play(String bundlePath) async {
    played.add(bundlePath);
    return true;
  }

  @override
  Future<bool> isLanguageAvailable(String language) async =>
      language == 'en' || language == 'ru';

  @override
  Future<bool> speak(String text, String language) async {
    spoken.add((text, language));
    return true;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  final lines = VoiceLines.parse(File(VoiceLines.bundleKey).readAsStringSync());

  // Every key a shipped lesson can say.
  final lessonKeys = <String>{};
  for (final f in Directory('assets/content/lessons')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))) {
    final l = parseLesson(f.readAsStringSync(), source: f.path);
    lessonKeys
      ..addAll(l.intro)
      ..add(l.outro);
    for (final t in l.tasks) {
      if (t is WatchTask) lessonKeys.addAll(t.steps.map((s) => s.voice));
      final v = t.voice;
      if (v != null) {
        lessonKeys.add(v.instruction);
        for (final k in [v.hint, v.glowHint, v.success]) {
          if (k != null) lessonKeys.add(k);
        }
      }
    }
  }

  test('every lesson key has az text (the silent path has words)', () {
    expect(lessonKeys, isNotEmpty);
    final missing = [
      for (final k in lessonKeys)
        if (lines.text(k, 'az') == null) k,
    ];
    expect(missing, isEmpty);
  });

  test('az without voice: silent line with az text, simulated duration, '
      'never en / ru TTS or audio', () {
    fakeAsync((async) {
      final backend = _Backend();
      final service = DefaultVoiceService(
        lines: Future.value(lines),
        language: () => 'az',
        audio: backend,
        tts: backend,
        bundledAssets: () async => <String>{
          // Other languages' files exist; az has none.
          for (final k in lessonKeys) ...[
            'assets/audio/en/$k.m4a',
            'assets/audio/ru/$k.m4a',
          ],
        },
        sfx: FakeSfx(),
      );
      final seen = <VoiceLine>[];
      service.lineChanges.listen((l) {
        if (l != null) seen.add(l);
      });
      for (final k in lessonKeys) {
        VoiceOutcome? outcome;
        unawaited(service.say([k]).then((o) => outcome = o));
        async.elapse(const Duration(milliseconds: 10));
        final line = seen.last;
        expect(line.key, k);
        expect(line.audible, isFalse, reason: k);
        expect(line.text, lines.text(k, 'az'), reason: k);
        expect(
          line.duration,
          greaterThanOrEqualTo(const Duration(seconds: 2)),
          reason: '$k paces the lesson like a voice would',
        );
        async.elapse(line.duration!);
        expect(outcome, VoiceOutcome.unavailable, reason: k);
        // Past the 500 ms same-key debounce.
        async.elapse(const Duration(milliseconds: 600));
      }
      expect(backend.played, isEmpty);
      expect(backend.spoken, isEmpty);
    });
  });
}
