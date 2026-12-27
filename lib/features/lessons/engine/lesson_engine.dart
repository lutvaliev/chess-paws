import 'dart:async';
import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/features/lessons/engine/lesson_state.dart';
import 'package:chess_paws/features/lessons/engine/lesson_voice_keys.dart';
import 'package:chess_paws/features/lessons/engine/task_runtime.dart';

export 'package:chess_paws/features/lessons/engine/lesson_state.dart';

/// Timings of the lesson flow (docs/ux/lesson.md, D-018). Injectable so
/// tests (and later a reduced-motion variant) can change them.
final class LessonTimings {
  const LessonTimings({
    this.instructionGate = const Duration(seconds: 4),
    this.toddlerIdleReplay = const Duration(seconds: 12),
    this.toddlerIdleGlow = const Duration(seconds: 20),
    this.juniorIdleReplay = const Duration(seconds: 20),
    this.playIdle = const Duration(seconds: 10),
    this.successHold = const Duration(milliseconds: 1200),
    this.demoGlide = const Duration(milliseconds: 600),
    this.demoPause = const Duration(milliseconds: 600),
    this.demoAdvance = const Duration(milliseconds: 800),
    this.animationTimeout = const Duration(milliseconds: 1500),
    this.resumeDelay = const Duration(milliseconds: 500),
    this.rewardVoiceDelay = const Duration(milliseconds: 1500),
  });

  /// Toddler: the board stays disabled until the instruction ends or this.
  final Duration instructionGate;

  /// Toddler idle: replay the instruction after this.
  final Duration toddlerIdleReplay;

  /// Toddler idle: then turn on the glow after this.
  final Duration toddlerIdleGlow;

  /// Junior idle: one instruction replay after this; no glow.
  final Duration juniorIdleReplay;

  /// Intro: `tap_play` after this with Play visible and no touch.
  final Duration playIdle;

  /// Success celebration before the next task.
  final Duration successHold;

  /// Demo paw cursor glide (to the piece, then to the target).
  final Duration demoGlide;

  /// Pause after each demo move.
  final Duration demoPause;

  /// Auto-advance after a demo.
  final Duration demoAdvance;

  /// Safety net when the board never reports the end of a move animation.
  final Duration animationTimeout;

  /// Replay of the instruction after the app returns to the foreground.
  final Duration resumeDelay;

  /// Reward: stars fly in before Uhu speaks.
  final Duration rewardVoiceDelay;
}

/// Creates timers; injectable so tests control time.
typedef LessonTimerFactory =
    Timer Function(Duration duration, void Function() callback);

/// Runs one lesson from data: intro → tasks → reward
/// (docs/content/LESSON_SCHEMA.md, docs/ux/lesson.md, D-013, D-018).
///
/// Pure logic, no widgets. The screen renders [state] (pushed through
/// `onState` on every change), maps `onCue` effects to sound / sparkle,
/// and forwards board events: [onMove], [onIllegalAttempt],
/// [onSquareTap], [onPieceHasNoMoves], [onMoveAnimationEnd], plus
/// [onTouch] for any touch on the screen, [play], [repeat], [pause],
/// [resume] and [dispose].
///
/// Voice goes through [VoiceService]; the engine waits for lines to end
/// to pace the flow (instruction gate, idle timers, demos).
class LessonEngine {
  LessonEngine({
    required this.lesson,
    required this.ageMode,
    required VoiceService voice,
    required void Function(LessonState state) onState,
    required void Function(LessonCue cue) onCue,
    this.isReplay = false,
    this.coordinatesSetting = false,
    bool Function()? nextLessonAvailable,
    List<String> Function()? rewardLines,
    bool Function()? limitReached,
    bool Function()? wantsBreak,
    bool Function()? onTaskBreak,
    void Function()? onRewardTold,
    this.timings = const LessonTimings(),
    Random? random,
    LessonTimerFactory? timer,
  }) : _voice = voice,
       _onState = onState,
       _onCue = onCue,
       _nextLessonAvailable = nextLessonAvailable ?? _no,
       _rewardLines = rewardLines ?? _none,
       _limitReached = limitReached ?? _no,
       _wantsBreak = wantsBreak ?? _no,
       _onTaskBreak = onTaskBreak ?? _no,
       _onRewardTold = onRewardTold,
       _random = random ?? Random(),
       _timer = timer ?? Timer.new,
       _state = LessonState(
         phase: LessonPhase.intro,
         taskIndex: 0,
         taskCount: lesson.tasks.length,
         completedTasks: 0,
       );

  static bool _no() => false;
  static List<String> _none() => const [];

  final Lesson lesson;
  final AgeMode ageMode;

  /// The lesson was completed before (toddler: Play shows at once).
  final bool isReplay;

  /// Junior "show coordinates" user setting (`showCoordinates: auto`).
  final bool coordinatesSetting;
  final LessonTimings timings;

  final VoiceService _voice;
  final void Function(LessonState state) _onState;
  final void Function(LessonCue cue) _onCue;
  final bool Function() _nextLessonAvailable;

  /// Lines about new rewards, said between the outro and the choice.
  final List<String> Function() _rewardLines;

  /// The daily limit is reached: the reward offers nothing to play next.
  final bool Function() _limitReached;

  /// The next pause between tasks should be reported to [_onTaskBreak].
  final bool Function() _wantsBreak;

  /// A task is solved, its praise has ended and another task would follow.
  /// `true` = the lesson ends here instead (parent_zone.md §10.3).
  final bool Function() _onTaskBreak;

  /// Stars, new rewards and praise are done.
  final void Function()? _onRewardTold;
  final Random _random;
  final LessonTimerFactory _timer;

  LessonState _state;

  /// The latest snapshot.
  LessonState get state => _state;

  bool get _toddler => ageMode == AgeMode.toddler;

  // Flow bookkeeping. Every async flow captures [_gen] and stops when it
  // changes (new task, repeat, pause, dispose).
  var _gen = 0;
  var _disposed = false;
  var _paused = false;
  var _started = false;
  StreamSubscription<bool>? _speakingSub;
  final Map<Timer, Completer<bool>> _sleeps = {};
  Timer? _gateTimer;
  Timer? _idleTimer;
  Completer<void>? _animationEnd;

  // Lesson-wide.
  LessonPhase _phase = LessonPhase.intro;
  var _taskIndex = 0;
  var _completed = 0;
  var _hintPoints = 0;
  var _playVisible = false;
  var _playIdleDone = false;
  int? _lastPraise;
  LessonResult? _result;
  var _rewardVoiceStarted = false;

  /// No line about what to play next; decided when the reward opens.
  var _homeOnly = false;

  // Per task.
  Position? _position;
  Move? _lastMove;
  var _enabled = false;
  Set<Square> _glow = const {};
  Set<Square> _decoCarrots = const {};
  List<Square> _highlights = const [];
  PieceSet _pieces = PieceSet.animals;
  Square? _demoCursor;
  TapTaskRuntime? _tap;
  MoveTaskRuntime? _move;
  var _stepMistakes = 0;
  var _encourageIndex = 0;
  var _cantMoveSaid = false;
  var _awaitingInput = false;
  var _idleStage = 0;
  var _dozing = false;

  LessonTask? get _task =>
      _taskIndex < lesson.tasks.length ? lesson.tasks[_taskIndex] : null;

  // ---------------------------------------------------------------------
  // Public API

  /// Starts the intro. Call once.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _speakingSub = _voice.speakingChanges.listen(_onSpeakingChanged);
    unawaited(_runIntro(++_gen));
  }

  /// The Play button: skips the rest of the intro and starts task 1.
  void play() {
    if (_disposed || _phase != LessonPhase.intro || !_playVisible) return;
    _voice.stop();
    _startTask(0);
  }

  /// Repeat button / tap on Uhu (lesson.md §8.2).
  void repeat() {
    if (_disposed || _paused) return;
    _touchReset();
    switch (_phase) {
      case LessonPhase.task when _task is WatchTask:
        _voice.stop();
        _startTask(_taskIndex);
      case LessonPhase.reward when _homeOnly:
        unawaited(_voice.say(_praiseLines(), kind: VoiceLineKind.praise));
      case LessonPhase.intro || LessonPhase.task || LessonPhase.reward:
        unawaited(_voice.repeatLast());
      case LessonPhase.celebrating:
        break;
    }
  }

  /// Any touch on the lesson screen: resets idle help, wakes Uhu.
  void onTouch() {
    if (_disposed) return;
    _touchReset();
  }

  /// A move accepted by the board (it already passed `acceptMove`).
  void onMove(Move move) {
    final runtime = _move;
    if (_disposed || _phase != LessonPhase.task || runtime == null) return;
    if (!runtime.position.isLegal(move) || !runtime.accepts(move)) return;
    _touchReset();
    final step = runtime.play(move);
    _position = runtime.position;
    _lastMove = move;
    _collectDecorationCarrot(move.to);
    final carrot = step.collectedCarrot;
    if (carrot != null) _onCue(CueCarrotCollected(carrot));
    final captured = step.capturedTarget;
    if (captured != null && !step.solved) _onCue(CueFound(captured));
    _stepMistakes = 0;
    _glow = const {};
    if (step.solved) {
      _succeed({move.to}, move.to);
    } else {
      _emit();
    }
  }

  /// An illegal attempt or a move rejected by `acceptMove`: a mistake in
  /// move tasks.
  void onIllegalAttempt(Square from, Square to) {
    if (_disposed || _phase != LessonPhase.task || _move == null) return;
    _touchReset();
    _mistake();
  }

  /// A square tap in tap mode.
  void onSquareTap(Square square) {
    final runtime = _tap;
    if (_disposed ||
        _phase != LessonPhase.task ||
        runtime == null ||
        !_enabled) {
      return;
    }
    _touchReset();
    switch (runtime.tap(square)) {
      case TapOutcome.neutral:
        break;
      case TapOutcome.alreadyFound:
        _onCue(CueTwinkle(square));
      case TapOutcome.found:
        _onCue(CueFound(square));
        _stepMistakes = 0;
        _glow = const {};
        _emit();
      case TapOutcome.solved:
        if (runtime.all) _onCue(CueFound(square));
        final task = _task;
        _succeed(
          runtime.all ? runtime.found : {square},
          task is WhereCanGoTask ? task.piece : null,
        );
      case TapOutcome.miss:
        _onCue(CueMiss(square));
        _mistake();
    }
  }

  /// An own piece with no legal move was touched (never a mistake).
  void onPieceHasNoMoves(Square square) {
    if (_disposed || _phase != LessonPhase.task) return;
    _touchReset();
    if (_cantMoveSaid) return;
    _cantMoveSaid = true;
    unawaited(
      _voice.say([LessonVoiceKeys.cantMove], kind: VoiceLineKind.feedback),
    );
  }

  /// The board finished animating a move (`ChessBoard.onMoveAnimationEnd`).
  void onMoveAnimationEnd(Move move) {
    final end = _animationEnd;
    if (end != null && !end.isCompleted) end.complete();
  }

  /// App went to the background: voice stops, timers pause.
  void pause() {
    if (_disposed || _paused || !_started) return;
    _paused = true;
    _gen++;
    _cancelTimers();
    _voice.stop();
  }

  /// Back in the foreground: the current instruction is replayed.
  void resume() {
    if (_disposed || !_paused) return;
    _paused = false;
    final gen = ++_gen;
    switch (_phase) {
      case LessonPhase.intro:
        _playVisible = true;
        _emit();
        unawaited(_replayAfterResume(gen));
      case LessonPhase.task:
        if (_task is WatchTask) {
          _startTask(_taskIndex);
          return;
        }
        _enabled = true;
        _awaitingInput = true;
        _emit();
        unawaited(_replayAfterResume(gen));
      case LessonPhase.celebrating:
        _startTask(_taskIndex + 1);
      case LessonPhase.reward:
        // The stars / outro / choice lines were cut by the pause: play
        // them now if they never started, else replay the choice line.
        if (_rewardVoiceStarted) {
          if (!_homeOnly) unawaited(_replayAfterResume(gen));
        } else {
          unawaited(_rewardVoice(gen));
        }
    }
  }

  /// Stops everything (leaving the screen). Nothing is saved for a
  /// half-done lesson.
  void dispose() {
    if (_disposed) return;
    _gen++;
    _cancelTimers();
    unawaited(_speakingSub?.cancel());
    _voice.stop();
    _disposed = true;
  }

  // ---------------------------------------------------------------------
  // Intro

  Future<void> _runIntro(int gen) async {
    _phase = LessonPhase.intro;
    _playVisible = !_toddler || isReplay;
    _emit();
    await _voice.say(lesson.intro);
    if (gen != _gen) return;
    _playVisible = true;
    _emit();
    _armPlayIdle();
  }

  void _armPlayIdle() {
    _idleTimer?.cancel();
    if (_phase != LessonPhase.intro ||
        !_playVisible ||
        _playIdleDone ||
        _paused ||
        _voice.isSpeaking) {
      return;
    }
    _idleTimer = _timer(timings.playIdle, () {
      if (_phase != LessonPhase.intro || _disposed) return;
      _playIdleDone = true;
      _onCue(const CuePlayBounce());
      unawaited(_voice.say([LessonVoiceKeys.tapPlay], remember: false));
    });
  }

  Future<void> _replayAfterResume(int gen) async {
    if (!await _sleep(timings.resumeDelay, gen)) return;
    unawaited(_voice.repeatLast());
  }

  // ---------------------------------------------------------------------
  // Tasks

  void _startTask(int index) {
    final gen = ++_gen;
    _cancelTimers();
    _taskIndex = index;
    if (index >= lesson.tasks.length) {
      _finishLesson(gen);
      return;
    }
    final task = lesson.tasks[index];
    _phase = LessonPhase.task;
    _position = task.position;
    _lastMove = null;
    _glow = const {};
    _decoCarrots = {
      for (final d in task.decorations)
        if (d.kind == DecorationKind.carrot) ...d.squares,
    };
    _highlights = const [];
    _pieces = task.board.pieces;
    _demoCursor = null;
    _stepMistakes = 0;
    _encourageIndex = 0;
    _cantMoveSaid = false;
    _awaitingInput = false;
    _idleStage = 0;
    _dozing = false;
    _tap = switch (task) {
      TapSquaresTask() => TapTaskRuntime.tapSquares(task),
      WhereCanGoTask() => TapTaskRuntime.whereCanGo(task),
      _ => null,
    };
    _move = task is MoveTask ? MoveTaskRuntime(task) : null;
    if (task is WatchTask) {
      _enabled = false;
      _emit();
      unawaited(_runDemo(task, gen));
    } else {
      _enabled = !_toddler;
      _emit();
      unawaited(_giveInstruction(task, gen));
    }
  }

  Future<void> _giveInstruction(LessonTask task, int gen) async {
    if (_toddler) {
      _gateTimer = _timer(timings.instructionGate, () => _openBoard(gen));
    }
    await _voice.say([task.voice!.instruction]);
    if (gen != _gen) return;
    _openBoard(gen);
    _awaitingInput = true;
    _onCue(CueInvite(_actorSquares()));
    _armIdle();
  }

  void _openBoard(int gen) {
    if (gen != _gen || _phase != LessonPhase.task || _enabled) return;
    _gateTimer?.cancel();
    _enabled = true;
    _emit();
  }

  Set<Square> _actorSquares() {
    final task = _task;
    final runtime = _move;
    if (runtime != null) {
      return {
        for (final s in runtime.position.pieces.keys)
          if (runtime.state.canMoveFrom(s)) s,
      };
    }
    if (task is WhereCanGoTask) return {task.piece};
    return const {};
  }

  Future<void> _runDemo(WatchTask task, int gen) async {
    for (final step in task.steps) {
      _highlights = step.highlight;
      _pieces = step.pieces ?? _pieces;
      _emit();
      await _voice.say([step.voice], remember: false);
      if (gen != _gen) return;
      final move = step.move;
      final position = _position!;
      if (move == null || !position.isLegal(move)) continue;
      _demoCursor = move.from;
      _emit();
      _onCue(CueDemoTap(move.from));
      if (!await _sleep(timings.demoGlide, gen)) return;
      _demoCursor = move.to;
      _emit();
      _onCue(CueDemoTap(move.to));
      if (!await _sleep(timings.demoGlide, gen)) return;
      _demoCursor = null;
      _position = position.playKeepingTurn(move);
      _lastMove = move;
      _collectDecorationCarrot(move.to);
      final end = _animationEnd = Completer<void>();
      _emit();
      final timeout = _timer(timings.animationTimeout, () {
        if (!end.isCompleted) end.complete();
      });
      await end.future;
      timeout.cancel();
      if (gen != _gen) return;
      if (!await _sleep(timings.demoPause, gen)) return;
    }
    if (!await _sleep(timings.demoAdvance, gen)) return;
    final next = _taskIndex + 1 < lesson.tasks.length
        ? lesson.tasks[_taskIndex + 1]
        : null;
    if (next != null &&
        next is! WatchTask &&
        _samePlacement(next.position, task.position)) {
      await _voice.say([LessonVoiceKeys.yourTurn], remember: false);
      if (gen != _gen) return;
    }
    // A watched demo is a finished task too (its progress paw is stamped).
    _completed++;
    _startTask(_taskIndex + 1);
  }

  static bool _samePlacement(Position a, Position b) =>
      a.toFen().split(' ').first == b.toFen().split(' ').first;

  void _collectDecorationCarrot(Square square) {
    if (!_decoCarrots.contains(square)) return;
    _decoCarrots = {..._decoCarrots}..remove(square);
    _onCue(CueCarrotCollected(square));
  }

  // ---------------------------------------------------------------------
  // Mistakes, hints, idle

  Set<Square> _hintSquares() =>
      _tap?.hintSquares() ?? _move?.hintSquares() ?? const {};

  /// LESSON_SCHEMA §6 escalation within the current step.
  void _mistake() {
    final voice = _task?.voice;
    _stepMistakes++;
    _dozing = false;
    if (_stepMistakes == 1) {
      _hintPoints++;
      _sayFeedback(voice?.hint ?? _pick(LessonVoiceKeys.tryAgain));
    } else if (_stepMistakes == 2) {
      _hintPoints++;
      _glow = _hintSquares();
      _sayFeedback(voice?.glowHint ?? LessonVoiceKeys.hintGlow);
    } else {
      if (_glow.isEmpty) _glow = _hintSquares();
      // At most once every 2 misses, rotating (lesson.md §14).
      if (_stepMistakes.isEven) {
        const keys = LessonVoiceKeys.encourage;
        _sayFeedback(keys[_encourageIndex++ % keys.length]);
      }
    }
    _emit();
  }

  void _sayFeedback(String key) =>
      unawaited(_voice.say([key], kind: VoiceLineKind.feedback));

  String _pick(List<String> keys) => keys[_random.nextInt(keys.length)];

  void _touchReset() {
    if (_phase == LessonPhase.intro) {
      _armPlayIdle();
      return;
    }
    final wasDozing = _dozing;
    _dozing = false;
    _idleStage = 0;
    _armIdle();
    if (wasDozing) _emit();
  }

  void _onSpeakingChanged(bool speaking) {
    if (_disposed || _paused) return;
    if (speaking) {
      _idleTimer?.cancel();
      return;
    }
    if (_phase == LessonPhase.intro) {
      _armPlayIdle();
    } else {
      _armIdle();
    }
  }

  /// Idle help (D-018). Timers start when the instruction ended, pause
  /// while any voice plays and restart on every touch.
  void _armIdle() {
    _idleTimer?.cancel();
    if (_phase != LessonPhase.task ||
        !_awaitingInput ||
        _paused ||
        _voice.isSpeaking ||
        _task is WatchTask) {
      return;
    }
    final wait = switch ((_toddler, _idleStage)) {
      (true, 0) => timings.toddlerIdleReplay,
      (true, 1) => timings.toddlerIdleGlow,
      (false, 0) => timings.juniorIdleReplay,
      _ => null,
    };
    if (wait == null) return;
    final gen = _gen;
    _idleTimer = _timer(wait, () => _onIdle(gen));
  }

  void _onIdle(int gen) {
    if (gen != _gen || _disposed || _phase != LessonPhase.task) return;
    final task = _task;
    if (task == null) return;
    if (_idleStage == 0) {
      _idleStage = _toddler ? 1 : 2;
      _onCue(CueInvite(_actorSquares()));
      unawaited(_voice.say([task.voice!.instruction], remember: false));
    } else {
      _idleStage = 2;
      // As the 2nd mistake, but costs no stars.
      _glow = _hintSquares();
      _sayFeedback(task.voice?.glowHint ?? LessonVoiceKeys.hintGlow);
    }
    if (_idleStage == 2) _dozing = true;
    _emit();
  }

  // ---------------------------------------------------------------------
  // Success and reward

  void _succeed(Set<Square> squares, Square? actor) {
    final gen = ++_gen;
    _cancelTimers();
    final runtime = _move;
    if (runtime != null && runtime.overPar) _hintPoints++; // Silent (D-018).
    _phase = LessonPhase.celebrating;
    _enabled = false;
    _glow = const {};
    _dozing = false;
    _completed++;
    _emit();
    _onCue(CueTaskSolved(squares, actor));
    final praise = _voice.say(_praiseKeys(), kind: VoiceLineKind.praise);
    unawaited(_advanceAfterSuccess(gen, praise));
  }

  Future<void> _advanceAfterSuccess(
    int gen,
    Future<VoiceOutcome> praise,
  ) async {
    if (!await _sleep(timings.successHold, gen)) return;
    if (_wantsBreak() && _taskIndex + 1 < lesson.tasks.length) {
      await praise;
      if (gen != _gen || _disposed || _onTaskBreak()) return;
    }
    _startTask(_taskIndex + 1);
  }

  List<String> _praiseKeys() {
    final task = _task;
    final custom = task?.voice?.success;
    if (custom != null) return [custom];
    final runtime = _move;
    if (task is CollectCarrotsTask && runtime != null) {
      return [
        LessonVoiceKeys.carrotAll,
        if (!_toddler && !runtime.overPar) LessonVoiceKeys.fewMoves,
      ];
    }
    const pool = LessonVoiceKeys.praise;
    var i = _random.nextInt(pool.length);
    if (i == _lastPraise) i = (i + 1) % pool.length;
    _lastPraise = i;
    return [pool[i]];
  }

  void _finishLesson(int gen) {
    final stars = _toddler ? 3 : lesson.stars.starsFor(_hintPoints);
    final result = _result = LessonResult(
      lessonId: lesson.id,
      stars: stars,
      hintPoints: _hintPoints,
    );
    _phase = LessonPhase.reward;
    _homeOnly = _limitReached();
    _position = null;
    _lastMove = null;
    _enabled = false;
    _glow = const {};
    _tap = null;
    _move = null;
    _emit();
    // Saved when the reward opens, before any animation (lesson.md §2).
    _onCue(CueLessonCompleted(result));
    unawaited(_rewardVoice(gen));
  }

  Future<void> _rewardVoice(int gen) async {
    if (!await _sleep(timings.rewardVoiceDelay, gen)) return;
    _rewardVoiceStarted = true;
    unawaited(
      _voice
          .say(_praiseLines(), kind: VoiceLineKind.praise)
          .then((_) => _onRewardTold?.call()),
    );
    if (_homeOnly) return;
    // Queued behind the praise by the voice contract.
    unawaited(
      _voice.say([
        if (_nextLessonAvailable())
          LessonVoiceKeys.lessonChoose
        else
          LessonVoiceKeys.lessonToMap,
      ]),
    );
  }

  List<String> _praiseLines() => [
    LessonVoiceKeys.lessonStars,
    lesson.outro,
    ..._rewardLines(),
  ];

  // ---------------------------------------------------------------------
  // Plumbing

  Future<bool> _sleep(Duration d, int gen) {
    final c = Completer<bool>();
    late final Timer t;
    t = _timer(d, () {
      _sleeps.remove(t);
      if (!c.isCompleted) c.complete(gen == _gen && !_disposed);
    });
    _sleeps[t] = c;
    return c.future;
  }

  void _cancelTimers() {
    _gateTimer?.cancel();
    _idleTimer?.cancel();
    for (final MapEntry(key: t, value: c) in _sleeps.entries) {
      t.cancel();
      if (!c.isCompleted) c.complete(false);
    }
    _sleeps.clear();
    final end = _animationEnd;
    if (end != null && !end.isCompleted) end.complete();
  }

  void _emit() {
    if (_disposed) return;
    final task = _task;
    final inTask =
        _phase == LessonPhase.task || _phase == LessonPhase.celebrating;
    _state = LessonState(
      phase: _phase,
      taskIndex: _taskIndex,
      taskCount: lesson.tasks.length,
      completedTasks: _completed,
      taskType: inTask ? task?.type : null,
      position: inTask ? _position : null,
      lastMove: inTask ? _lastMove : null,
      interaction: !inTask || task == null
          ? BoardInteraction.none
          : task.type.isTapTask
          ? BoardInteraction.tap
          : task.type.isMoveTask
          ? BoardInteraction.move
          : BoardInteraction.none,
      boardEnabled: inTask && _enabled,
      movableSquares: _move?.state.movable,
      acceptMove: _move?.accepts,
      glowSquares: _glow,
      decorations: inTask && task != null ? _decorations(task) : const {},
      pawprintSide: task is WhereCanGoTask
          ? task.position.pieceAt(task.piece)?.side
          : null,
      showCoordinates: _coordinates(task),
      orientation: task?.board.orientation ?? TaskOrientation.sunAtBottom,
      promotion: task?.board.promotion ?? PromotionOption.auto,
      pieces: _pieces,
      playVisible: _phase == LessonPhase.intro && _playVisible,
      carrotsTotal: task is CollectCarrotsTask ? task.carrots.length : 0,
      carrotsCollected: task is CollectCarrotsTask && _move != null
          ? task.carrots.length - _move!.state.carrots.length
          : 0,
      demoCursor: _demoCursor,
      dozing: _dozing,
      hintPoints: _hintPoints,
      result: _result,
    );
    _onState(_state);
  }

  bool _coordinates(LessonTask? task) {
    if (_toddler || task == null) return false;
    return switch (task.board.showCoordinates) {
      CoordinatesOption.on => true,
      CoordinatesOption.off => false,
      CoordinatesOption.auto => coordinatesSetting,
    };
  }

  Map<Square, List<DecorationKind>> _decorations(LessonTask task) {
    final map = <Square, List<DecorationKind>>{};
    void add(Square s, DecorationKind k) {
      final list = map.putIfAbsent(s, () => []);
      if (!list.contains(k)) list.add(k);
    }

    for (final d in task.decorations) {
      for (final s in d.squares) {
        if (d.kind == DecorationKind.carrot && !_decoCarrots.contains(s)) {
          continue;
        }
        add(s, d.kind);
      }
    }
    for (final s in _highlights) {
      add(s, DecorationKind.highlight);
    }
    final runtime = _move;
    if (runtime != null) {
      for (final s in runtime.state.carrots) {
        add(s, DecorationKind.carrot);
      }
    }
    if (task is ReachSquareTask) {
      switch (task.targetDecoration) {
        case TargetDecoration.flag:
          add(task.target, DecorationKind.flag);
        case TargetDecoration.carrot:
          if (!(runtime?.isSolved ?? false)) {
            add(task.target, DecorationKind.carrot);
          }
        case TargetDecoration.none:
          break;
      }
    }
    final tap = _tap;
    if (tap != null && tap.all) {
      for (final s in tap.found) {
        add(s, DecorationKind.pawprint);
      }
    }
    return Map.unmodifiable(map);
  }
}
