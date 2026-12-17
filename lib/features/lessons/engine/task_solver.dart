import 'dart:collection';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/content/content_models.dart';

/// Where a move task stands: position plus the goal bookkeeping
/// (LESSON_SCHEMA §7.4–7.6). Immutable; [apply] returns the next state.
final class GoalState {
  const GoalState({
    required this.position,
    required this.movable,
    required this.tracked,
    required this.carrots,
    required this.targets,
  });

  /// The start state of [task].
  factory GoalState.start(MoveTask task) => GoalState(
    position: task.position,
    movable: task.board.movable,
    tracked: task is ReachSquareTask ? task.piece : null,
    carrots: task is CollectCarrotsTask ? task.carrots : const {},
    targets: task is CaptureTask ? task.targets : const {},
  );

  final Position position;

  /// Movable pieces; follows them as they move. `null` = all own pieces.
  final Set<Square>? movable;

  /// `reachSquare`: square of the piece that must arrive.
  final Square? tracked;

  /// `collectCarrots`: carrots left.
  final Set<Square> carrots;

  /// `capture`: targets left.
  final Set<Square> targets;

  /// Whether [from] holds a piece the child may move.
  bool canMoveFrom(Square from) {
    final piece = position.pieceAt(from);
    final allowed = movable;
    return piece != null &&
        piece.side == position.sideToMove &&
        (allowed == null || allowed.contains(from));
  }

  /// Number of own pieces the child may move (for hint squares).
  int get movableCount {
    var n = 0;
    for (final entry in position.pieces.entries) {
      if (canMoveFrom(entry.key)) n++;
    }
    return n;
  }

  /// The state after [move] (must be legal).
  GoalState apply(Move move) {
    final m = movable;
    return GoalState(
      position: position.playKeepingTurn(move),
      movable: m == null || !m.contains(move.from)
          ? m
          : ({...m}
              ..remove(move.from)
              ..add(move.to)),
      tracked: tracked == move.from ? move.to : tracked,
      carrots: carrots.contains(move.to)
          ? ({...carrots}..remove(move.to))
          : carrots,
      targets: targets.contains(move.to)
          ? ({...targets}..remove(move.to))
          : targets,
    );
  }

  /// Hash key for search (ignores move clocks).
  String get key {
    final placement = position.toFen().split(' ').first;
    String names(Iterable<Square> s) =>
        (s.map((e) => e.name).toList()..sort()).join(',');
    return '$placement|${names(carrots)}|${names(targets)}|${tracked?.name}|'
        '${movable == null ? '*' : names(movable!)}';
  }
}

/// Goal rules and bounded breadth-first search for one move task.
///
/// The search space mirrors the content checker: `reachSquare` moves only
/// the tracked piece, `capture` only captures of remaining targets,
/// `collectCarrots` any movable piece (no captures if `allowCaptures` is
/// false). It is cheap for lesson tasks (≤ 8×8, 1–2 movers, ≤ 6 goals) and
/// bounded by [maxDepth] and [maxStates] so it can never hang the UI.
class TaskSolver {
  TaskSolver(this.task, {this.maxDepth = 12, this.maxStates = 20000});

  final MoveTask task;

  /// Deepest line searched (LESSON_SCHEMA §7.7: depth ≤ 12).
  final int maxDepth;

  /// Safety cap on visited states.
  final int maxStates;

  late final int _initialTargets = task is CaptureTask
      ? (task as CaptureTask).targets.length
      : 0;

  /// Whether [state] satisfies the task's goal.
  bool isWon(GoalState state) => switch (task) {
    ReachSquareTask(:final target) => state.tracked == target,
    CollectCarrotsTask() => state.carrots.isEmpty,
    CaptureTask(:final mode) =>
      mode == TargetMode.any
          ? state.targets.length < _initialTargets
          : state.targets.isEmpty,
  };

  /// Moves the search (and the goal) considers from [state].
  Iterable<Move> candidateMoves(GoalState state) sync* {
    final p = state.position;
    for (final m in p.legalMoves) {
      if (!state.canMoveFrom(m.from)) continue;
      switch (task) {
        case ReachSquareTask():
          if (m.from != state.tracked) continue;
        case CaptureTask():
          if (!state.targets.contains(m.to)) continue;
        case CollectCarrotsTask(:final allowCaptures):
          if (!allowCaptures && p.pieceAt(m.to) != null) continue;
      }
      yield m;
    }
  }

  /// A shortest winning line from [state] (empty if already won), or
  /// `null` if none is found within the bounds.
  List<Move>? shortestLine(GoalState state) {
    if (isWon(state)) return const [];
    final parents = <String, (String, Move)?>{state.key: null};
    var frontier = <GoalState>[state];
    for (var depth = 1; depth <= maxDepth && frontier.isNotEmpty; depth++) {
      final next = <GoalState>[];
      for (final s in frontier) {
        final sKey = s.key;
        for (final m in candidateMoves(s)) {
          final n = s.apply(m);
          final nKey = n.key;
          if (parents.containsKey(nKey)) continue;
          parents[nKey] = (sKey, m);
          if (isWon(n)) return _line(parents, nKey);
          if (parents.length >= maxStates) return null;
          next.add(n);
        }
      }
      frontier = next;
    }
    return null;
  }

  List<Move> _line(Map<String, (String, Move)?> parents, String end) {
    final out = Queue<Move>();
    var key = end;
    while (true) {
      final link = parents[key];
      if (link == null) break;
      out.addFirst(link.$2);
      key = link.$1;
    }
    return out.toList();
  }

  /// Shortest number of moves to win from [state], or `null`.
  int? distance(GoalState state) => shortestLine(state)?.length;

  /// Whether the goal is still reachable from [state].
  bool isSolvable(GoalState state) => distance(state) != null;

  /// Every winning line of exactly [length] moves that does not win
  /// earlier (content checks for `acceptPolicy: solution`).
  List<List<Move>> winningLines(GoalState start, int length) {
    final out = <List<Move>>[];
    void dfs(GoalState s, List<Move> line) {
      if (line.length == length) return;
      for (final m in candidateMoves(s)) {
        final n = s.apply(m);
        final l = [...line, m];
        if (isWon(n)) {
          if (l.length == length) out.add(l);
        } else {
          dfs(n, l);
        }
      }
    }

    dfs(start, const []);
    return out;
  }
}
