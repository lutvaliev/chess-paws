import 'dart:convert';
import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:fake_async/fake_async.dart';

import '../../helpers/fake_voice.dart';

Square sq(String name) => Square.parse(name);
Move mv(String uci) => Move.fromUci(uci);

/// A filler task so fixtures satisfy the 3–5 task rule.
Map<String, Object?> fillerTap(String id) => {
  'id': id,
  'type': 'tapSquares',
  'position': {'placement': '5/5/5/5/5'},
  'voice': {'instruction': 'uhu.test.$id'},
  'mode': 'any',
  'targets': ['a1'],
  'solution': ['a1'],
};

/// Builds a lesson from [tasks] (padded to 3 with fillers).
Lesson testLesson(
  List<Map<String, Object?>> tasks, {
  AgeMode mode = AgeMode.junior,
  int three = 0,
  int two = 3,
}) {
  final all = [
    ...tasks,
    for (var i = tasks.length; i < 3; i++) fillerTap('filler_$i'),
  ];
  return parseLesson(
    jsonEncode({
      'schemaVersion': 1,
      'id': 'test_lesson',
      'chapterId': 'test',
      'ageModes': [mode.name],
      'titleVoiceKey': 'uhu.test.title',
      'estimatedMinutes': 2,
      'intro': ['uhu.test.intro'],
      'tasks': all,
      'reward': {
        'stars': {'threeMaxHintPoints': three, 'twoMaxHintPoints': two},
      },
      'outro': 'uhu.test.outro',
    }),
    source: 'test_lesson.json',
  );
}

/// Engine + fakes inside a [FakeAsync] zone.
class Harness {
  Harness(
    this.async,
    this.lesson, {
    this.mode = AgeMode.junior,
    bool replay = false,
    bool nextAvailable = true,
    Duration lineDuration = const Duration(seconds: 1),
  }) : voice = FakeVoice(lineDuration: lineDuration) {
    engine = LessonEngine(
      lesson: lesson,
      ageMode: mode,
      voice: voice,
      onState: states.add,
      onCue: cues.add,
      isReplay: replay,
      nextLessonAvailable: () => nextAvailable,
      random: Random(7),
    );
  }

  final FakeAsync async;
  final Lesson lesson;
  final AgeMode mode;
  final FakeVoice voice;
  late final LessonEngine engine;
  final states = <LessonState>[];
  final cues = <LessonCue>[];

  LessonState get s => engine.state;

  void elapse(Duration d) => async.elapse(d);
  void ms(int n) => async.elapse(Duration(milliseconds: n));

  /// Intro, then Play, then wait until task 1's instruction ended.
  void startTasks() {
    engine.start();
    elapse(const Duration(seconds: 5));
    engine.play();
    async.flushMicrotasks();
  }

  /// Lets the instruction finish (board open, idle timers armed).
  void finishInstruction() => ms(1100);

  List<T> cuesOf<T extends LessonCue>() => cues.whereType<T>().toList();

  /// Plays a move the way the screen would (board filter, then onMove).
  bool move(String uci) {
    final m = mv(uci);
    final accept = s.acceptMove;
    if (!s.boardEnabled) return false;
    if (!(s.position?.isLegal(m) ?? false) || !(accept?.call(m) ?? true)) {
      engine.onIllegalAttempt(m.from, m.to);
      return false;
    }
    engine.onMove(m);
    async.flushMicrotasks();
    return true;
  }
}
