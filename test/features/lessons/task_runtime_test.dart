import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/features/lessons/engine/task_runtime.dart';
import 'package:chess_paws/features/lessons/engine/task_solver.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_test_utils.dart';

T taskOf<T extends LessonTask>(Map<String, Object?> json) =>
    testLesson([json]).tasks.first as T;

void main() {
  group('accept policies', () {
    Map<String, Object?> bunny(String policy) => {
      'id': 'bunny',
      'type': 'reachSquare',
      // Sun Bunny b1, Moon Bunnies c2 + c3: taking c2 leaves the Bunny
      // stuck behind c3 (no promotion detour), so the goal is lost.
      'position': {'placement': '5/5/2p2/2p2/1P3'},
      'piece': 'b1',
      'target': 'b4',
      'acceptPolicy': policy,
      'voice': {'instruction': 'uhu.test.x'},
      'solution': ['b1b2', 'b2b3', 'b3b4'],
    };

    test('keepsSolvable rejects a move into a dead end', () {
      final r = MoveTaskRuntime(
        taskOf<ReachSquareTask>(bunny('keepsSolvable')),
      );
      expect(r.accepts(mv('b1c2')), isFalse);
      expect(r.accepts(mv('b1b2')), isTrue);
    });

    test('anyLegal accepts the dead end too', () {
      final r = MoveTaskRuntime(taskOf<ReachSquareTask>(bunny('anyLegal')));
      expect(r.accepts(mv('b1c2')), isTrue);
    });

    test('solution follows the authored line and its alternatives', () {
      final task = taskOf<ReachSquareTask>({
        'id': 'r',
        'type': 'reachSquare',
        'position': {'placement': '5/5/5/5/R4'},
        'piece': 'a1',
        'target': 'b2',
        'acceptPolicy': 'solution',
        'voice': {'instruction': 'uhu.test.x'},
        'solution': ['a1a2', 'a2b2'],
        'alternativeSolutions': [
          ['a1b1', 'b1b2'],
        ],
      });
      final r = MoveTaskRuntime(task);
      expect(r.accepts(mv('a1a2')), isTrue);
      expect(r.accepts(mv('a1b1')), isTrue);
      expect(r.accepts(mv('a1a3')), isFalse);
      r.play(mv('a1b1'));
      expect(r.accepts(mv('b1b2')), isTrue);
      expect(r.accepts(mv('a2b2')), isFalse);
      expect(r.hintSquares(), {sq('b2')});
      expect(r.play(mv('b1b2')).solved, isTrue);
      expect(r.accepts(mv('b2b3')), isFalse, reason: 'solved');
    });

    test('off the authored line, hints come from search', () {
      final task = taskOf<ReachSquareTask>({
        'id': 'r',
        'type': 'reachSquare',
        'position': {'placement': '5/5/5/5/R4'},
        'piece': 'a1',
        'target': 'e5',
        'acceptPolicy': 'keepsSolvable',
        'voice': {'instruction': 'uhu.test.x'},
        'solution': ['a1a5', 'a5e5'],
        'alternativeSolutions': [
          ['a1e1', 'e1e5'],
        ],
      });
      final r = MoveTaskRuntime(task)..play(mv('a1c1'));
      final hint = r.nextHintMove()!;
      expect(r.solver.distance(r.state.apply(hint)), 1);
      expect(r.overPar, isFalse);
      r
        ..play(hint)
        ..play(r.nextHintMove()!);
      expect(r.isSolved, isTrue);
      expect(r.overPar, isTrue);
    });

    test('collectCarrots without captures refuses capturing moves', () {
      final task = taskOf<CollectCarrotsTask>({
        'id': 'c',
        'type': 'collectCarrots',
        'position': {'placement': '5/5/p4/5/R4'},
        'carrots': ['e1'],
        'allowCaptures': false,
        'acceptPolicy': 'anyLegal',
        'voice': {'instruction': 'uhu.test.x'},
        'solution': ['a1e1'],
      });
      final r = MoveTaskRuntime(task);
      expect(r.accepts(mv('a1a3')), isFalse);
      expect(r.accepts(mv('a1a2')), isTrue);
    });
  });

  group('solver', () {
    test('BFS distance and bounded search', () {
      final task = taskOf<CollectCarrotsTask>({
        'id': 'c',
        'type': 'collectCarrots',
        'position': {'placement': '5/5/5/5/N4'},
        'carrots': ['e5'],
        'acceptPolicy': 'keepsSolvable',
        'voice': {'instruction': 'uhu.test.x'},
        'solution': ['a1b3', 'b3c5', 'c5d3', 'd3e5'],
      });
      final start = GoalState.start(task);
      expect(TaskSolver(task).distance(start), 4);
      expect(TaskSolver(task, maxDepth: 3).distance(start), isNull);
      expect(TaskSolver(task, maxStates: 3).distance(start), isNull);
    });

    test('capture mode any wins on the first target', () {
      final task = taskOf<CaptureTask>({
        'id': 'k',
        'type': 'capture',
        'position': {'placement': 'p3p/5/5/5/R4'},
        'targets': ['a5', 'e5'],
        'mode': 'any',
        'voice': {'instruction': 'uhu.test.x'},
        'solution': ['a1a5'],
      });
      final r = MoveTaskRuntime(task);
      expect(r.hintSquares(), {sq('a1'), sq('a5')});
      expect(r.play(mv('a1a5')).solved, isTrue);
    });
  });

  group('tap runtime', () {
    test('any mode hint is the first target', () {
      final r = TapTaskRuntime.tapSquares(
        taskOf<TapSquaresTask>(fillerTap('t')..['targets'] = ['b2', 'a1']),
      );
      expect(r.hintSquares(), {sq('b2')});
      expect(r.tap(sq('c3')), TapOutcome.miss);
      expect(r.tap(sq('a1')), TapOutcome.solved);
    });
  });
}
