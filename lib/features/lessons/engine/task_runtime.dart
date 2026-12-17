import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/features/lessons/engine/task_solver.dart';

/// Result of a square tap in a tap task.
enum TapOutcome {
  /// A `neutral` square (e.g. the piece itself): ignored, not a mistake.
  neutral,

  /// Already found: twinkle, not a mistake.
  alreadyFound,

  /// A new correct square; more remain (mode `all`).
  found,

  /// The task is solved by this tap.
  solved,

  /// Not a target: a mistake.
  miss,
}

/// Judge of `tapSquares` and `whereCanGo` (LESSON_SCHEMA §7.2–7.3).
class TapTaskRuntime {
  TapTaskRuntime._({
    required this.targets,
    required this.all,
    required this.neutral,
  });

  /// `tapSquares`.
  factory TapTaskRuntime.tapSquares(TapSquaresTask task) => TapTaskRuntime._(
    targets: List.unmodifiable(task.targets),
    all: task.mode == TargetMode.all,
    neutral: task.neutral,
  );

  /// `whereCanGo`: the truth is `reachableSquares(piece)`, not the data.
  factory TapTaskRuntime.whereCanGo(WhereCanGoTask task) {
    final reach = task.position.reachableSquares(task.piece).toList()
      // Hint order: top rank first, then left to right (reading order).
      ..sort(
        (a, b) => a.rank != b.rank ? b.rank - a.rank : a.file - b.file,
      );
    return TapTaskRuntime._(
      targets: List.unmodifiable(reach),
      all: true,
      neutral: {task.piece},
    );
  }

  /// Correct squares in hint order.
  final List<Square> targets;

  /// Mode `all` (every target) vs `any` (one target).
  final bool all;
  final Set<Square> neutral;

  final Set<Square> _found = {};

  /// Squares found so far (pawprints).
  Set<Square> get found => Set.unmodifiable(_found);

  bool get isSolved =>
      all ? _found.length == targets.toSet().length : _found.isNotEmpty;

  TapOutcome tap(Square square) {
    if (_found.contains(square)) return TapOutcome.alreadyFound;
    if (neutral.contains(square)) return TapOutcome.neutral;
    if (!targets.contains(square)) return TapOutcome.miss;
    _found.add(square);
    return isSolved ? TapOutcome.solved : TapOutcome.found;
  }

  /// Glow squares: `any` → the first target; `all` → the first not found.
  Set<Square> hintSquares() {
    if (!all) return {targets.first};
    for (final t in targets) {
      if (!_found.contains(t)) return {t};
    }
    return const {};
  }
}

/// What one accepted move did.
final class MoveStep {
  const MoveStep({
    required this.solved,
    this.collectedCarrot,
    this.capturedTarget,
  });

  final bool solved;

  /// `collectCarrots`: a task carrot was collected here.
  final Square? collectedCarrot;

  /// `capture`: a target was taken here.
  final Square? capturedTarget;
}

/// Judge of `reachSquare`, `collectCarrots`, `capture`: accept policy,
/// goal tracking and hint squares (LESSON_SCHEMA §7.4–7.7).
class MoveTaskRuntime {
  MoveTaskRuntime(this.task, {TaskSolver? solver})
    : solver = solver ?? TaskSolver(task),
      _state = GoalState.start(task);

  final MoveTask task;
  final TaskSolver solver;
  GoalState _state;
  final List<Move> _history = [];

  GoalState get state => _state;
  Position get position => _state.position;

  /// Moves accepted so far.
  List<Move> get history => List.unmodifiable(_history);

  bool get isSolved => solver.isWon(_state);

  /// Moves needed for three stars (`par`; captures: the solution length).
  int get par => switch (task) {
    ReachSquareTask(:final par) || CollectCarrotsTask(:final par) => par,
    CaptureTask() => task.solutionMoves.length,
  };

  /// Whether the task took more moves than [par].
  bool get overPar => _history.length > par;

  AcceptPolicy? get _policy => switch (task) {
    ReachSquareTask(:final acceptPolicy) => acceptPolicy,
    CollectCarrotsTask(:final acceptPolicy) => acceptPolicy,
    CaptureTask() => null,
  };

  /// Authored lines the child is still on.
  Iterable<List<Move>> _linesOnTrack() sync* {
    outer:
    for (final line in task.allLines) {
      if (line.length <= _history.length) continue;
      for (var i = 0; i < _history.length; i++) {
        if (line[i] != _history[i]) continue outer;
      }
      yield line;
    }
  }

  /// The board's `acceptMove` filter. Legal moves only reach here.
  bool accepts(Move move) {
    if (isSolved || !_state.canMoveFrom(move.from)) return false;
    final task = this.task;
    if (task is CaptureTask) {
      if (!_state.targets.contains(move.to)) return false;
      final next = _state.apply(move);
      return solver.isWon(next) || solver.isSolvable(next);
    }
    if (task is CollectCarrotsTask &&
        !task.allowCaptures &&
        position.pieceAt(move.to) != null) {
      return false;
    }
    switch (_policy!) {
      case AcceptPolicy.solution:
        final i = _history.length;
        return _linesOnTrack().any((line) => line[i] == move);
      case AcceptPolicy.keepsSolvable:
        if (task is ReachSquareTask && move.from != _state.tracked) {
          return false;
        }
        final next = _state.apply(move);
        return solver.isWon(next) || solver.isSolvable(next);
      case AcceptPolicy.anyLegal:
        return true;
    }
  }

  /// Applies an accepted [move].
  MoveStep play(Move move) {
    final before = _state;
    _state = before.apply(move);
    _history.add(move);
    return MoveStep(
      solved: solver.isWon(_state),
      collectedCarrot: before.carrots.contains(move.to) ? move.to : null,
      capturedTarget: before.targets.contains(move.to) ? move.to : null,
    );
  }

  /// The next move of a shortest line from here: the authored line while
  /// the child is on it, otherwise a fresh search. `null` if unsolvable.
  Move? nextHintMove() {
    final i = _history.length;
    for (final line in _linesOnTrack()) {
      final m = line[i];
      if (position.isLegal(m) && accepts(m)) return m;
    }
    final line = solver.shortestLine(_state);
    return line == null || line.isEmpty ? null : line.first;
  }

  /// Glow squares: the hint move's `to`, plus its `from` when more than one
  /// own piece is movable (captures: always both).
  Set<Square> hintSquares() {
    final m = nextHintMove();
    if (m == null) return const {};
    final withFrom = task is CaptureTask || _state.movableCount > 1;
    return {if (withFrom) m.from, m.to};
  }
}
