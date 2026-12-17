// LessonController: what gets saved and when, replay, reward idle and
// background, double taps on Play / Replay.
//
// Test steps read top to bottom; cascades would hide the timeline.
// ignore_for_file: cascade_invocations

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/lesson_controller.dart';
import 'package:chess_paws/features/lessons/lesson_launch.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import 'engine_test_utils.dart';

typedef _Saved = ({String profileId, String lessonId, int stars});

/// Records completions instead of writing to Drift (Drift's stream
/// timers do not mix with fakeAsync); [fail] makes every save throw.
class _FakeProgress implements ProgressRepository {
  final saved = <_Saved>[];
  bool fail = false;

  @override
  Future<void> recordCompletion({
    required String profileId,
    required String lessonId,
    required int stars,
  }) {
    saved.add((profileId: profileId, lessonId: lessonId, stars: stars));
    if (fail) return Future.error(StateError('disk full'));
    return Future.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rig {
  _Rig(
    this.async, {
    this.mode = AgeMode.junior,
    bool isReplay = false,
    String? next = 'next_lesson',
  }) : voice = FakeVoice() {
    final lesson = testLesson(const [], mode: mode, two: 1);
    c = LessonController(
      launch: LaunchReady(
        lesson: lesson,
        mode: mode,
        isReplay: isReplay,
        after: AfterCompletion(nextLessonId: next),
        subtitles: true,
      ),
      voice: voice,
      sfx: sfx,
      haptics: haptics,
      progress: progress,
    );
  }

  final FakeAsync async;
  final AgeMode mode;
  final FakeVoice voice;
  final sfx = FakeSfx();
  final haptics = FakeHaptics();
  final progress = _FakeProgress();
  late final LessonController c;

  void ms(int n) => async.elapse(Duration(milliseconds: n));

  /// Intro → Play → three filler tasks with [misses] misses each.
  void playThrough({List<int> misses = const [0, 0, 0]}) {
    c.start();
    ms(5000);
    c.play();
    for (final n in misses) {
      ms(5000);
      for (var i = 0; i < n; i++) {
        c.onSquareTap(sq('e5'));
      }
      c.onSquareTap(sq('a1'));
      ms(1200);
    }
    async.flushMicrotasks();
  }
}

void main() {
  test('a clean run saves once, on the reward, for the default profile', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      expect(r.c.state.phase, LessonPhase.reward);
      expect(r.progress.saved, [
        (profileId: kDefaultProfileId, lessonId: 'test_lesson', stars: 3),
      ]);
      expect(r.c.saved?.stars, 3);
      r.ms(60000);
      expect(r.progress.saved, hasLength(1));
      r.c.dispose();
    });
  });

  test('leaving mid-lesson (dispose in any phase) saves nothing', () {
    for (final stopAfter in [0, 1, 2]) {
      fakeAsync((async) {
        final r = _Rig(async);
        r.c.start();
        r.ms(5000);
        r.c.play();
        for (var i = 0; i < stopAfter; i++) {
          r.ms(5000);
          r.c.onSquareTap(sq('a1'));
          r.ms(1200);
        }
        r.ms(5000);
        r.c.dispose();
        r.ms(60000);
        expect(r.progress.saved, isEmpty, reason: 'after $stopAfter tasks');
      });
    }
  });

  test('a failing save never crashes the reward', () {
    fakeAsync((async) {
      final r = _Rig(async)..progress.fail = true;
      r.playThrough();
      r.ms(5000);
      expect(r.c.state.phase, LessonPhase.reward);
      expect(r.progress.saved, hasLength(1));
      r.c.dispose();
    });
  });

  test('replay: a fresh run from the intro; a worse result is saved as such '
      '(the repository keeps the best)', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      final run = r.c.run;
      r.c.replay();
      expect(r.c.run, run + 1);
      expect(r.c.state.phase, LessonPhase.intro);
      expect(r.c.saved, isNull);
      expect(r.c.state.playVisible, isTrue);
      // Second run: 2 misses in task 1 → 2 points → 1 star (two: 1).
      r.ms(5000);
      r.c.play();
      for (final n in [2, 0, 0]) {
        r.ms(5000);
        for (var i = 0; i < n; i++) {
          r.c.onSquareTap(sq('e5'));
        }
        r.c.onSquareTap(sq('a1'));
        r.ms(1200);
      }
      expect(r.progress.saved.map((s) => s.stars), [3, 1]);
      r.c.dispose();
    });
  });

  test('replay double tap: one live run, one save per completion', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      r.c.replay();
      r.c.replay();
      r.c.replay();
      r.ms(5000);
      r.c.play();
      r.c.play();
      for (var t = 0; t < 3; t++) {
        r.ms(5000);
        r.c.onSquareTap(sq('a1'));
        r.ms(1200);
      }
      expect(r.c.state.phase, LessonPhase.reward);
      expect(r.progress.saved, hasLength(2));
      r.c.dispose();
    });
  });

  test('replay after dispose is ignored', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      r.c.dispose();
      r.c.replay();
      r.ms(60000);
      expect(r.progress.saved, hasLength(1));
    });
  });

  test('reward idle: one "play again?" after 10 s of quiet', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      r.ms(1500 + 3000); // stars line + choice line
      final kick = r.c.replayKick;
      r.ms(10001);
      expect(r.c.replayKick, kick + 1);
      expect(
        r.voice.keys.where((k) => k == lessonAgainKey),
        hasLength(1),
      );
      r.ms(120000);
      expect(
        r.voice.keys.where((k) => k == lessonAgainKey),
        hasLength(1),
        reason: 'once only',
      );
      r.c.dispose();
    });
  });

  test('reward idle never fires in background; resume replays the choice',
      () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      r.ms(1500 + 3000);
      r.c.pause();
      r.ms(120000);
      expect(r.voice.keys, isNot(contains(lessonAgainKey)));
      r.c.resume();
      r.ms(600);
      expect(r.voice.repeats, 1);
      r.c.dispose();
    });
  });

  test('Play double tap: task 1 starts once (sound per press is ok)', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.c.start();
      r.c.play();
      r.c.play();
      final instr = r.voice.keys.where((k) => k == 'uhu.test.filler_0');
      expect(instr, hasLength(1));
      expect(r.c.state.taskIndex, 0);
      expect(r.sfx.played.where((s) => s == Sfx.lessonPlay), isNotEmpty);
      r.c.dispose();
    });
  });

  test('silent line: bubble lingers, then fades; Repeat shows it again', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.voice.audible = false;
      r.c.start();
      r.ms(10);
      expect(r.c.bubble?.silent, isTrue);
      expect(r.c.bubble?.visible, isTrue);
      r.ms(1000 + 4000 + 10);
      expect(r.c.bubble?.visible, isFalse);
      r.c.repeat();
      expect(r.c.bubble?.visible, isTrue, reason: 'Repeat re-shows it');
      expect(r.c.bubble?.silent, isTrue);
      expect(r.voice.repeats, 1);
      r.c.dispose();
    });
  });

  test('star sounds clamp their index (never a range error)', () {
    fakeAsync((async) {
      final r = _Rig(async);
      r.c.onStarShown(-1);
      r.c.onStarShown(7);
      r.c.onStarsDone();
      expect(r.sfx.played, [
        Sfx.lessonStar1,
        Sfx.lessonStar3,
        Sfx.lessonComplete,
      ]);
      r.c.dispose();
    });
  });

  test('replaying a completed lesson never lowers its saved stars '
      '(controller → Drift)', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = ProgressRepository(db);
    // Collect what two runs (3 stars, then 1 star) save...
    final runs = <_Saved>[];
    fakeAsync((async) {
      final r = _Rig(async);
      r.playThrough();
      r.c.replay();
      r.ms(5000);
      r.c.play();
      for (final n in [2, 0, 0]) {
        r.ms(5000);
        for (var i = 0; i < n; i++) {
          r.c.onSquareTap(sq('e5'));
        }
        r.c.onSquareTap(sq('a1'));
        r.ms(1200);
      }
      runs.addAll(r.progress.saved);
      r.c.dispose();
    });
    expect(runs.map((s) => s.stars), [3, 1]);
    // ...and write them to the real store in the same order.
    for (final s in runs) {
      await repo.recordCompletion(
        profileId: s.profileId,
        lessonId: s.lessonId,
        stars: s.stars,
      );
    }
    final p = (await repo.load(kDefaultProfileId))['test_lesson']!;
    expect(p.bestStars, 3);
    expect(p.attempts, 2);
  });

  test('concurrent saves of the same lesson keep the best stars', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = ProgressRepository(db);
    await Future.wait([
      for (final s in [3, 1, 2, 1])
        repo.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: 'x',
          stars: s,
        ),
    ]);
    final p = (await repo.load(kDefaultProfileId))['x']!;
    expect(p.bestStars, 3);
    expect(p.attempts, 4);
  });

  test('toddler lesson: toddler mode always saves 3 stars', () {
    fakeAsync((async) {
      final r = _Rig(async, mode: AgeMode.toddler);
      r.playThrough(misses: [5, 5, 5]);
      expect(r.progress.saved.single.stars, 3);
      r.c.dispose();
    });
  });
}
