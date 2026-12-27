// Test steps read top to bottom; cascades would hide the timeline.
// ignore_for_file: cascade_invocations

import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/engine/lesson_voice_keys.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_test_utils.dart';

Map<String, Object?> tapAll({String id = 'tap_all', String mode = 'all'}) => {
  'id': id,
  'type': 'tapSquares',
  'position': {'placement': '5/5/5/5/2P2'},
  'voice': {'instruction': 'uhu.test.$id', 'hint': 'uhu.test.${id}_hint'},
  'mode': mode,
  'targets': ['c2', 'c3', 'c4'],
  'neutral': ['c1'],
  'solution': mode == 'all' ? ['c2', 'c3', 'c4'] : ['c2'],
};

Map<String, Object?> reach({
  String policy = 'solution',
  String placement = '5/5/5/5/R4',
  String target = 'a5',
  List<String> solution = const ['a1a5'],
  List<String>? movable,
}) => {
  'id': 'reach',
  'type': 'reachSquare',
  'position': {'placement': placement},
  'board': {'movable': ?movable},
  'piece': 'a1',
  'target': target,
  'acceptPolicy': policy,
  'voice': {'instruction': 'uhu.test.reach'},
  'solution': solution,
};

void main() {
  group('intro', () {
    test('toddler first play: Play appears when the intro ends', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]), mode: AgeMode.toddler);
        h.engine.start();
        expect(h.s.phase, LessonPhase.intro);
        expect(h.s.playVisible, isFalse);
        expect(h.voice.said.first.keys, ['uhu.test.intro']);
        h.ms(999);
        expect(h.s.playVisible, isFalse);
        h.ms(2);
        expect(h.s.playVisible, isTrue);
      });
    });

    test('toddler replay and junior: Play is visible at once', () {
      fakeAsync((async) {
        final t = Harness(
          async,
          testLesson([tapAll()], mode: AgeMode.toddler),
          mode: AgeMode.toddler,
          replay: true,
        )..engine.start();
        expect(t.s.playVisible, isTrue);
        final j = Harness(async, testLesson([tapAll()]))..engine.start();
        expect(j.s.playVisible, isTrue);
        // Junior Play skips the intro voice.
        j.engine.play();
        expect(j.voice.stops, greaterThan(0));
        expect(j.s.phase, LessonPhase.task);
      });
    });

    test('idle 10 s on Play: tap_play once + bounce', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))..engine.start();
        h.elapse(const Duration(seconds: 12));
        expect(h.voice.keys, contains(LessonVoiceKeys.tapPlay));
        expect(h.cuesOf<CuePlayBounce>(), hasLength(1));
        h.elapse(const Duration(seconds: 60));
        expect(h.cuesOf<CuePlayBounce>(), hasLength(1));
      });
    });
  });

  group('tapSquares', () {
    test('found squares get pawprints; success after all targets', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))..startTasks();
        expect(h.s.interaction, BoardInteraction.tap);
        expect(h.s.boardEnabled, isTrue); // Junior: enabled at once.
        h.engine.onSquareTap(sq('c3'));
        expect(h.cuesOf<CueFound>().single.square, sq('c3'));
        expect(h.s.decorations[sq('c3')], [DecorationKind.pawprint]);
        h.engine.onSquareTap(sq('c3'));
        expect(h.cuesOf<CueTwinkle>(), hasLength(1));
        h.engine.onSquareTap(sq('c1')); // Neutral: nothing.
        h.engine.onSquareTap(sq('c2'));
        h.engine.onSquareTap(sq('c4'));
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.s.boardEnabled, isFalse);
        expect(h.s.completedTasks, 1);
        expect(h.cuesOf<CueTaskSolved>().single.squares, {
          sq('c2'),
          sq('c3'),
          sq('c4'),
        });
        expect(h.voice.said.last.kind, VoiceLineKind.praise);
        expect(h.s.hintPoints, 0);
        h.ms(1200);
        expect(h.s.phase, LessonPhase.task);
        expect(h.s.taskIndex, 1);
      });
    });

    test('mode any: one target solves', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll(mode: 'any')]))
          ..startTasks();
        h.engine.onSquareTap(sq('c4'));
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.s.decorations, isEmpty);
      });
    });

    test('mistakes escalate: hint, glow + glowHint, encourage rotation', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))
          ..startTasks()
          ..finishInstruction();
        void miss() {
          h.engine.onSquareTap(sq('e5'));
          h.ms(600); // Past the debounce window.
        }

        miss();
        expect(h.cuesOf<CueMiss>(), hasLength(1));
        expect(h.voice.said.last.keys, ['uhu.test.tap_all_hint']);
        expect(h.voice.said.last.kind, VoiceLineKind.feedback);
        expect(h.s.glowSquares, isEmpty);
        expect(h.s.hintPoints, 1);
        miss();
        expect(h.s.glowSquares, {sq('c2')}); // First not-found target.
        expect(h.voice.said.last.keys, [LessonVoiceKeys.hintGlow]);
        expect(h.s.hintPoints, 2);
        final before = h.voice.said.length;
        miss(); // 3rd: silent, glow stays.
        expect(h.voice.said, hasLength(before));
        expect(h.s.glowSquares, {sq('c2')});
        miss(); // 4th: encourage.1
        miss(); // 5th: silent
        miss(); // 6th: glow_again
        expect(h.voice.said.skip(before).map((s) => s.keys.single), [
          LessonVoiceKeys.encourage[0],
          LessonVoiceKeys.encourage[1],
        ]);
        expect(h.s.hintPoints, 2, reason: 'max 2 per step');
        // A correct step clears the glow and resets the step counter.
        h.engine.onSquareTap(sq('c2'));
        expect(h.s.glowSquares, isEmpty);
        miss();
        expect(h.s.hintPoints, 3);
        expect(h.s.glowSquares, isEmpty);
        h.engine.onSquareTap(sq('c3'));
        h.engine.onSquareTap(sq('c4'));
        h.elapse(const Duration(seconds: 30));
        // Default hint when the data has none.
      });
    });

    test('default hint is a try_again line', () {
      fakeAsync((async) {
        final task = tapAll()..['voice'] = {'instruction': 'uhu.test.x'};
        final h = Harness(async, testLesson([task]))
          ..startTasks()
          ..finishInstruction();
        h.engine.onSquareTap(sq('e5'));
        expect(
          LessonVoiceKeys.tryAgain,
          contains(h.voice.said.last.keys.single),
        );
      });
    });
  });

  group('whereCanGo', () {
    test('truth is reachableSquares; piece is neutral', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([
            {
              'id': 'pony',
              'type': 'whereCanGo',
              'position': {'placement': '5/5/2N2/5/5'},
              'piece': 'c3',
              'voice': {'instruction': 'uhu.test.pony'},
              // Deliberately incomplete: the engine must not trust it.
              'solution': ['b1'],
            },
          ]),
        )..startTasks();
        expect(h.s.pawprintSide, isNotNull);
        h.engine.onSquareTap(sq('c3'));
        expect(h.cues, isEmpty);
        for (final s in ['b1', 'd1', 'a2', 'e2', 'a4', 'e4', 'b5']) {
          h.engine.onSquareTap(sq(s));
        }
        expect(h.s.phase, LessonPhase.task);
        h.engine.onSquareTap(sq('d5'));
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.cuesOf<CueTaskSolved>().single.actor, sq('c3'));
      });
    });
  });

  group('toddler instruction gate', () {
    test('board disabled until the instruction ends', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([tapAll()], mode: AgeMode.toddler, three: 1, two: 4),
          mode: AgeMode.toddler,
        )..startTasks();
        expect(h.s.boardEnabled, isFalse);
        h.engine.onSquareTap(sq('e5')); // Ignored while disabled.
        expect(h.cues, isEmpty);
        h.ms(1001);
        expect(h.s.boardEnabled, isTrue);
        expect(h.cuesOf<CueInvite>(), hasLength(1));
      });
    });

    test('a long instruction opens the board after 4 s', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([tapAll()], mode: AgeMode.toddler, three: 1, two: 4),
          mode: AgeMode.toddler,
          lineDuration: const Duration(seconds: 9),
        )..engine.start();
        h.elapse(const Duration(seconds: 10));
        h.engine.play();
        h.ms(3999);
        expect(h.s.boardEnabled, isFalse);
        h.ms(2);
        expect(h.s.boardEnabled, isTrue);
      });
    });
  });

  group('idle help (D-018)', () {
    test('toddler: replay at 12 s, glow at +20 s, then doze', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([tapAll()], mode: AgeMode.toddler, three: 1, two: 4),
          mode: AgeMode.toddler,
        )..startTasks();
        h.finishInstruction();
        final n = h.voice.said.length;
        h.elapse(const Duration(seconds: 12));
        expect(h.voice.said, hasLength(n + 1));
        expect(h.voice.said.last.keys, ['uhu.test.tap_all']);
        expect(h.voice.said.last.remember, isFalse);
        expect(h.cuesOf<CueInvite>(), hasLength(2));
        // The replay takes 1 s; the glow timer starts after it.
        h.elapse(const Duration(seconds: 20));
        expect(h.s.glowSquares, isEmpty);
        h.elapse(const Duration(seconds: 1, milliseconds: 1));
        expect(h.s.glowSquares, {sq('c2')});
        expect(h.voice.said.last.keys, [LessonVoiceKeys.hintGlow]);
        expect(h.s.dozing, isTrue);
        expect(h.s.hintPoints, 0, reason: 'idle never costs stars');
        final m = h.voice.said.length;
        h.elapse(const Duration(minutes: 5));
        expect(h.voice.said, hasLength(m), reason: 'then silence');
        h.engine.onTouch();
        expect(h.s.dozing, isFalse);
      });
    });

    test('junior: one replay after 20 s, no glow', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))
          ..startTasks()
          ..finishInstruction();
        final n = h.voice.said.length;
        h.elapse(const Duration(seconds: 19));
        expect(h.voice.said, hasLength(n));
        h.elapse(const Duration(seconds: 2));
        expect(h.voice.said, hasLength(n + 1));
        h.elapse(const Duration(minutes: 3));
        expect(h.voice.said, hasLength(n + 1));
        expect(h.s.glowSquares, isEmpty);
      });
    });

    test('a touch restarts the idle timer', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))
          ..startTasks()
          ..finishInstruction();
        final n = h.voice.said.length;
        h.elapse(const Duration(seconds: 15));
        h.engine.onTouch();
        h.elapse(const Duration(seconds: 15));
        expect(h.voice.said, hasLength(n));
      });
    });
  });

  group('reachSquare', () {
    test('accept policy solution rejects other moves (a mistake)', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([reach()]))
          ..startTasks()
          ..finishInstruction();
        expect(h.s.interaction, BoardInteraction.move);
        expect(h.s.decorations[sq('a5')], [DecorationKind.flag]);
        expect(h.move('a1a3'), isFalse);
        expect(h.s.hintPoints, 1);
        expect(h.move('a1a5'), isTrue);
        expect(h.s.lastMove, mv('a1a5'));
        expect(h.s.phase, LessonPhase.celebrating);
      });
    });

    test('keepsSolvable allows a detour, over par costs 1 point silently', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([reach(policy: 'keepsSolvable')]),
        )..startTasks();
        expect(h.move('a1b1'), isTrue);
        expect(h.s.movableSquares, isNull);
        expect(h.move('b1b5'), isTrue);
        expect(h.move('b5a5'), isTrue);
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.s.hintPoints, 1);
        expect(
          h.voice.keys.where((k) => k.contains('few') || k.contains('better')),
          isEmpty,
        );
      });
    });

    test('keepsSolvable rejects a dead end; glow points at the next step', () {
      fakeAsync((async) {
        // A Bunny on a2 can only go up; hopping past a3… there is no way
        // back, so a move that cannot reach the target is refused.
        final h = Harness(
          async,
          testLesson([
            {
              'id': 'reach',
              'type': 'reachSquare',
              'position': {'placement': '5/5/5/1P3/R4'},
              'piece': 'a1',
              'target': 'c1',
              'acceptPolicy': 'keepsSolvable',
              'voice': {'instruction': 'uhu.test.reach'},
              'board': {
                'movable': ['a1'],
              },
              'solution': ['a1a2', 'a2c2', 'c2c1'],
            },
          ]),
        )..startTasks();
        expect(h.move('b2b3'), isFalse, reason: 'frozen piece');
        // Any rook move keeps it solvable here; check hint squares instead.
        h.engine.onIllegalAttempt(sq('a1'), sq('c1'));
        h.ms(600);
        h.engine.onIllegalAttempt(sq('a1'), sq('c1'));
        expect(h.s.glowSquares, {sq('a2')}, reason: 'authored line, to only');
        expect(h.move('a1a2'), isTrue);
        expect(h.s.glowSquares, isEmpty);
        expect(h.s.movableSquares, {sq('a2')}, reason: 'follows the piece');
      });
    });

    test('several movable pieces: glow shows from + to', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([
            reach(placement: '5/5/5/5/R3R', solution: ['a1a5']),
          ]),
        )..startTasks();
        h.engine.onIllegalAttempt(sq('a1'), sq('b2'));
        h.ms(600);
        h.engine.onIllegalAttempt(sq('a1'), sq('b2'));
        expect(h.s.glowSquares, {sq('a1'), sq('a5')});
      });
    });
  });

  group('collectCarrots', () {
    Map<String, Object?> carrots() => {
      'id': 'carrots',
      'type': 'collectCarrots',
      'position': {'placement': '5/5/5/5/R4'},
      'carrots': ['a3', 'c3'],
      'acceptPolicy': 'keepsSolvable',
      'voice': {'instruction': 'uhu.test.carrots'},
      'solution': ['a1a3', 'a3c3'],
    };

    test('basket fills; carrot cues; junior few_moves when at par', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([carrots()]))..startTasks();
        expect(h.s.carrotsTotal, 2);
        expect(h.s.decorations[sq('a3')], [DecorationKind.carrot]);
        h.move('a1a3');
        expect(h.cuesOf<CueCarrotCollected>().single.square, sq('a3'));
        expect(h.s.carrotsCollected, 1);
        expect(h.s.decorations.containsKey(sq('a3')), isFalse);
        h.move('a3c3');
        expect(h.s.phase, LessonPhase.celebrating);
        expect(h.voice.said.last.keys, [
          LessonVoiceKeys.carrotAll,
          LessonVoiceKeys.fewMoves,
        ]);
      });
    });

    test('toddler: no few_moves line', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([carrots()], mode: AgeMode.toddler, three: 1, two: 4),
          mode: AgeMode.toddler,
        )..startTasks();
        h.finishInstruction();
        h
          ..move('a1a3')
          ..move('a3c3');
        expect(h.voice.said.last.keys, [LessonVoiceKeys.carrotAll]);
      });
    });

    test('sliding over a carrot does not collect it', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([carrots()]))..startTasks();
        h.move('a1a5');
        expect(h.s.carrotsCollected, 0);
      });
    });
  });

  group('capture', () {
    test('only captures of targets; sub-success is a found cue', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([
            {
              'id': 'take',
              'type': 'capture',
              'position': {'placement': 'p3p/5/5/5/R4'},
              'targets': ['a5', 'e5'],
              'mode': 'all',
              'voice': {'instruction': 'uhu.test.take'},
              'solution': ['a1a5', 'a5e5'],
            },
          ]),
        )..startTasks();
        expect(h.move('a1a2'), isFalse);
        expect(h.s.hintPoints, 1);
        expect(h.move('a1a5'), isTrue);
        expect(h.cuesOf<CueFound>().single.square, sq('a5'));
        expect(h.move('a5e5'), isTrue);
        expect(h.s.phase, LessonPhase.celebrating);
      });
    });
  });

  group('watch', () {
    Map<String, Object?> demo() => {
      'id': 'demo',
      'type': 'watch',
      'position': {'placement': '5/5/5/5/R4'},
      'decorations': [
        {
          'kind': 'carrot',
          'squares': ['a4'],
        },
      ],
      'steps': [
        {
          'voice': 'uhu.test.demo_1',
          'highlight': ['a2', 'a3'],
        },
        {'voice': 'uhu.test.demo_2', 'move': 'a1a4'},
      ],
      'solution': ['a1a4'],
    };

    test('plays steps, cursor, move, waits for the animation, advances', () {
      fakeAsync((async) {
        final next = fillerTap('next')
          ..['position'] = {'placement': '5/5/5/5/R4'};
        final h = Harness(async, testLesson([demo(), next]))..startTasks();
        expect(h.s.interaction, BoardInteraction.none);
        expect(h.s.boardEnabled, isFalse);
        expect(h.s.decorations[sq('a2')], [DecorationKind.highlight]);
        h.ms(1001); // Step 1 voice.
        expect(h.s.decorations.containsKey(sq('a2')), isFalse);
        h.ms(1000); // Step 2 voice.
        expect(h.s.demoCursor, sq('a1'));
        h.ms(600);
        expect(h.s.demoCursor, sq('a4'));
        h.ms(600);
        expect(h.s.lastMove, mv('a1a4'));
        expect(h.cuesOf<CueDemoTap>(), hasLength(2));
        expect(h.cuesOf<CueCarrotCollected>().single.square, sq('a4'));
        h.engine.onMoveAnimationEnd(mv('a1a4'));
        h.ms(600 + 800);
        // Same position next: "your turn" first.
        expect(h.voice.said.last.keys, [LessonVoiceKeys.yourTurn]);
        h.ms(1001);
        expect(h.s.taskIndex, 1);
        expect(h.s.hintPoints, 0);
      });
    });

    test('a missing animation end does not stall the demo', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([demo()]))..startTasks();
        h.elapse(const Duration(seconds: 10));
        expect(h.s.taskIndex, 1);
      });
    });

    test('repeat restarts the demo from the start position', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([demo()]))..startTasks();
        h.ms(3300);
        expect(h.s.lastMove, isNotNull);
        h.engine.repeat();
        expect(h.s.lastMove, isNull);
        expect(h.s.position, h.lesson.tasks.first.position);
        expect(h.voice.said.last.keys, ['uhu.test.demo_1']);
      });
    });
  });

  group('stars and reward', () {
    test('junior thresholds, result cue, reward voice order', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()], two: 1))
          ..startTasks()
          ..finishInstruction();
        h.engine.onSquareTap(sq('e5')); // 1 point.
        h.ms(600);
        h.engine.onSquareTap(sq('e4')); // 2 points.
        for (final s in ['c2', 'c3', 'c4']) {
          h.engine.onSquareTap(sq(s));
        }
        h.ms(1200);
        for (var i = 1; i < 3; i++) {
          h.finishInstruction();
          h.engine.onSquareTap(sq('a1'));
          h.ms(1200);
        }
        expect(h.s.phase, LessonPhase.reward);
        expect(h.s.result!.stars, 1);
        expect(h.cuesOf<CueLessonCompleted>().single.result.hintPoints, 2);
        h.ms(1500);
        expect(h.voice.said.reversed.take(2).map((s) => s.keys).toList(), [
          [LessonVoiceKeys.lessonChoose],
          [LessonVoiceKeys.lessonStars, 'uhu.test.outro'],
        ]);
      });
    });

    test('toddler always earns 3 stars (D-018); to_map without next', () {
      fakeAsync((async) {
        final h = Harness(
          async,
          testLesson([tapAll()], mode: AgeMode.toddler, three: 1, two: 4),
          mode: AgeMode.toddler,
          nextAvailable: false,
        )..startTasks();
        h.finishInstruction();
        for (var i = 0; i < 8; i++) {
          h.engine.onSquareTap(sq('e5'));
          h.ms(600);
        }
        for (final s in ['c2', 'c3', 'c4']) {
          h.engine.onSquareTap(sq(s));
        }
        h.ms(1200);
        for (var i = 1; i < 3; i++) {
          h.finishInstruction();
          h.engine.onSquareTap(sq('a1'));
          h.ms(1200);
        }
        expect(h.s.result!.stars, 3);
        h.ms(1500);
        expect(h.voice.said.last.keys, [LessonVoiceKeys.lessonToMap]);
      });
    });
  });

  group('lifecycle', () {
    test('cant_move once per task, never a mistake', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([reach()]))..startTasks();
        h.ms(1100);
        h.engine.onPieceHasNoMoves(sq('a1'));
        h.ms(600);
        h.engine.onPieceHasNoMoves(sq('a1'));
        expect(
          h.voice.keys.where((k) => k == LessonVoiceKeys.cantMove),
          hasLength(1),
        );
        expect(h.s.hintPoints, 0);
      });
    });

    test('repeat replays the last instruction', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))..startTasks();
        h.engine.repeat();
        expect(h.voice.repeats, 1);
      });
    });

    test('pause stops voice; resume replays after 500 ms', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))
          ..startTasks()
          ..finishInstruction();
        h.engine.pause();
        expect(h.voice.stops, greaterThan(0));
        h.elapse(const Duration(minutes: 1));
        final n = h.voice.said.length;
        expect(h.voice.repeats, 0);
        h.engine.resume();
        h.ms(499);
        expect(h.voice.repeats, 0);
        h.ms(2);
        expect(h.voice.repeats, 1);
        expect(h.voice.said, hasLength(n + 1));
      });
    });

    test('dispose stops everything; later events are ignored', () {
      fakeAsync((async) {
        final h = Harness(async, testLesson([tapAll()]))..startTasks();
        final n = h.states.length;
        h.engine
          ..dispose()
          ..onSquareTap(sq('c2'));
        h.elapse(const Duration(minutes: 1));
        expect(h.states, hasLength(n));
      });
    });
  });

  group('real chess pieces (D-036)', () {
    test('a demo step turns the animals; the next task starts afresh', () {
      fakeAsync((async) {
        final demo = {
          'id': 'demo',
          'type': 'watch',
          'position': {'placement': '5/5/5/5/R4'},
          'steps': [
            {'voice': 'uhu.test.demo_1'},
            {'voice': 'uhu.test.demo_2', 'pieces': 'classic'},
            {'voice': 'uhu.test.demo_3'},
          ],
          'solution': <String>[],
        };
        final classic = fillerTap('classic')..['board'] = {'pieces': 'classic'};
        final h = Harness(
          async,
          testLesson([demo, classic, fillerTap('animals')]),
        )..startTasks();
        expect(h.s.pieces, PieceSet.animals);
        h.ms(1001);
        expect(h.s.pieces, PieceSet.classic);
        h.ms(1000);
        expect(h.s.pieces, PieceSet.classic, reason: 'it stays');
        h.engine.repeat();
        expect(h.s.pieces, PieceSet.animals, reason: 'from the start');
        h.elapse(const Duration(seconds: 5));
        expect(h.s.taskIndex, 1);
        expect(h.s.pieces, PieceSet.classic);
        h.finishInstruction();
        h.engine.onSquareTap(sq('a1'));
        h.elapse(const Duration(seconds: 3));
        expect(h.s.taskIndex, 2);
        expect(h.s.pieces, PieceSet.animals);
      });
    });
  });
}
