import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_signals.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/lesson_launch.dart';
import 'package:flutter/foundation.dart';

/// Picture shown in Uhu's bubble when a line cannot be heard
/// (lesson.md §8.4).
enum Pictogram {
  tapSquare,
  moveToFlag,
  collect,
  capture,
  watch,
  tryAgain,
  glow,
  praise,
  play,
}

/// What Uhu's bubble shows (lesson.md §3.2, §8.4).
@immutable
final class BubbleState {
  const BubbleState({
    required this.line,
    required this.pictogram,
    required this.visible,
    this.pop = 0,
  });

  final VoiceLine line;
  final Pictogram pictogram;

  /// `false` → fading out (the Uhu row keeps its height).
  final bool visible;

  /// Increments when Repeat re-shows a silent line (pop animation).
  final int pop;

  /// The line was not heard: show the pictogram.
  bool get silent => !line.audible;
}

/// Voice key that asks "want to play it again?" on the reward screen.
const lessonAgainKey = 'uhu.common.lesson.again';

/// Drives one lesson screen: owns the [LessonEngine], maps its cues to
/// board signals, sounds and haptics, keeps the speech bubble, saves the
/// result (docs/ux/lesson.md). The widget tree only renders it.
class LessonController extends ChangeNotifier {
  LessonController({
    required this.launch,
    required VoiceService voice,
    required SfxService sfx,
    required HapticsService haptics,
    required ProgressRepository progress,
    RewardLedger? ledger,
    ActivityEvents? limit,
    this.timings = const LessonTimings(),
    LessonTimerFactory? timer,
  }) : _voice = voice,
       _sfx = sfx,
       _haptics = haptics,
       _progress = progress,
       _ledger = ledger,
       _limit = limit ?? ActivityEvents(),
       _timer = timer ?? Timer.new,
       _isReplay = launch.isReplay {
    _engine = _newEngine();
    _state = _engine.state;
    _lineSub = _voice.lineChanges.listen(_onLine);
    _speakingSub = _voice.speakingChanges.listen(_onSpeaking);
  }

  /// Subtitles stay this long after a line ends, then fade.
  static const subtitleLinger = Duration(seconds: 4);

  /// Reward: idle this long after the choice line → "play again?" once.
  static const rewardIdle = Duration(seconds: 10);

  final LaunchReady launch;
  final LessonTimings timings;
  final VoiceService _voice;
  final SfxService _sfx;
  final HapticsService _haptics;
  final ProgressRepository _progress;
  final RewardLedger? _ledger;
  final ActivityEvents _limit;

  /// Completes when the reward of this run has been told.
  var _told = Completer<void>();
  final LessonTimerFactory _timer;

  /// Board effects (miss ripple, found sparkle, invite hop, celebrate).
  final BoardSignals signals = BoardSignals();

  late LessonEngine _engine;
  late LessonState _state;
  late final StreamSubscription<VoiceLine?> _lineSub;
  late final StreamSubscription<bool> _speakingSub;
  bool _isReplay;
  var _started = false;
  var _paused = false;
  var _disposed = false;
  var _stopped = false;
  Timer? _bubbleTimer;
  Timer? _rewardIdleTimer;
  var _rewardIdleDone = false;

  BubbleState? _bubble;
  var _speaking = false;
  var _playKick = 0;
  var _replayKick = 0;
  var _run = 0;
  LessonResult? _saved;
  List<Reward> _news = const [];
  var _homeOnly = false;

  Lesson get lesson => launch.lesson;

  /// The latest engine snapshot.
  LessonState get state => _state;

  /// Uhu's bubble, or `null` when there is nothing to show.
  BubbleState? get bubble => _bubble;

  /// A voice line is playing (Uhu's talking bob).
  bool get speaking => _speaking;

  /// Increments when the Play button should bounce bigger.
  int get playKick => _playKick;

  /// Increments when the replay button should bounce (reward idle).
  int get replayKick => _replayKick;

  /// Increments on every (re)start; key for per-run widgets.
  int get run => _run;

  /// The saved result of this run (reward screen).
  LessonResult? get saved => _saved;

  /// The reward shows only the house: the daily limit was reached before it
  /// appeared.
  bool get homeOnly => _homeOnly;

  /// Rewards this run earned; empty until the result is saved.
  List<Reward> get news => _news;

  LessonEngine _newEngine() => LessonEngine(
    lesson: launch.lesson,
    ageMode: launch.mode,
    voice: _voice,
    onState: _onState,
    onCue: _onCue,
    isReplay: _isReplay,
    nextLessonAvailable: () => launch.after.nextLessonId != null,
    rewardLines: () => newRewardLines(_news),
    limitReached: () => _homeOnly = _limit.limitReached,
    wantsBreak: () => _limit.wantsPause,
    onTaskBreak: _limit.naturalPause,
    onRewardTold: _told.isCompleted ? null : _told.complete,
    timings: timings,
    timer: _timer,
  );

  /// Starts the intro (once).
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _engine.start();
  }

  /// The Play button (its own press gives the light haptic).
  void play() {
    _sfx.play(Sfx.lessonPlay);
    _engine.play();
  }

  /// Repeat button / tap on Uhu (lesson.md §8.2).
  void repeat() {
    _sfx.play(Sfx.uiTap);
    _haptics.play(Haptic.light);
    final bubble = _bubble;
    if (bubble != null && bubble.silent) {
      _setBubble(
        BubbleState(
          line: bubble.line,
          pictogram: bubble.pictogram,
          visible: true,
          pop: bubble.pop + 1,
        ),
      );
    }
    _engine.repeat();
  }

  void touch() => _engine.onTouch();
  void onMove(Move move) => _engine.onMove(move);
  void onIllegalAttempt(Square from, Square to) =>
      _engine.onIllegalAttempt(from, to);
  void onSquareTap(Square square) => _engine.onSquareTap(square);
  void onPieceHasNoMoves(Square square) => _engine.onPieceHasNoMoves(square);
  void onMoveAnimationEnd(Move move) => _engine.onMoveAnimationEnd(move);

  /// App went to the background. Stopping the voice reports "not
  /// speaking", which must not re-arm the reward idle line.
  void pause() {
    if (_paused) return;
    _paused = true;
    _rewardIdleTimer?.cancel();
    _engine.pause();
  }

  /// App is back.
  void resume() {
    if (!_paused) return;
    _paused = false;
    _engine.resume();
  }

  /// The reward's replay button: the same lesson from its intro.
  void replay() {
    if (_disposed || _stopped || _limit.endsInsteadOfAnotherRun()) return;
    _limit.resumed();
    _engine.dispose();
    _isReplay = true;
    _homeOnly = false;
    _told = Completer();
    _rewardIdleTimer?.cancel();
    _rewardIdleDone = false;
    _bubbleTimer?.cancel();
    _bubble = null;
    _saved = null;
    _news = const [];
    _run++;
    _engine = _newEngine();
    _state = _engine.state;
    notifyListeners();
    _engine.start();
  }

  /// The lesson ends where it is, because the child leaves it or at the
  /// latest end of the daily limit: nothing is heard or saved any more. Call
  /// it before the next screen opens, whose first line [dispose] would cut.
  void stop() {
    if (_disposed || _stopped) return;
    _stopped = true;
    _rewardIdleTimer?.cancel();
    _rewardIdleDone = true;
    _engine.dispose();
  }

  /// One reward star landed in its slot.
  void onStarShown(int index) {
    const stars = [Sfx.lessonStar1, Sfx.lessonStar2, Sfx.lessonStar3];
    _sfx.play(stars[index.clamp(0, 2)]);
    _haptics.play(Haptic.light);
  }

  /// The last reward star landed.
  void onStarsDone() => _sfx.play(Sfx.lessonComplete);

  @override
  void dispose() {
    _disposed = true;
    _engine.dispose();
    _bubbleTimer?.cancel();
    _rewardIdleTimer?.cancel();
    unawaited(_lineSub.cancel());
    unawaited(_speakingSub.cancel());
    signals.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------

  void _onState(LessonState s) {
    if (_disposed) return;
    _state = s;
    notifyListeners();
  }

  void _onCue(LessonCue cue) {
    if (_disposed) return;
    switch (cue) {
      case CueMiss(:final square):
        signals.miss(square);
      case CueFound(:final square):
        signals.found(square);
      case CueTwinkle(:final square):
        signals.twinkle(square);
      case CueInvite(:final squares):
        signals.invite(squares);
      case CueCarrotCollected():
        _sfx.play(Sfx.lessonCarrot);
        _haptics.play(Haptic.light);
      case CueTaskSolved(:final squares):
        if (_state.completedTasks == _state.taskCount) {
          _limit.finished(_told.future);
        }
        signals.celebrate(squares);
        _sfx.play(Sfx.lessonTaskDone);
        _haptics.play(Haptic.medium);
      case CueDemoTap(:final square):
        _sfx.play(Sfx.lessonDemoTap);
        signals.twinkle(square);
      case CuePlayBounce():
        _playKick++;
        notifyListeners();
      case CueLessonCompleted(:final result):
        _saved = result;
        _limit.finished(_told.future);
        // Saved when the reward opens, before any animation (lesson.md §2).
        unawaited(_save(result, _run));
        notifyListeners();
    }
  }

  Future<void> _save(LessonResult result, int run) async {
    Future<void> record() => _progress.recordCompletion(
      profileId: kDefaultProfileId,
      lessonId: result.lessonId,
      stars: result.stars,
    );
    final ledger = _ledger;
    if (ledger == null) {
      try {
        await record();
      } on Object catch (e) {
        debugPrint('Saving lesson result failed: ${e.runtimeType}');
      }
      return;
    }
    final news = await ledger.record(record);
    // Saved even if the child has left or plays again already.
    if (_disposed || run != _run || news.isEmpty) return;
    _news = news;
    notifyListeners();
  }

  void _onLine(VoiceLine? line) {
    if (_disposed || line == null) return;
    _bubbleTimer?.cancel();
    _setBubble(
      BubbleState(line: line, pictogram: _pictogramFor(line), visible: true),
    );
    final duration = line.duration;
    if (!line.audible && duration != null) _lingerAfter(duration);
  }

  void _onSpeaking(bool speaking) {
    if (_disposed) return;
    _speaking = speaking;
    if (!speaking) {
      final bubble = _bubble;
      if (bubble != null && bubble.line.audible) _lingerAfter(Duration.zero);
      _armRewardIdle();
    } else {
      _rewardIdleTimer?.cancel();
    }
    notifyListeners();
  }

  void _lingerAfter(Duration d) {
    _bubbleTimer?.cancel();
    _bubbleTimer = _timer(d + subtitleLinger, () {
      final bubble = _bubble;
      if (bubble == null || _disposed) return;
      _setBubble(
        BubbleState(
          line: bubble.line,
          pictogram: bubble.pictogram,
          visible: false,
          pop: bubble.pop,
        ),
      );
    });
  }

  void _setBubble(BubbleState b) {
    _bubble = b;
    notifyListeners();
  }

  // Reward: one gentle "want to play it again?" if the child waits.
  void _armRewardIdle() {
    if (_paused ||
        _homeOnly ||
        _rewardIdleDone ||
        _state.phase != LessonPhase.reward) {
      return;
    }
    final last = _voice.lastInstruction;
    if (last == null || !last.any((k) => k.startsWith('uhu.common.lesson.'))) {
      return;
    }
    _rewardIdleTimer?.cancel();
    _rewardIdleTimer = _timer(rewardIdle, () {
      if (_disposed || _paused || _rewardIdleDone) return;
      _rewardIdleDone = true;
      _replayKick++;
      notifyListeners();
      unawaited(_voice.say(const [lessonAgainKey], remember: false));
    });
  }

  Pictogram _pictogramFor(VoiceLine line) {
    switch (line.kind) {
      case VoiceLineKind.praise:
        return Pictogram.praise;
      case VoiceLineKind.feedback:
        return line.key.contains('glow') ? Pictogram.glow : Pictogram.tryAgain;
      case VoiceLineKind.instruction:
        break;
    }
    if (_state.phase == LessonPhase.intro ||
        _state.phase == LessonPhase.reward) {
      return Pictogram.play;
    }
    return switch (_state.taskType) {
      TaskType.tapSquares || TaskType.whereCanGo => Pictogram.tapSquare,
      TaskType.reachSquare => Pictogram.moveToFlag,
      TaskType.collectCarrots => Pictogram.collect,
      TaskType.capture => Pictogram.capture,
      TaskType.watch => Pictogram.watch,
      null => Pictogram.play,
    };
  }
}
