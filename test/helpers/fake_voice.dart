import 'dart:async';

import 'package:chess_paws/core/voice/voice_service.dart';

/// One `say` request recorded by [FakeVoice].
typedef SaidLine = ({List<String> keys, VoiceLineKind kind, bool remember});

/// A [VoiceService] that "speaks" every key for [lineDuration] using real
/// `Timer`s (drive it with `fakeAsync`). A new line interrupts the current
/// one; no queue or drop rules (those are tested on DefaultVoiceService).
class FakeVoice implements VoiceService {
  FakeVoice({
    this.lineDuration = const Duration(seconds: 1),
    this.audible = true,
    this.texts = const {},
  });

  final Duration lineDuration;

  /// `false` → every line is reported as not heard (no-voice path).
  bool audible;

  /// Subtitle text per key (default: the key itself).
  final Map<String, String> texts;
  final _lines = StreamController<VoiceLine?>.broadcast(sync: true);
  VoiceLine? _currentLine;
  final said = <SaidLine>[];
  int repeats = 0;
  int stops = 0;

  final _speaking = StreamController<bool>.broadcast(sync: true);
  Completer<VoiceOutcome>? _current;
  Timer? _timer;
  List<String>? _last;
  var _isSpeaking = false;

  /// Every key requested, in order.
  List<String> get keys => [for (final s in said) ...s.keys];

  @override
  Future<VoiceOutcome> say(
    List<String> keys, {
    VoiceLineKind kind = VoiceLineKind.instruction,
    bool remember = true,
  }) {
    said.add((keys: keys, kind: kind, remember: remember));
    if (kind == VoiceLineKind.instruction && remember) _last = keys;
    return _start(keys);
  }

  Future<VoiceOutcome> _start(List<String> keys) {
    _interrupt();
    final c = _current = Completer<VoiceOutcome>();
    final kind = said.isEmpty ? VoiceLineKind.instruction : said.last.kind;
    _currentLine = VoiceLine(
      key: keys.first,
      kind: kind,
      text: texts[keys.first] ?? keys.first,
      audible: audible,
      duration: audible ? null : lineDuration * keys.length,
    );
    _lines.add(_currentLine);
    _set(speaking: true);
    final heard = audible;
    _timer = Timer(lineDuration * keys.length, () {
      _current = null;
      _set(speaking: false);
      // As the real service: nothing was heard.
      c.complete(heard ? VoiceOutcome.played : VoiceOutcome.unavailable);
    });
    return c.future;
  }

  void _interrupt() {
    _timer?.cancel();
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(VoiceOutcome.interrupted);
  }

  void _set({required bool speaking}) {
    if (_isSpeaking == speaking) return;
    _isSpeaking = speaking;
    _speaking.add(speaking);
  }

  @override
  Future<VoiceOutcome> repeatLast() {
    repeats++;
    final last = _last;
    if (last == null) return Future.value(VoiceOutcome.dropped);
    said.add((keys: last, kind: VoiceLineKind.instruction, remember: true));
    return _start(last);
  }

  @override
  List<String>? get lastInstruction => _last;

  @override
  void stop() {
    stops++;
    _interrupt();
    _set(speaking: false);
  }

  @override
  void reset() {
    stop();
    _last = null;
  }

  @override
  bool get isSpeaking => _isSpeaking;

  @override
  Stream<bool> get speakingChanges => _speaking.stream;

  @override
  VoiceLine? get currentLine => _currentLine;

  @override
  Stream<VoiceLine?> get lineChanges => _lines.stream;
}
