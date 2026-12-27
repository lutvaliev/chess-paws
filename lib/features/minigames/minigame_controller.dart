import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:flutter/foundation.dart';

/// Drives one mini-game level: voice, session, SFX, opponent delay.
class MinigameController extends ChangeNotifier {
  MinigameController({
    required this.level,
    required this.mode,
    required VoiceService voice,
    required SfxService sfx,
    required HapticsService haptics,
    this.onWon,
    this.onNaturalPause,
  }) : _voice = voice,
       _sfx = sfx,
       _haptics = haptics,
       _session = openSession(level, mode: mode) {
    _state = _session.state;
  }

  final MinigameLevel level;
  final AgeMode mode;
  final VoiceService _voice;
  final SfxService _sfx;
  final HapticsService _haptics;

  /// The level was won; called once per run, before anything is said.
  final void Function(int stars)? onWon;

  /// A soft retry is about to begin. Returns whether the activity ends here
  /// instead (the daily limit).
  final bool Function()? onNaturalPause;

  /// Completes when the reward and all its lines are done.
  Future<void> get told => _told.future;
  final _told = Completer<void>();

  /// Lines about new rewards, said after the outro. [onWon] sets it; it must
  /// never throw.
  Future<List<String>>? rewardLines;
  var _extraLines = const <String>[];
  Future<List<String>> _news = Future.value(const []);

  /// The latest Repeat of the reward, and whether one was really heard: that
  /// one takes over from the sequence that starts by itself.
  var _rewardRepeat = 0;
  var _repeatsHeard = 0;

  late final MinigameSession _session;
  late MinigameViewState _state;
  var _introIndex = 0;
  var _disposed = false;
  Timer? _opponentTimer;

  MinigameViewState get state => _state;
  MinigameSession get session => _session;

  Future<void> start() async {
    _introIndex = 0;
    await _playIntro();
  }

  Future<void> _playIntro() async {
    if (_introIndex < level.intro.length) {
      await _say(level.intro[_introIndex]);
      if (_disposed) return;
      _introIndex++;
      if (_introIndex < level.intro.length) {
        await _playIntro();
        return;
      }
    }
    _session.startPlaying();
    _push();
    await _speakState();
  }

  Future<void> repeat() async {
    if (_disposed) return;
    if (_state.phase == MinigamePhase.reward) {
      final repeat = ++_rewardRepeat;
      _repeatsHeard++;
      final known = _extraLines;
      final outcome = await _voice.say([level.outro, ...known]);
      // Ignored, e.g. because the same line has only just begun.
      if (outcome == VoiceOutcome.dropped) _repeatsHeard--;
      if (known.isNotEmpty || _cutShort(outcome)) return;
      // The reward was not known yet when Repeat was tapped.
      final extra = await _news;
      if (_disposed || repeat != _rewardRepeat || extra.isEmpty) return;
      await _voice.say(extra);
      return;
    }
    final key = _state.spokenKey ?? level.voice.instruction;
    await _say(key);
  }

  Future<void> onMove(Move move) async {
    if (_state.phase != MinigamePhase.playing || !_state.moveMode) return;
    final result = _session.onMove(move);
    // Scheduled before any voice await: the reply must not wait for Uhu.
    if (!result.won && _session.state.opponentThinking) _scheduleOpponent();
    await _handle(result);
  }

  Future<void> onTap(Square square) async {
    if (_state.phase != MinigamePhase.playing || !_state.tapMode) return;
    await _handle(_session.onTap(square));
  }

  Future<void> onCount(int value) async {
    if (_state.phase != MinigamePhase.playing || !_state.countMode) return;
    await _handle(_session.onCount(value));
  }

  Future<void> onIllegal() async {
    if (_state.phase != MinigamePhase.playing) return;
    await _handle(_session.onIllegal());
  }

  void softRetry() {
    if (_disposed || (onNaturalPause?.call() ?? false)) return;
    _opponentTimer?.cancel();
    _session.softReset();
    _push();
    unawaited(_speakState());
  }

  void _scheduleOpponent() {
    _opponentTimer?.cancel();
    _opponentTimer = Timer(const Duration(milliseconds: 700), () async {
      if (_disposed) return;
      final move = _session.pickOpponentMove();
      if (move == null) return;
      final result = _session.applyOpponentMove(move);
      await _handle(result);
      if (result.softLost) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        softRetry();
      }
    });
  }

  Future<void> _handle(MinigameStepResult result) async {
    if (_disposed) return;
    _cue(result.cue);
    if (result.won) {
      // Reward opens before any await so a second tap cannot win twice or
      // add misses, and progress is saved even if the child leaves now.
      final praise = _session.state.spokenKey;
      final stars = _session.starsFor(mode: mode);
      _session.showReward(stars);
      _push();
      onWon?.call(stars);
      _news = (rewardLines ?? Future.value(const <String>[])).then(
        (lines) => _extraLines = lines,
      );
      await _celebrate(praise);
      _told.complete();
      return;
    }
    _push();
    // A good step needs no words: repeating the instruction after every move
    // is tiring, and the Repeat button is there for it.
    final key = _state.spokenKey;
    if (key != null && (result.softLost || result.cue == MinigameCue.miss)) {
      await _say(key, kind: VoiceLineKind.feedback);
    } else if (key != null && result.newTask) {
      await _say(key);
    }
  }

  /// A line the child asks for meanwhile (Repeat, a reward card) ends this
  /// sequence instead of being talked over.
  Future<void> _celebrate(String? praise) async {
    if (praise != null &&
        await _say(praise, kind: VoiceLineKind.praise) ==
            VoiceOutcome.interrupted) {
      return;
    }
    // A Repeat tapped during the praise has the outro already.
    if (_disposed || _repeatsHeard > 0) return;
    final outro = await _say(level.outro);
    if (_cutShort(outro)) return;
    final extra = await _news;
    if (_disposed || _repeatsHeard > 0) return;
    if (extra.isNotEmpty) await _voice.say(extra);
  }

  void _cue(MinigameCue? cue) {
    if (cue == null) return;
    switch (cue) {
      case MinigameCue.select:
        _sfx.play(Sfx.select);
        _haptics.play(Haptic.selection);
      case MinigameCue.move:
        _sfx.play(Sfx.move);
        _haptics.play(Haptic.light);
      case MinigameCue.capture:
        _sfx.play(Sfx.capture);
        _haptics.play(Haptic.medium);
      case MinigameCue.found:
        _sfx.play(Sfx.lessonFound);
        _haptics.play(Haptic.light);
      case MinigameCue.miss:
        _sfx.play(Sfx.wiggle);
        _haptics.play(Haptic.light);
      case MinigameCue.success:
        _sfx.play(Sfx.lessonTaskDone);
        _haptics.play(Haptic.medium);
      case MinigameCue.star:
        _sfx.play(Sfx.lessonStar1);
      case MinigameCue.softReset:
        _sfx.play(Sfx.returnHome);
    }
  }

  /// Another line took over. (Without a voice a line ends as `unavailable`:
  /// that is a normal end.)
  static bool _cutShort(VoiceOutcome outcome) =>
      outcome == VoiceOutcome.interrupted || outcome == VoiceOutcome.dropped;

  Future<void> _speakState() async {
    final key = _state.spokenKey;
    if (key != null) await _say(key);
  }

  Future<VoiceOutcome> _say(
    String key, {
    VoiceLineKind kind = VoiceLineKind.instruction,
  }) async {
    if (_disposed) return VoiceOutcome.dropped;
    return _voice.say([key], kind: kind);
  }

  /// The child leaves the level: Uhu goes quiet at once and nothing more
  /// happens. Separate from [dispose], which runs only after the route
  /// transition, when the next screen may already be speaking.
  void leave() {
    if (_disposed) return;
    _disposed = true;
    _opponentTimer?.cancel();
    _voice.stop();
  }

  void _push() {
    if (_disposed) return;
    _state = _session.state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _opponentTimer?.cancel();
    super.dispose();
  }
}
