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
  final void Function(int stars)? onWon;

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
    if (_disposed) return;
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
      if (praise != null) await _say(praise, kind: VoiceLineKind.praise);
      if (_disposed) return;
      await _say(level.outro);
      return;
    }
    _push();
    // A good step needs no words: repeating the instruction after every move
    // is tiring, and the Repeat button is there for it.
    final key = _state.spokenKey;
    if (key != null && (result.softLost || result.cue == MinigameCue.miss)) {
      await _say(key, kind: VoiceLineKind.feedback);
    }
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

  Future<void> _speakState() async {
    final key = _state.spokenKey;
    if (key != null) await _say(key);
  }

  Future<void> _say(
    String key, {
    VoiceLineKind kind = VoiceLineKind.instruction,
  }) async {
    if (_disposed) return;
    await _voice.say([key], kind: kind);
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
