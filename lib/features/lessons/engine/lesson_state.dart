import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/data/content/content_models.dart';

/// Where the lesson is (docs/ux/lesson.md §2).
enum LessonPhase {
  /// Uhu explains; the Play button appears.
  intro,

  /// A task is running (including `watch` demos).
  task,

  /// A task was solved; praise and sparkle (≤ 1.5 s), board disabled.
  celebrating,

  /// Stars and the outro.
  reward,
}

/// How the board takes input.
enum BoardInteraction {
  /// No input (intro, watch, reward).
  none,

  /// Tap mode: every square tap is reported (`tapSquares`, `whereCanGo`).
  tap,

  /// Pieces move (`reachSquare`, `collectCarrots`, `capture`).
  move,
}

/// The result saved when the reward opens.
final class LessonResult {
  const LessonResult({
    required this.lessonId,
    required this.stars,
    required this.hintPoints,
  });

  final String lessonId;

  /// 1–3, never 0.
  final int stars;
  final int hintPoints;

  @override
  String toString() => 'LessonResult($lessonId, $stars★, $hintPoints hp)';
}

/// Everything the lesson screen needs to render. Immutable snapshot.
final class LessonState {
  const LessonState({
    required this.phase,
    required this.taskIndex,
    required this.taskCount,
    required this.completedTasks,
    this.taskType,
    this.position,
    this.lastMove,
    this.interaction = BoardInteraction.none,
    this.boardEnabled = false,
    this.movableSquares,
    this.acceptMove,
    this.glowSquares = const {},
    this.decorations = const {},
    this.pawprintSide,
    this.showCoordinates = false,
    this.orientation = TaskOrientation.sunAtBottom,
    this.promotion = PromotionOption.auto,
    this.pieces = PieceSet.animals,
    this.playVisible = false,
    this.carrotsTotal = 0,
    this.carrotsCollected = 0,
    this.demoCursor,
    this.dozing = false,
    this.hintPoints = 0,
    this.result,
  });

  final LessonPhase phase;

  /// Current task (0-based); equals [taskCount] on the reward.
  final int taskIndex;
  final int taskCount;

  /// Tasks solved so far (progress paws "done").
  final int completedTasks;
  final TaskType? taskType;

  /// Board position, `null` on intro / reward.
  final Position? position;

  /// The move that produced [position] (animate it).
  final Move? lastMove;
  final BoardInteraction interaction;

  /// `ChessBoard.enabled`.
  final bool boardEnabled;

  /// `ChessBoard.movableSquares` (move tasks).
  final Set<Square>? movableSquares;

  /// `ChessBoard.acceptMove` (move tasks; the accept policy).
  final bool Function(Move move)? acceptMove;

  /// `ChessBoard.glowSquares`.
  final Set<Square> glowSquares;

  /// Decorations per square, stacked.
  final Map<Square, List<DecorationKind>> decorations;

  /// `whereCanGo`: pawprints in this team's color; `null` = neutral.
  final Side? pawprintSide;
  final bool showCoordinates;
  final TaskOrientation orientation;
  final PromotionOption promotion;

  /// How the pieces look right now.
  final PieceSet pieces;

  /// Intro: show the Play button.
  final bool playVisible;

  /// `collectCarrots` basket.
  final int carrotsTotal;
  final int carrotsCollected;

  /// `watch`: square the demo paw cursor points at, or `null`.
  final Square? demoCursor;

  /// Idle help is over: Uhu dozes until the next touch.
  final bool dozing;

  /// Hint points so far (stars are computed from them).
  final int hintPoints;

  /// Set on the reward.
  final LessonResult? result;
}

/// One-shot effects for the screen (sound, sparkle, haptics). The screen
/// maps them to `BoardSignals`, SFX and animations.
sealed class LessonCue {
  const LessonCue();
}

/// A wrong square in a tap task (ripple + bounce).
final class CueMiss extends LessonCue {
  const CueMiss(this.square);
  final Square square;
}

/// A correct square / a captured target (sparkle + `sfx.lesson.found`).
final class CueFound extends LessonCue {
  const CueFound(this.square);
  final Square square;
}

/// An already-found square was tapped again (twinkle only).
final class CueTwinkle extends LessonCue {
  const CueTwinkle(this.square);
  final Square square;
}

/// "Your turn": the actor squares bounce once.
final class CueInvite extends LessonCue {
  const CueInvite(this.squares);
  final Set<Square> squares;
}

/// A carrot was collected on [square] (`sfx.lesson.carrot`).
final class CueCarrotCollected extends LessonCue {
  const CueCarrotCollected(this.square);
  final Square square;
}

/// A task was solved: sparkle [squares], [actor] hops,
/// `sfx.lesson.task_done`, progress paw stamp.
final class CueTaskSolved extends LessonCue {
  const CueTaskSolved(this.squares, this.actor);
  final Set<Square> squares;
  final Square? actor;
}

/// The demo paw cursor taps [square] (`sfx.lesson.demo_tap`).
final class CueDemoTap extends LessonCue {
  const CueDemoTap(this.square);
  final Square square;
}

/// Intro idle: the Play button bounces bigger once.
final class CuePlayBounce extends LessonCue {
  const CuePlayBounce();
}

/// The lesson was completed (save [result] now).
final class CueLessonCompleted extends LessonCue {
  const CueLessonCompleted(this.result);
  final LessonResult result;
}
