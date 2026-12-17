import 'dart:async';

import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_service.dart';

/// The app's [VoiceService] (contract: docs/ux/lesson.md §8, D-008, D-017).
///
/// Per line: the recorded file `assets/audio/{lang}/{key}.m4a` if it is in
/// the bundle, else TTS if the text exists in the current language and the
/// device has a voice for it, else nothing audible ("unavailable": the UI
/// shows the bubble for the simulated duration). Another language's voice
/// is never used.
class DefaultVoiceService implements VoiceService {
  DefaultVoiceService({
    required Future<VoiceLines> lines,
    required String Function() language,
    required VoiceAudioBackend audio,
    required TtsBackend tts,
    required BundledAssets bundledAssets,
    required SfxService sfx,
    AudioSessionCoordinator? session,
    bool Function()? simulateNoVoice,
    DateTime Function()? now,
    VoiceTimerFactory? timer,
    void Function(String message)? warn,
  }) : _lines = lines,
       _language = language,
       _audio = audio,
       _tts = tts,
       _bundled = bundledAssets,
       _sfx = sfx,
       _session = session,
       _simulateNoVoice = simulateNoVoice ?? _never,
       _now = now ?? DateTime.now,
       _timer = timer ?? Timer.new,
       _warn = warn ?? _ignore;

  static bool _never() => false;
  static void _ignore(String _) {}

  /// Same key again within this window is ignored.
  static const debounce = Duration(milliseconds: 500);

  /// Feedback is dropped while an instruction is younger than this.
  static const instructionShield = Duration(seconds: 1);

  /// Effects stay ducked this long after a line ends.
  static const unduckDelay = Duration(milliseconds: 200);

  final Future<VoiceLines> _lines;
  final String Function() _language;
  final VoiceAudioBackend _audio;
  final TtsBackend _tts;
  final BundledAssets _bundled;
  final SfxService _sfx;
  final AudioSessionCoordinator? _session;
  final bool Function() _simulateNoVoice;
  final DateTime Function() _now;
  final VoiceTimerFactory _timer;
  final void Function(String message) _warn;

  final _speaking = StreamController<bool>.broadcast(sync: true);
  final _lineChanges = StreamController<VoiceLine?>.broadcast(sync: true);

  Future<Set<String>>? _assets;
  _Utterance? _current;
  _Utterance? _queued;
  List<String>? _lastInstruction;
  String? _lastKey;
  DateTime? _lastKeyAt;
  VoiceLine? _line;
  var _isSpeaking = false;
  var _ducked = false;
  Timer? _unduckTimer;
  var _disposed = false;
  var _suspended = false;
  Future<void>? _sessionReady;

  @override
  bool get isSpeaking => _isSpeaking;

  @override
  Stream<bool> get speakingChanges => _speaking.stream;

  @override
  VoiceLine? get currentLine => _line;

  @override
  Stream<VoiceLine?> get lineChanges => _lineChanges.stream;

  @override
  List<String>? get lastInstruction => _lastInstruction;

  @override
  Future<VoiceOutcome> say(
    List<String> keys, {
    VoiceLineKind kind = VoiceLineKind.instruction,
    bool remember = true,
  }) {
    if (keys.isEmpty || _disposed) return Future.value(VoiceOutcome.dropped);
    if (_suspended) {
      // In the background nothing is spoken (D-020); Repeat still knows
      // the instruction when the app is back.
      if (kind == VoiceLineKind.instruction && remember) {
        _lastInstruction = List.unmodifiable(keys);
      }
      return Future.value(VoiceOutcome.dropped);
    }
    final now = _now();
    final lastAt = _lastKeyAt;
    if (keys.first == _lastKey &&
        lastAt != null &&
        now.difference(lastAt) < debounce) {
      return Future.value(VoiceOutcome.dropped);
    }
    final current = _current;
    if (current != null &&
        kind == VoiceLineKind.feedback &&
        current.kind == VoiceLineKind.instruction &&
        now.difference(current.startedAt) < instructionShield) {
      return Future.value(VoiceOutcome.dropped);
    }
    _lastKey = keys.first;
    _lastKeyAt = now;
    final request = _Utterance(List.unmodifiable(keys), kind);
    if (kind == VoiceLineKind.instruction && remember) {
      _lastInstruction = request.keys;
    }
    if (current != null &&
        current.kind == VoiceLineKind.praise &&
        kind == VoiceLineKind.instruction) {
      _queued?.finish(VoiceOutcome.dropped);
      _queued = request;
      return request.done.future;
    }
    if (kind == VoiceLineKind.instruction) {
      _queued?.finish(VoiceOutcome.dropped);
      _queued = null;
    }
    _interruptCurrent();
    _start(request);
    return request.done.future;
  }

  @override
  Future<VoiceOutcome> repeatLast() {
    final keys = _lastInstruction;
    if (keys == null || _disposed || _suspended) {
      return Future.value(VoiceOutcome.dropped);
    }
    _queued?.finish(VoiceOutcome.dropped);
    _queued = null;
    _interruptCurrent();
    _lastKey = keys.first;
    _lastKeyAt = _now();
    final request = _Utterance(keys, VoiceLineKind.instruction);
    _start(request);
    return request.done.future;
  }

  @override
  void stop() {
    _queued?.finish(VoiceOutcome.dropped);
    _queued = null;
    _interruptCurrent();
    _setLine(null);
    _setSpeaking(speaking: false);
    _scheduleUnduck();
  }

  @override
  void reset() {
    stop();
    _lastInstruction = null;
    _lastKey = null;
    _lastKeyAt = null;
  }

  /// The app went to the background (hidden / paused, D-020): stop the
  /// line, clear the queue, and give the audio session back to `ambient`
  /// (iOS) / release focus (Android) right away instead of after the
  /// usual unduck delay. The last instruction is kept for Repeat.
  void suspend() {
    if (_disposed) return;
    _suspended = true;
    stop();
    _unduckTimer?.cancel();
    if (_ducked) _unduck();
  }

  /// The app is visible again: lines may play (they stay dropped while
  /// [suspend]ed — defence in depth against a timer that fires in the
  /// background).
  void resumeFromBackground() => _suspended = false;

  /// Whether the app is in the background (see [suspend]).
  bool get isSuspended => _suspended;

  /// Releases streams and timers.
  void dispose() {
    stop();
    _unduckTimer?.cancel();
    if (_ducked) _unduck();
    _disposed = true;
    unawaited(_speaking.close());
    unawaited(_lineChanges.close());
  }

  void _interruptCurrent() {
    final current = _current;
    if (current == null) return;
    _current = null;
    current.finish(VoiceOutcome.interrupted);
    if (current.audibleNow) {
      unawaited(_audio.stop());
      unawaited(_tts.stop());
    }
  }

  void _start(_Utterance u) {
    _current = u;
    u.startedAt = _now();
    _setSpeaking(speaking: true);
    unawaited(_run(u));
  }

  Future<void> _run(_Utterance u) async {
    var heard = false;
    for (final key in u.keys) {
      if (u.isFinished) return;
      final resolved = await _resolve(key);
      if (u.isFinished) return;
      final audible = resolved.canPlay;
      _setLine(
        VoiceLine(
          key: key,
          kind: u.kind,
          text: resolved.text,
          audible: audible,
          duration: audible ? null : simulatedLineDuration(resolved.text),
        ),
      );
      if (audible) {
        _duck();
        // iOS: the session must be `playback` before the line starts, or
        // the silent switch mutes it (D-017).
        await _sessionReady;
        if (u.isFinished) return;
        u.audibleNow = true;
        final ok = await resolved.play!();
        u.audibleNow = false;
        if (u.isFinished) return;
        if (ok) {
          heard = true;
          continue;
        }
        // The file / TTS failed mid-way: keep the pacing like no voice.
        _setLine(
          VoiceLine(
            key: key,
            kind: u.kind,
            text: resolved.text,
            audible: false,
            duration: simulatedLineDuration(resolved.text),
          ),
        );
      }
      await _wait(u, simulatedLineDuration(resolved.text));
    }
    if (u.isFinished) return;
    _current = null;
    u.finish(heard ? VoiceOutcome.played : VoiceOutcome.unavailable);
    final next = _queued;
    _queued = null;
    if (next != null && !next.isFinished) {
      _start(next);
      return;
    }
    _setLine(null);
    _setSpeaking(speaking: false);
    _scheduleUnduck();
  }

  Future<void> _wait(_Utterance u, Duration d) {
    final c = Completer<void>();
    final t = _timer(d, () {
      if (!c.isCompleted) c.complete();
    });
    u.onFinish = () {
      t.cancel();
      if (!c.isCompleted) c.complete();
    };
    return c.future;
  }

  Future<_Resolved> _resolve(String key) async {
    final language = _language();
    VoiceLines lines;
    try {
      lines = await _lines;
    } on Object catch (e) {
      _warn('Voice: voice lines unavailable: $e');
      lines = VoiceLines.empty;
    }
    final text = lines.text(key, language);
    if (!lines.contains(key)) _warn('Voice: unknown key $key');
    if (_simulateNoVoice()) return _Resolved(text);
    final path = 'assets/audio/$language/$key.m4a';
    final assets = await (_assets ??= _bundled());
    if (assets.contains(path)) {
      return _Resolved(text, play: () => _audio.play(path));
    }
    if (text == null) {
      _warn('Voice: no $language text for $key');
      return _Resolved(text);
    }
    if (await _tts.isLanguageAvailable(language)) {
      return _Resolved(text, play: () => _tts.speak(text, language));
    }
    return _Resolved(text);
  }

  void _duck() {
    _unduckTimer?.cancel();
    _unduckTimer = null;
    if (_ducked) return;
    _ducked = true;
    _sfx.setDucked(ducked: true);
    _sessionReady = _session?.beginVoice();
  }

  void _scheduleUnduck() {
    if (!_ducked) return;
    _unduckTimer?.cancel();
    _unduckTimer = _timer(unduckDelay, _unduck);
  }

  void _unduck() {
    _unduckTimer = null;
    if (!_ducked) return;
    _ducked = false;
    _sfx.setDucked(ducked: false);
    unawaited(_session?.endVoice());
  }

  void _setSpeaking({required bool speaking}) {
    if (_isSpeaking == speaking || _disposed) return;
    _isSpeaking = speaking;
    _speaking.add(speaking);
  }

  void _setLine(VoiceLine? line) {
    if (_disposed || identical(_line, line)) return;
    _line = line;
    _lineChanges.add(line);
  }
}

class _Utterance {
  _Utterance(this.keys, this.kind);

  final List<String> keys;
  final VoiceLineKind kind;
  final done = Completer<VoiceOutcome>();
  DateTime startedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool audibleNow = false;
  void Function()? onFinish;

  bool get isFinished => done.isCompleted;

  void finish(VoiceOutcome outcome) {
    if (done.isCompleted) return;
    done.complete(outcome);
    onFinish?.call();
    onFinish = null;
  }
}

class _Resolved {
  const _Resolved(this.text, {this.play});

  final String? text;
  final Future<bool> Function()? play;

  bool get canPlay => play != null;
}
