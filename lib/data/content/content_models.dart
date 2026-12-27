/// Typed lesson content (docs/content/LESSON_SCHEMA.md, schema v1).
///
/// Built only by `content_parser.dart`, which validates everything, so a
/// model instance is always structurally valid: squares are on the board,
/// positions are legal FEN, moves parse. Solvability is checked by
/// `test/content/lessons_test.dart`.
library;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';

/// Content tier label (D-005). Access is decided by `EntitlementService`.
enum ContentTier { free, premium }

/// Chapter unlock rule (LESSON_SCHEMA §3).
enum UnlockRule { previousLesson, always }

/// One chapter (a glade on the map).
final class Chapter {
  const Chapter({
    required this.id,
    required this.order,
    required this.ageModes,
    required this.titleVoiceKey,
    required this.icon,
    required this.tier,
    required this.unlock,
    required this.lessons,
  });

  final String id;

  /// Position on the map (unique, ≥ 1).
  final int order;
  final Set<AgeMode> ageModes;
  final String titleVoiceKey;

  /// Manifest key of the emblem, e.g. `chapter.board`.
  final String icon;
  final ContentTier tier;
  final UnlockRule unlock;

  /// Ordered lesson ids per age mode (a key for every mode in [ageModes]).
  final Map<AgeMode, List<String>> lessons;

  /// Lesson ids for [mode] (empty if the chapter is not in that mode).
  List<String> lessonsFor(AgeMode mode) => lessons[mode] ?? const [];
}

/// `chapters.json`.
final class ChapterCatalog {
  ChapterCatalog(List<Chapter> chapters)
    : chapters = List<Chapter>.unmodifiable(
        <Chapter>[...chapters]..sort((a, b) => a.order.compareTo(b.order)),
      );

  /// All chapters, sorted by `order`.
  final List<Chapter> chapters;

  /// Chapters shown in [mode], in map order.
  List<Chapter> chaptersFor(AgeMode mode) => [
    for (final c in chapters)
      if (c.ageModes.contains(mode)) c,
  ];

  /// The mode's flattened lesson sequence (chapters by order, then lessons).
  List<String> lessonSequence(AgeMode mode) => [
    for (final c in chaptersFor(mode)) ...c.lessonsFor(mode),
  ];

  Chapter? chapter(String id) {
    for (final c in chapters) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The chapter listing [lessonId] for [mode], or `null`.
  Chapter? chapterOfLesson(String lessonId, AgeMode mode) {
    for (final c in chaptersFor(mode)) {
      if (c.lessonsFor(mode).contains(lessonId)) return c;
    }
    return null;
  }
}

/// Star thresholds on lesson hint points (LESSON_SCHEMA §8).
final class StarThresholds {
  const StarThresholds({
    required this.threeMaxHintPoints,
    required this.twoMaxHintPoints,
  });

  final int threeMaxHintPoints;
  final int twoMaxHintPoints;

  /// Stars for [hintPoints]: 3, 2 or 1 — never 0.
  int starsFor(int hintPoints) {
    if (hintPoints <= threeMaxHintPoints) return 3;
    if (hintPoints <= twoMaxHintPoints) return 2;
    return 1;
  }
}

/// The game of a `"type": "game"` lesson (LESSON_SCHEMA §4.1).
final class LessonGame {
  const LessonGame({required this.opponent, this.pieces});

  /// A `ForestOpponent` name, e.g. `hedgehog`.
  final String opponent;

  /// The pieces the game opens with; `null` = as in the child's other games.
  final PieceSet? pieces;
}

/// One lesson file.
final class Lesson {
  const Lesson({
    required this.id,
    required this.chapterId,
    required this.ageModes,
    required this.titleVoiceKey,
    required this.estimatedMinutes,
    required this.intro,
    required this.tasks,
    required this.stars,
    required this.outro,
    this.game,
  });

  final String id;
  final String chapterId;
  final Set<AgeMode> ageModes;
  final String titleVoiceKey;
  final int estimatedMinutes;

  /// Intro voice keys, played in order.
  final List<String> intro;
  final List<LessonTask> tasks;
  final StarThresholds stars;
  final String outro;

  /// Set for a game lesson: a whole game instead of [tasks] (which is
  /// empty). It counts as completed, with 3 stars, when the game ends,
  /// whatever the result.
  final LessonGame? game;

  /// Whether this is a toddler (3–5) lesson.
  bool get isToddler => ageModes.contains(AgeMode.toddler);

  /// Every voice key the lesson uses.
  Set<String> get voiceKeys => {
    titleVoiceKey,
    ...intro,
    outro,
    for (final t in tasks) ...t.voiceKeys,
  };
}

/// `showCoordinates` (LESSON_SCHEMA §5.2).
enum CoordinatesOption { auto, on, off }

/// `orientation` (LESSON_SCHEMA §5.2).
enum TaskOrientation { sunAtBottom, moonAtBottom }

/// `promotion` (LESSON_SCHEMA §5.2): the animal a Bunny becomes on this
/// task's board.
enum PromotionOption {
  auto(null),
  fox(PieceType.queen),
  beaver(PieceType.rook),
  elephant(PieceType.bishop),
  pony(PieceType.knight)
  ;

  const PromotionOption(this.pieceType);

  /// Fixed piece, or `null` for the age-mode default.
  final PieceType? pieceType;
}

/// `board` options of a task.
final class BoardOptions {
  const BoardOptions({
    this.showCoordinates = CoordinatesOption.auto,
    this.orientation = TaskOrientation.sunAtBottom,
    this.movable,
    this.promotion = PromotionOption.auto,
    this.pieces = PieceSet.animals,
  });

  final CoordinatesOption showCoordinates;
  final TaskOrientation orientation;

  /// Movable pieces at the start; `null` = all of the side to move.
  final Set<Square>? movable;
  final PromotionOption promotion;

  /// How the pieces look; a [WatchStep] can change it.
  final PieceSet pieces;
}

/// Authored decoration (`carrot`, `flag`, `highlight`).
final class DecorationSpec {
  const DecorationSpec(this.kind, this.squares);

  final DecorationKind kind;
  final List<Square> squares;
}

/// Voice keys of an interactive task (LESSON_SCHEMA §6).
final class TaskVoice {
  const TaskVoice({
    required this.instruction,
    this.hint,
    this.glowHint,
    this.success,
  });

  final String instruction;

  /// 1st mistake; default random `uhu.common.try_again.1..3`.
  final String? hint;

  /// 2nd mistake (with the glow); default `uhu.common.hint.glow`.
  final String? glowHint;

  /// Solved; default random praise.
  final String? success;

  Set<String> get keys => {instruction, ?hint, ?glowHint, ?success};
}

/// Task types (LESSON_SCHEMA §7).
enum TaskType {
  watch,
  tapSquares,
  whereCanGo,
  reachSquare,
  collectCarrots,
  capture
  ;

  /// Whether the child moves pieces (vs taps squares / watches).
  bool get isMoveTask =>
      this == reachSquare || this == collectCarrots || this == capture;

  /// Whether the board is in tap mode.
  bool get isTapTask => this == tapSquares || this == whereCanGo;
}

/// `any` / `all` for tap and capture tasks.
enum TargetMode { any, all }

/// Accept policies for move tasks (LESSON_SCHEMA §7.7).
enum AcceptPolicy { solution, keepsSolvable, anyLegal }

/// `targetDecoration` of `reachSquare`.
enum TargetDecoration { flag, carrot, none }

/// Common task fields (LESSON_SCHEMA §5).
sealed class LessonTask {
  const LessonTask({
    required this.id,
    required this.position,
    required this.board,
    required this.decorations,
    required this.voice,
    required this.solution,
  });

  final String id;

  /// Start position (built with the task's rules; kings optional).
  final Position position;
  final BoardOptions board;
  final List<DecorationSpec> decorations;

  /// `null` only for `watch`.
  final TaskVoice? voice;

  /// Squares (tap types) or UCI moves (move types, watch), as authored.
  final List<String> solution;

  TaskType get type;

  Set<String> get voiceKeys => voice?.keys ?? const {};
}

/// One step of a demonstration.
final class WatchStep {
  const WatchStep({
    required this.voice,
    this.move,
    this.highlight = const [],
    this.pieces,
  });

  final String voice;
  final Move? move;
  final List<Square> highlight;

  /// The pieces turn into this set as the step begins; `null` = no change.
  final PieceSet? pieces;
}

final class WatchTask extends LessonTask {
  const WatchTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required this.steps,
  });

  final List<WatchStep> steps;

  @override
  TaskType get type => TaskType.watch;

  @override
  Set<String> get voiceKeys => {
    ...super.voiceKeys,
    for (final s in steps) s.voice,
  };
}

final class TapSquaresTask extends LessonTask {
  const TapSquaresTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required this.targets,
    required this.mode,
    this.neutral = const {},
  });

  /// Correct squares, in authored order (hint order).
  final List<Square> targets;
  final TargetMode mode;
  final Set<Square> neutral;

  @override
  TaskType get type => TaskType.tapSquares;
}

final class WhereCanGoTask extends LessonTask {
  const WhereCanGoTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required this.piece,
  });

  final Square piece;

  @override
  TaskType get type => TaskType.whereCanGo;
}

/// `reachSquare`, `collectCarrots`, `capture`.
sealed class MoveTask extends LessonTask {
  const MoveTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required this.solutionMoves,
    this.alternativeSolutions = const [],
  });

  /// [solution] parsed.
  final List<Move> solutionMoves;

  /// Other intended lines of the same length.
  final List<List<Move>> alternativeSolutions;

  /// [solutionMoves] followed by [alternativeSolutions].
  List<List<Move>> get allLines => [solutionMoves, ...alternativeSolutions];
}

final class ReachSquareTask extends MoveTask {
  const ReachSquareTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required super.solutionMoves,
    required this.piece,
    required this.target,
    required this.acceptPolicy,
    required this.par,
    this.targetDecoration = TargetDecoration.flag,
    super.alternativeSolutions,
  });

  final Square piece;
  final Square target;
  final TargetDecoration targetDecoration;
  final AcceptPolicy acceptPolicy;
  final int par;

  @override
  TaskType get type => TaskType.reachSquare;
}

final class CollectCarrotsTask extends MoveTask {
  const CollectCarrotsTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required super.solutionMoves,
    required this.carrots,
    required this.acceptPolicy,
    required this.par,
    this.allowCaptures = true,
    super.alternativeSolutions,
  });

  final Set<Square> carrots;
  final bool allowCaptures;
  final AcceptPolicy acceptPolicy;
  final int par;

  @override
  TaskType get type => TaskType.collectCarrots;
}

final class CaptureTask extends MoveTask {
  const CaptureTask({
    required super.id,
    required super.position,
    required super.board,
    required super.decorations,
    required super.voice,
    required super.solution,
    required super.solutionMoves,
    required this.targets,
    required this.mode,
    super.alternativeSolutions,
  });

  /// Squares of the other side's pieces to take.
  final Set<Square> targets;
  final TargetMode mode;

  @override
  TaskType get type => TaskType.capture;
}
