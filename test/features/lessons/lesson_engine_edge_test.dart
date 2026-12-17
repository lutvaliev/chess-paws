// QA edge cases for the LessonEngine: star boundaries, pause / resume in
// every phase, tap spam and double events, leaving mid-lesson.
//
// Test steps read top to bottom; cascades would hide the timeline.
// ignore_for_file: cascade_invocations

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/engine/lesson_voice_keys.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_test_utils.dart';

/// `all`-mode tap task: targets c2, c3, c4; c1 neutral.
Map<String, Object?> _tapAll() => {
  'id': 'tap_all',
  'type': 'tapSquares',
  'position': {'placement': '5/5/5/5/2P2'},
  'voice': {'instruction': 'uhu.test.tap_all'},
  'mode': 'all',
  'targets': ['c2', 'c3', 'c4'],
  'neutral': ['c1'],
  'solution': ['c2', 'c3', 'c4'],
};

Map<String, Object?> _reach() => {
  'id': 'reach',
  'type': 'reachSquare',
  'position': {'placement': '5/5/5/5/R4'},
  'piece': 'a1',
  'target': 'a5',
  'acceptPolicy': 'solution',
  'voice': {'instruction': 'uhu.test.reach'},
  'solution': ['a1a5'],
};

Map<String, Object?> _demo() => {
  'id': 'demo',
  'type': 'watch',
  'position': {'placement': '5/5/5/5/R4'},
  'steps': [
    {'voice': 'uhu.test.demo_1'},
    {'voice': 'uhu.test.demo_2', 'move': 'a1a4'},
  ],
  'solution': ['a1a4'],
};

/// Solves the current filler task (target a1, mode any).
void _solveFiller(Harness h) {
  h.engine.onSquareTap(sq('a1'));
}

/// Three fillers (a1, any). Misses on e5 cost points.
Lesson _fillers({
  AgeMode mode = AgeMode.junior,
  int three = 1,
  int two = 3,
}) => testLesson(const [], mode: mode, three: three, two: two);

void main() {
  group('star thresholds at their boundaries', () {
    test('StarThresholds.starsFor: every boundary, never 0', () {
      const t = StarThresholds(threeMaxHintPoints: 1, twoMaxHintPoints: 3);
      expect(
        [for (var p = 0; p <= 6; p++) t.starsFor(p)],
        [
          3, 3, 2, 2, 1, 1, 1, //
        ],
      );
      const strict = StarThresholds(threeMaxHintPoints: 0, twoMaxHintPoints: 0);
      expect(strict.starsFor(0), 3);
      expect(strict.starsFor(1), 1, reason: 'no 2-star band when equal');
      expect(strict.starsFor(1 << 20), 1);
    });

    // Points per task (1 miss = 1 point, 2 misses = 2, more = still 2).
    for (final (misses, points, stars) in [
      ([0, 0, 0], 0, 3),
      ([1, 0, 0], 1, 3), // == threeMax
      ([1, 1, 0], 2, 2), // threeMax + 1
      ([2, 1, 0], 3, 2), // == twoMax
      ([2, 2, 0], 4, 1), // twoMax + 1
      ([5, 0, 0], 2, 2), // 3rd+ mistakes in a step cost nothing
      ([9, 9, 9], 6, 1),
    ]) {
      test('junior: misses $misses → $points points → $stars stars', () {
        fakeAsync((async) {
          final h = Harness(async, _fillers())..startTasks();
          for (final n in misses) {
            for (var i = 0; i < n; i++) {
              h.engine.onSquareTap(sq('e5'));
            }
            _solveFiller(h);
            h.ms(1200);
          }
          expect(h.s.phase, LessonPhase.reward);
          expect(h.s.hintPoints, points);
          expect(h.s.result!.stars, stars);
          expect(
            h.cuesOf<CueLessonCompleted>().single.result.stars,
            stars,
          );
        });
      });
    }

    test('idle help never costs points (junior and toddler)', () {
      for (final mode in AgeMode.values) {
        fakeAsync((async) {
          final h = Harness(async, _fillers(mode: mode), mode: mode)
            ..startTasks();
          h.elapse(const Duration(minutes: 2)); // replay, glow, doze
          // Toddler idle ends in a glow; junior only replays (D-018).
          expect(
            h.s.glowSquares,
            mode == AgeMode.toddler ? isNotEmpty : isEmpty,
            reason: mode.name,
          );
          expect(h.s.hintPoints, 0, reason: mode.name);
          for (var i = 0; i < 3; i++) {
            h.finishInstruction();
            _solveFiller(h);
            h.ms(1200);
          }
          expect(h.s.result!.stars, 3, reason: mode.name);
          expect(h.s.result!.hintPoints, 0, reason: mode.name);
        });
      }
    });
  });

  group('pause and resume in every phase', () {
    test('pause before start and resume without pause are no-ops', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers());
        h.engine.pause();
        h.engine.resume();
        expect(h.voice.stops, 0);
        expect(h.voice.repeats, 0);
        h.engine.start();
        h.engine.resume(); // Not paused: nothing.
        h.ms(600);
        expect(h.voice.repeats, 0);
        expect(h.s.phase, LessonPhase.intro);
      });
    });

    test('toddler intro (first play): Play shows on resume, intro replays, '
        'tap_play idle still works', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          _fillers(mode: AgeMode.toddler),
          mode: AgeMode.toddler,
        );
        h.engine.start();
        h.ms(300);
        expect(h.s.playVisible, isFalse);
        h.engine.pause();
        h.elapse(const Duration(minutes: 5));
        expect(h.s.playVisible, isFalse, reason: 'nothing runs in background');
        expect(h.voice.keys, isNot(contains(LessonVoiceKeys.tapPlay)));
        h.engine.resume();
        expect(h.s.playVisible, isTrue);
        h.ms(501);
        expect(h.voice.repeats, 1);
        expect(h.voice.said.last.keys, ['uhu.test.intro']);
        h.ms(1000 + 10000 + 10);
        expect(
          h.voice.keys.where((k) => k == LessonVoiceKeys.tapPlay),
          hasLength(1),
        );
        expect(h.s.phase, LessonPhase.intro, reason: 'never auto-starts');
      });
    });

    test('double pause / double resume behave like one', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())
          ..startTasks()
          ..finishInstruction();
        h.engine.pause();
        h.engine.pause();
        h.engine.resume();
        h.engine.resume();
        h.ms(600);
        expect(h.voice.repeats, 1);
      });
    });

    test('toddler instruction gate: resume opens the board', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          _fillers(mode: AgeMode.toddler),
          mode: AgeMode.toddler,
          lineDuration: const Duration(seconds: 3),
        )..engine.start();
        h.elapse(const Duration(seconds: 5));
        h.engine.play();
        h.ms(500);
        expect(h.s.boardEnabled, isFalse);
        h.engine.pause();
        h.elapse(const Duration(seconds: 30));
        expect(h.s.boardEnabled, isFalse);
        h.engine.resume();
        expect(h.s.boardEnabled, isTrue);
        _solveFiller(h);
        expect(h.s.phase, LessonPhase.celebrating);
      });
    });

    test('task: idle help is frozen in background (no glow, no doze)', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          _fillers(mode: AgeMode.toddler),
          mode: AgeMode.toddler,
        )..startTasks();
        h.finishInstruction();
        h.engine.pause();
        final said = h.voice.said.length;
        h.elapse(const Duration(minutes: 10));
        expect(h.voice.said, hasLength(said));
        expect(h.s.glowSquares, isEmpty);
        expect(h.s.dozing, isFalse);
      });
    });

    test('celebrating: resume moves on once; progress is not doubled', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())
          ..startTasks()
          ..finishInstruction();
        _solveFiller(h);
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.s.completedTasks, 1);
        h.engine.pause();
        h.elapse(const Duration(minutes: 1));
        expect(h.s.phase, LessonPhase.celebrating);
        h.engine.resume();
        expect(h.s.phase, LessonPhase.task);
        expect(h.s.taskIndex, 1);
        expect(h.s.completedTasks, 1);
        h.ms(5000);
        expect(h.s.taskIndex, 1, reason: 'the old success hold is gone');
      });
    });

    test('celebrating the last task: resume opens the reward, saved once', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())..startTasks();
        for (var i = 0; i < 3; i++) {
          h.finishInstruction();
          _solveFiller(h);
          if (i < 2) h.ms(1200);
        }
        h.engine.pause();
        expect(h.cuesOf<CueLessonCompleted>(), isEmpty);
        h.engine.resume();
        expect(h.s.phase, LessonPhase.reward);
        h.elapse(const Duration(seconds: 5));
        expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
      });
    });

    test('reward before Uhu speaks: the stars line waits for resume', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())..startTasks();
        for (var i = 0; i < 3; i++) {
          h.finishInstruction();
          _solveFiller(h);
          h.ms(1200);
        }
        expect(h.s.phase, LessonPhase.reward);
        h.ms(500);
        h.engine.pause();
        h.elapse(const Duration(minutes: 1));
        expect(h.voice.keys, isNot(contains(LessonVoiceKeys.lessonStars)));
        h.engine.resume();
        h.ms(1501);
        expect(
          h.voice.keys.where((k) => k == LessonVoiceKeys.lessonStars),
          hasLength(1),
        );
        expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
      });
    });

    test(
      'reward after Uhu spoke: resume replays the choice, not the stars',
      () {
        fakeAsync((async) {
          final h = Harness(async, _fillers())..startTasks();
          for (var i = 0; i < 3; i++) {
            h.finishInstruction();
            _solveFiller(h);
            h.ms(1200);
          }
          h.ms(1600);
          h.engine.pause();
          h.engine.resume();
          h.ms(501);
          expect(h.voice.repeats, 1);
          expect(
            h.voice.keys.where((k) => k == LessonVoiceKeys.lessonStars),
            hasLength(1),
          );
          expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
        });
      },
    );

    test('watch demo: resume restarts the demo from its start position', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([_demo()]))..startTasks();
        h.ms(3300); // Mid-demo, after the move.
        expect(h.s.lastMove, isNotNull);
        h.engine.pause();
        h.elapse(const Duration(minutes: 1));
        expect(h.s.taskIndex, 0, reason: 'the demo never ran in background');
        h.engine.resume();
        expect(h.s.lastMove, isNull);
        expect(h.s.position, h.lesson.tasks.first.position);
        expect(h.voice.said.last.keys, ['uhu.test.demo_1']);
        h.elapse(const Duration(seconds: 10));
        expect(h.s.taskIndex, 1);
        expect(h.s.completedTasks, 1, reason: 'the demo counts once');
      });
    });
  });

  group('tap spam and double events', () {
    test('Play twice (double tap) starts task 1 once', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())..engine.start();
        h.engine.play();
        final instr = h.voice.keys
            .where((k) => k == 'uhu.test.filler_0')
            .length;
        h.engine.play();
        h.engine.play();
        expect(h.s.taskIndex, 0);
        expect(h.s.phase, LessonPhase.task);
        expect(
          h.voice.keys.where((k) => k == 'uhu.test.filler_0'),
          hasLength(instr),
        );
      });
    });

    test('toddler: Play before it is shown is ignored', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          _fillers(mode: AgeMode.toddler),
          mode: AgeMode.toddler,
        )..engine.start();
        h.engine.play();
        expect(h.s.phase, LessonPhase.intro);
      });
    });

    test('tapping a found target again: twinkle, never a mistake', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([_tapAll()]))
          ..startTasks()
          ..finishInstruction();
        h.engine.onSquareTap(sq('c2'));
        for (var i = 0; i < 10; i++) {
          h.engine.onSquareTap(sq('c2'));
          h.engine.onSquareTap(sq('c1')); // neutral
        }
        expect(h.cuesOf<CueTwinkle>(), hasLength(10));
        expect(h.cuesOf<CueMiss>(), isEmpty);
        expect(h.s.hintPoints, 0);
      });
    });

    test(
      'taps during the celebration are ignored (no points, one success)',
      () {
        fakeAsync((async) {
          final h = Harness(async, _fillers())
            ..startTasks()
            ..finishInstruction();
          _solveFiller(h);
          for (var i = 0; i < 20; i++) {
            h.engine.onSquareTap(sq('a1'));
            h.engine.onSquareTap(sq('e5'));
            h.engine.onTouch();
            h.engine.repeat();
          }
          expect(h.cuesOf<CueTaskSolved>(), hasLength(1));
          expect(h.s.hintPoints, 0);
          expect(h.s.completedTasks, 1);
          expect(h.voice.repeats, 0, reason: 'repeat is off while celebrating');
          h.ms(1200);
          expect(h.s.taskIndex, 1);
        });
      },
    );

    test('the solving move delivered twice counts once', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([_reach()]))
          ..startTasks()
          ..finishInstruction();
        h.engine.onMove(mv('a1a5'));
        h.engine.onMove(mv('a1a5'));
        h.engine.onIllegalAttempt(sq('a1'), sq('b2'));
        expect(h.cuesOf<CueTaskSolved>(), hasLength(1));
        expect(h.s.completedTasks, 1);
        expect(h.s.hintPoints, 0);
      });
    });

    test('a stray animation end or board event in the intro does nothing', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([_reach()]))..engine.start();
        h.engine.onMoveAnimationEnd(mv('a1a5'));
        h.engine.onMove(mv('a1a5'));
        h.engine.onIllegalAttempt(sq('a1'), sq('b2'));
        h.engine.onSquareTap(sq('a1'));
        h.engine.onPieceHasNoMoves(sq('a1'));
        expect(h.s.phase, LessonPhase.intro);
        expect(h.s.hintPoints, 0);
        expect(h.cues, isEmpty);
      });
    });

    test('reward: board events and repeat spam never re-save', () {
      fakeAsync((async) {
        final h = Harness(async, _fillers())..startTasks();
        for (var i = 0; i < 3; i++) {
          h.finishInstruction();
          _solveFiller(h);
          h.ms(1200);
        }
        for (var i = 0; i < 10; i++) {
          h.engine.onSquareTap(sq('a1'));
          h.engine.repeat();
          h.engine.play();
        }
        h.elapse(const Duration(seconds: 30));
        expect(h.cuesOf<CueLessonCompleted>(), hasLength(1));
        expect(h.s.phase, LessonPhase.reward);
      });
    });
  });

  group('leaving mid-lesson saves nothing', () {
    for (final (label, steps) in <(String, void Function(Harness))>[
      ('intro', (h) => h.engine.start()),
      (
        'task',
        (h) => h
          ..startTasks()
          ..finishInstruction(),
      ),
      (
        'celebrating the last task',
        (h) {
          h.startTasks();
          for (var i = 0; i < 3; i++) {
            h.finishInstruction();
            _solveFiller(h);
            if (i < 2) h.ms(1200);
          }
        },
      ),
      (
        'paused',
        (h) {
          h.startTasks();
          h.engine.pause();
        },
      ),
    ]) {
      test('dispose in $label: no result, silence afterwards', () {
        fakeAsync((async) {
          final h = Harness(async, _fillers());
          steps(h);
          h.engine.dispose();
          final said = h.voice.said.length;
          final states = h.states.length;
          h.engine.resume();
          h.engine.play();
          h.engine.repeat();
          h.elapse(const Duration(minutes: 2));
          expect(h.cuesOf<CueLessonCompleted>(), isEmpty);
          expect(h.voice.said, hasLength(said));
          expect(h.states, hasLength(states));
        });
      });
    }
  });
}
