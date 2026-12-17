// Plays every shipped lesson through the LessonEngine with its authored
// solutions: each must reach the reward with 3 stars and no hint points.
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_test_utils.dart';

void main() {
  final files =
      Directory('assets/content/lessons')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final f in files) {
    final lesson = parseLesson(
      f.readAsStringSync(),
      source: f.uri.pathSegments.last,
    );
    test('${lesson.id} plays to the reward with 3 stars', () {
      fakeAsync((async) {
        final mode = lesson.isToddler ? AgeMode.toddler : AgeMode.junior;
        final h = Harness(async, lesson, mode: mode);
        h.engine.start();
        h.elapse(const Duration(seconds: 10));
        expect(h.s.playVisible, isTrue);
        h.engine.play();
        for (final (i, task) in lesson.tasks.indexed) {
          expect(h.s.taskIndex, i, reason: task.id);
          switch (task) {
            case WatchTask():
              Move? animated;
              for (var t = 0; t < 400 && h.s.taskIndex == i; t++) {
                final last = h.s.lastMove;
                if (last != null && last != animated) {
                  animated = last;
                  h.engine.onMoveAnimationEnd(last);
                }
                h.ms(50);
              }
            case TapSquaresTask() || WhereCanGoTask():
              h.elapse(const Duration(seconds: 5));
              expect(h.s.boardEnabled, isTrue, reason: task.id);
              for (final s in task.solution) {
                h.engine.onSquareTap(Square.parse(s));
              }
              expect(h.s.phase, LessonPhase.celebrating, reason: task.id);
              h.ms(1200);
            case MoveTask(:final solutionMoves):
              h.elapse(const Duration(seconds: 5));
              for (final m in solutionMoves) {
                expect(h.move(m.uci), isTrue, reason: '${task.id} ${m.uci}');
              }
              expect(h.s.phase, LessonPhase.celebrating, reason: task.id);
              h.ms(1200);
          }
        }
        expect(h.s.phase, LessonPhase.reward);
        expect(h.s.result!.stars, 3);
        expect(h.s.hintPoints, 0);
        expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
        h.engine.dispose();
      });
    });
  }
}
