// Definition-of-Done content check (CLAUDE.md §5, LESSON_SCHEMA §11):
// every lesson file validates against schema v1 and is solvable under the
// engine's own accept rules. Port of tools/content/verify_content_reference.dart.
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/data/play/forest_opponent.dart';
import 'package:chess_paws/features/lessons/engine/task_runtime.dart';
import 'package:chess_paws/features/lessons/engine/task_solver.dart';
import 'package:flutter_test/flutter_test.dart';

const _contentDir = 'assets/content';

void main() {
  final chapters = parseChapters(
    File('$_contentDir/chapters.json').readAsStringSync(),
  );
  final voice = VoiceLines.parse(
    File('$_contentDir/voice_lines.json').readAsStringSync(),
  );
  final lessonFiles =
      Directory('$_contentDir/lessons')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  // Parse every file up front; parse errors become test failures below.
  final lessons = <String, Lesson>{};
  final parseErrors = <String, String>{};
  for (final f in lessonFiles) {
    final name = f.uri.pathSegments.last;
    try {
      lessons[name.replaceAll('.json', '')] = parseLesson(
        f.readAsStringSync(),
        source: name,
      );
    } on ContentException catch (e) {
      parseErrors[name] = e.toString();
    }
  }

  test('content exists', () {
    expect(chapters.chapters, isNotEmpty);
    expect(lessonFiles, hasLength(greaterThanOrEqualTo(17)));
  });

  test('every lesson file parses against schema v1', () {
    expect(parseErrors, isEmpty);
  });

  test('only the chapter of real chess shows real pieces (D-036)', () {
    final shown = <String>{};
    for (final l in lessons.values) {
      final classic =
          l.game?.pieces == PieceSet.classic ||
          l.tasks.any(
            (t) =>
                t.board.pieces == PieceSet.classic ||
                t is WatchTask &&
                    t.steps.any((s) => s.pieces == PieceSet.classic),
          );
      if (classic) shown.add(l.id);
      if (l.chapterId != 'classic') continue;
      expect(classic, isTrue, reason: l.id);
      for (final t in l.tasks) {
        t is WatchTask
            ? expect(t.steps.first.pieces, isNull, reason: 'animals first')
            : expect(t.board.pieces, PieceSet.classic, reason: t.id);
      }
    }
    expect(shown, {for (var i = 1; i <= 4; i++) 'classic_j$i'});
  });

  group('chapters.json', () {
    test('every listed lesson file exists', () {
      for (final c in chapters.chapters) {
        for (final mode in c.ageModes) {
          for (final id in c.lessonsFor(mode)) {
            expect(
              File('$_contentDir/lessons/$id.json').existsSync(),
              isTrue,
              reason: 'chapter ${c.id} lists missing lesson $id',
            );
          }
        }
      }
    });

    test('every lesson is referenced by exactly one chapter per mode', () {
      for (final MapEntry(key: id, value: lesson) in lessons.entries) {
        for (final mode in lesson.ageModes) {
          final refs = [
            for (final c in chapters.chapters)
              if (c.lessonsFor(mode).contains(id)) c.id,
          ];
          expect(refs, [lesson.chapterId], reason: '$id (${mode.name})');
        }
        for (final mode in AgeMode.values) {
          if (lesson.ageModes.contains(mode)) continue;
          final wrong = chapters.chapters.where(
            (c) => c.lessonsFor(mode).contains(id),
          );
          expect(wrong, isEmpty, reason: '$id listed for ${mode.name}');
        }
      }
    });

    test('chapter title keys exist', () {
      for (final c in chapters.chapters) {
        expect(voice.text(c.titleVoiceKey, 'en'), isNotNull, reason: c.id);
      }
    });
  });

  group('voice keys', () {
    final used = <String>{
      for (final c in chapters.chapters) c.titleVoiceKey,
      for (final l in lessons.values) ...l.voiceKeys,
    };

    test('every key used by a lesson exists with English text', () {
      for (final l in lessons.values) {
        for (final k in l.voiceKeys) {
          expect(voice.text(k, 'en'), isNotNull, reason: '${l.id}: $k');
        }
      }
    });

    test('lesson keys stay inside their chapter', () {
      for (final l in lessons.values) {
        for (final k in l.voiceKeys.where((k) => k.startsWith('uhu.lesson.'))) {
          expect(k, startsWith('uhu.lesson.${l.chapterId}.'), reason: l.id);
        }
      }
    });

    test('every uhu.lesson.* key is used', () {
      final unused = voice.keys.where(
        (k) => k.startsWith('uhu.lesson.') && !used.contains(k),
      );
      expect(unused, isEmpty);
    });

    test('toddler lines are at most 10 words', () {
      for (final l in lessons.values.where((l) => l.isToddler)) {
        for (final k in l.voiceKeys) {
          final words = (voice.text(k, 'en') ?? '').trim().split(
            RegExp(r'\s+'),
          );
          expect(words.length, lessThanOrEqualTo(10), reason: '${l.id}: $k');
        }
      }
    });
  });

  for (final MapEntry(key: id, value: lesson) in lessons.entries) {
    group('lesson $id', () {
      test('file name, chapter and mode', () {
        expect(lesson.id, id);
        expect(chapters.chapter(lesson.chapterId), isNotNull);
        expect(lesson.ageModes, hasLength(1));
        if (lesson.game case final game?) {
          expect(lesson.tasks, isEmpty);
          expect(lesson.isToddler, isFalse);
          expect(ForestOpponent.byId(game.opponent), isNotNull);
          // The game lesson is free whenever its chapter is: the opponent
          // must not ask for more than the chapter does.
          final chapter = chapters.chapter(lesson.chapterId)!;
          if (chapter.tier == ContentTier.free) {
            expect(ForestOpponent.byId(game.opponent)!.tier, ContentTier.free);
          }
        } else {
          expect(lesson.tasks.length, inInclusiveRange(3, 5));
        }
      });

      for (final task in lesson.tasks) {
        test('${task.id} (${task.type.name}) is valid and solvable', () {
          _checkTask(task, toddler: lesson.isToddler);
        });
      }
    });
  }
}

void _checkTask(LessonTask task, {required bool toddler}) {
  final pos = task.position;
  final size = pos.size;
  if (toddler) {
    expect(size.files <= 5 && size.ranks <= 5, isTrue, reason: 'toddler 5×5');
    expect(pos.pieces.length, lessThanOrEqualTo(3), reason: 'toddler pieces');
  } else {
    expect(size.files >= 5 && size.ranks >= 5, isTrue, reason: 'junior 5×5');
  }
  switch (task) {
    case WatchTask(:final steps, :final solution):
      var p = pos;
      final played = <String>[];
      for (final s in steps) {
        final m = s.move;
        if (m == null) continue;
        expect(p.isLegal(m), isTrue, reason: 'illegal demo move ${m.uci}');
        p = p.playKeepingTurn(m);
        played.add(m.uci);
      }
      expect(played, solution, reason: 'solution = demo moves in order');
    case TapSquaresTask(:final targets, :final mode, :final solution):
      final sol = solution.map(Square.parse).toList();
      if (mode == TargetMode.all) {
        expect(sol.toSet(), targets.toSet());
        expect(sol, hasLength(sol.toSet().length));
      } else {
        expect(sol, hasLength(1));
        expect(targets, contains(sol.single));
      }
    case WhereCanGoTask(:final piece, :final solution):
      final reach = pos.reachableSquares(piece);
      expect(reach, isNotEmpty);
      expect(solution.map(Square.parse).toSet(), reach);
      expect(solution, hasLength(reach.length));
      final runtime = TapTaskRuntime.whereCanGo(task);
      for (final (i, s) in solution.indexed) {
        expect(
          runtime.tap(Square.parse(s)),
          i == solution.length - 1 ? TapOutcome.solved : TapOutcome.found,
        );
      }
    case MoveTask():
      _checkMoveTask(task, toddler: toddler);
  }
}

void _checkMoveTask(MoveTask task, {required bool toddler}) {
  final solver = TaskSolver(task);
  // Toddler boards always promote to a Fox; junior boards let the child pick
  // unless the task fixes the animal.
  final fixedPromotion =
      task.board.promotion.pieceType ?? (toddler ? PieceType.queen : null);
  bool boardCanPlay(Move m) =>
      m.promotion == null ||
      fixedPromotion == null ||
      m.promotion == fixedPromotion;
  final length = task.solutionMoves.length;
  for (final line in task.allLines) {
    expect(line, hasLength(length), reason: 'alternative of other length');
    final runtime = MoveTaskRuntime(task, solver: solver);
    for (final (i, m) in line.indexed) {
      expect(runtime.isSolved, isFalse, reason: 'moves after success');
      expect(runtime.position.isLegal(m), isTrue, reason: 'illegal ${m.uci}');
      expect(boardCanPlay(m), isTrue, reason: 'board promotes otherwise');
      expect(runtime.accepts(m), isTrue, reason: '${m.uci} rejected');
      final step = runtime.play(m);
      expect(step.solved, i == line.length - 1, reason: 'solved on last');
    }
  }
  final par = switch (task) {
    ReachSquareTask(:final par) || CollectCarrotsTask(:final par) => par,
    CaptureTask() => length,
  };
  expect(par, length, reason: 'par = solution length');
  final start = GoalState.start(task);
  expect(solver.distance(start), length, reason: 'par = shortest');
  final policy = switch (task) {
    ReachSquareTask(:final acceptPolicy) => acceptPolicy,
    CollectCarrotsTask(:final acceptPolicy) => acceptPolicy,
    CaptureTask() => null,
  };
  if (policy == AcceptPolicy.solution) {
    final listed = task.allLines.map((l) => l.map((m) => m.uci).join(' '));
    for (final line in solver.winningLines(start, length)) {
      if (!line.every(boardCanPlay)) continue;
      expect(
        listed,
        contains(line.map((m) => m.uci).join(' ')),
        reason: 'unlisted shortest winning line',
      );
    }
  }
}
