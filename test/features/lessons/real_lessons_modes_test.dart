// Every shipped lesson through the LessonEngine in BOTH age modes (the
// debug switch lets a lesson run in the other mode), clean, with mistakes,
// and with the app sent to the background in every task.
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_test_utils.dart';

/// A square of the task's board that is a miss for a tap task.
Square? _missSquare(LessonTask task) {
  final Set<Square> ok;
  switch (task) {
    case TapSquaresTask(:final targets, :final neutral):
      ok = {...targets, ...neutral};
    case WhereCanGoTask(:final piece, :final position):
      ok = {piece, ...position.reachableSquares(piece)};
    default:
      return null;
  }
  for (final s in task.position.size.squares) {
    if (!ok.contains(s)) return s;
  }
  return null;
}

/// Plays [lesson] to the reward. Returns the expected hint points.
int _play(
  Harness h,
  Lesson lesson, {
  int mistakes = 0,
  bool pauseEveryTask = false,
}) {
  var expectedPoints = 0;
  void bg() {
    if (!pauseEveryTask) return;
    h.engine.pause();
    h.elapse(const Duration(seconds: 45));
    h.engine.resume();
    h.ms(600);
  }

  h.engine.start();
  h.elapse(const Duration(seconds: 10));
  expect(h.s.playVisible, isTrue);
  if (pauseEveryTask) {
    bg();
    expect(h.s.phase, LessonPhase.intro);
  }
  h.engine.play();
  for (final (i, task) in lesson.tasks.indexed) {
    expect(h.s.taskIndex, i, reason: task.id);
    switch (task) {
      case WatchTask():
        if (pauseEveryTask) {
          h.ms(300);
          bg();
          expect(h.s.taskIndex, i, reason: '${task.id}: demo restarts');
        }
        Move? animated;
        for (var t = 0; t < 600 && h.s.taskIndex == i; t++) {
          final last = h.s.lastMove;
          if (last != null && last != animated) {
            animated = last;
            h.engine.onMoveAnimationEnd(last);
          }
          h.ms(50);
        }
      case TapSquaresTask() || WhereCanGoTask():
        h.elapse(const Duration(seconds: 5));
        bg();
        expect(h.s.boardEnabled, isTrue, reason: task.id);
        final miss = _missSquare(task);
        if (miss != null) {
          for (var m = 0; m < mistakes; m++) {
            h.engine.onSquareTap(miss);
          }
          expectedPoints += mistakes.clamp(0, 2);
        }
        for (final s in task.solution) {
          h.engine.onSquareTap(Square.parse(s));
        }
        expect(h.s.phase, LessonPhase.celebrating, reason: task.id);
        h.ms(1200);
      case MoveTask(:final solutionMoves):
        h.elapse(const Duration(seconds: 5));
        bg();
        expect(h.s.boardEnabled, isTrue, reason: task.id);
        for (var m = 0; m < mistakes; m++) {
          // A drop off the board / onto its own square: always a mistake.
          h.engine.onIllegalAttempt(
            solutionMoves.first.from,
            solutionMoves.first.from,
          );
        }
        expectedPoints += mistakes.clamp(0, 2);
        for (final m in solutionMoves) {
          expect(h.move(m.uci), isTrue, reason: '${task.id} ${m.uci}');
        }
        expect(h.s.phase, LessonPhase.celebrating, reason: task.id);
        h.ms(1200);
    }
  }
  expect(h.s.phase, LessonPhase.reward);
  if (pauseEveryTask) bg();
  h.elapse(const Duration(seconds: 10));
  return expectedPoints;
}

void main() {
  final files =
      Directory('assets/content/lessons')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final lessons = [
    for (final f in files)
      parseLesson(f.readAsStringSync(), source: f.uri.pathSegments.last),
  ];

  test('there are lessons for both age modes', () {
    expect(lessons.where((l) => l.isToddler), isNotEmpty);
    expect(lessons.where((l) => !l.isToddler), isNotEmpty);
  });

  for (final lesson in lessons) {
    group(lesson.id, () {
      for (final mode in AgeMode.values) {
        test('${mode.name}: clean run → 3 stars', () {
          fakeAsync((async) {
            final h = Harness(async, lesson, mode: mode);
            final points = _play(h, lesson);
            expect(points, 0);
            expect(h.s.result!.stars, 3);
            expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
            h.engine.dispose();
          });
        });

        for (final mistakes in [1, 2, 3]) {
          test('${mode.name}: $mistakes mistake(s) per task → stars by the '
              'thresholds (toddler always 3)', () {
            fakeAsync((async) {
              final h = Harness(async, lesson, mode: mode);
              final points = _play(h, lesson, mistakes: mistakes);
              final result = h.cuesOf<CueLessonCompleted>().single.result;
              expect(result.hintPoints, points);
              expect(
                result.stars,
                mode == AgeMode.toddler ? 3 : lesson.stars.starsFor(points),
              );
              expect(result.stars, inInclusiveRange(1, 3));
              h.engine.dispose();
            });
          });
        }

        test('${mode.name}: background in every phase still completes', () {
          fakeAsync((async) {
            final h = Harness(async, lesson, mode: mode);
            _play(h, lesson, pauseEveryTask: true);
            expect(h.s.result!.stars, 3);
            expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
            expect(
              h.s.completedTasks,
              lesson.tasks.length,
              reason: 'every task (demos too) stamped exactly once',
            );
            h.engine.dispose();
          });
        });
      }
    });
  }
}
