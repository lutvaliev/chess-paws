/// Voice contract shared by screens and engines (docs/ux/lesson.md §8).
/// Pure Dart: no Flutter imports, so engines using it stay unit-testable.
library;

import 'dart:async';

/// What a line is for; decides interruption and queueing (lesson.md §8.1).
enum VoiceLineKind {
  /// Map guidance, intro, task instruction, reward choice. Becomes the
  /// "last instruction" for Repeat unless told otherwise.
  instruction,

  /// Hint, glow hint, encouragement, locked / ask-a-grown-up.
  feedback,

  /// Task praise, lesson-done praise, star moments.
  praise,
}

/// How a request ended.
enum VoiceOutcome {
  /// At least one line was heard (recorded audio or TTS).
  played,

  /// Nothing could be heard (no file, no TTS voice for the language, no
  /// text, or "simulate no voice"). The line still "ran" for its simulated
  /// duration so pacing stays the same (lesson.md §8.4).
  unavailable,

  /// Cut off by a newer line or by [VoiceService.stop].
  interrupted,

  /// Never started: debounced, feedback during a fresh instruction, or a
  /// queued instruction replaced by a newer one.
  dropped,
}

/// The line currently "playing" (audible or simulated), for Uhu's bubble,
/// subtitles and the talking animation.
final class VoiceLine {
  const VoiceLine({
    required this.key,
    required this.kind,
    required this.text,
    required this.audible,
    required this.duration,
  });

  final String key;
  final VoiceLineKind kind;

  /// Text in the current language, or `null` if there is none (then the
  /// UI shows only a pictogram, never another language).
  final String? text;

  /// `false` → show the no-voice bubble (pictogram; junior also text) and
  /// let Uhu point instead of talking.
  final bool audible;

  /// Simulated duration when not [audible]; `null` when audible (the real
  /// length is unknown in advance).
  final Duration? duration;

  @override
  String toString() => 'VoiceLine($key, audible: $audible)';
}

/// Uhu's voice: one channel, rules from docs/ux/lesson.md §8.1.
///
/// 1. A new line interrupts the current one (short fade-out), except:
/// 2. an instruction requested while praise plays is queued (queue of one,
///    latest wins) and starts when the praise ends;
/// 3. feedback requested < 1 s after an instruction started is dropped;
/// 4. [stop] stops immediately and clears the queue;
/// 5. the same key requested again within 500 ms is ignored.
///
/// While a line is audible, sound effects are ducked to 40 % (restored
/// 200 ms after the line ends) and the iOS session is switched to the
/// voice mode (D-017).
abstract interface class VoiceService {
  /// Plays [keys] in order as one utterance (e.g. a two-line intro). The
  /// future completes when it ends (never throws).
  ///
  /// [remember]: an instruction becomes the target of [repeatLast]
  /// (`false` for idle replays and other re-plays).
  Future<VoiceOutcome> say(
    List<String> keys, {
    VoiceLineKind kind = VoiceLineKind.instruction,
    bool remember = true,
  });

  /// Replays the last remembered instruction from the beginning,
  /// interrupting anything (never praise or feedback). Completes with
  /// [VoiceOutcome.dropped] if there is none.
  Future<VoiceOutcome> repeatLast();

  /// Keys of the last remembered instruction, or `null`.
  List<String>? get lastInstruction;

  /// Stops the current line and clears the queue (leaving a screen).
  void stop();

  /// [stop] and forget the last instruction (a new screen starts).
  void reset();

  /// Whether a line is active (audible or simulated).
  bool get isSpeaking;

  /// Emits on every change of [isSpeaking].
  Stream<bool> get speakingChanges;

  /// The active line, or `null`.
  VoiceLine? get currentLine;

  /// Emits the active line when one starts, `null` when the channel goes
  /// quiet.
  Stream<VoiceLine?> get lineChanges;
}

/// Simulated length of a line that cannot be heard (lesson.md §8.4):
/// `max(2 s, 60 ms × characters)`.
Duration simulatedLineDuration(String? text) {
  final ms = 60 * (text?.length ?? 0);
  return Duration(milliseconds: ms < 2000 ? 2000 : ms);
}

/// Creates a timer; injectable so tests can control time.
typedef VoiceTimerFactory =
    Timer Function(Duration duration, void Function() callback);
