import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/features/map/map_guide.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';

/// The real chapters and lessons, read from disk.
ContentCatalog _realCatalog() {
  final chapters = parseChapters(
    File('assets/content/chapters.json').readAsStringSync(),
  );
  final lessons = <String, Lesson>{};
  for (final f in Directory('assets/content/lessons').listSync()) {
    if (f is! File || !f.path.endsWith('.json')) continue;
    final l = parseLesson(f.readAsStringSync(), source: f.path);
    lessons[l.id] = l;
  }
  return ContentCatalog(chapters: chapters, lessons: lessons);
}

LessonProgress _done(String id, int stars) => LessonProgress(
  lessonId: id,
  bestStars: stars,
  completedAt: DateTime(2026),
  attempts: 1,
);

void main() {
  group('MapGuide idle help (map.md §6)', () {
    late FakeVoice voice;
    late MapGuide guide;
    late int prompts;
    late List<bool> dozingLog;

    void setUpGuide(FakeAsync async) {
      voice = FakeVoice();
      final start = DateTime(2026);
      prompts = 0;
      dozingLog = [];
      guide = MapGuide(
        voice: voice,
        onIdlePrompt: () => prompts++,
        onDozingChanged: ({required dozing}) => dozingLog.add(dozing),
        now: () => start.add(async.elapsed),
      );
    }

    int idles() => voice.keys.where((k) => k == MapVoiceKeys.idle).length;

    test('15 s → idle line; +30 s → once more, then Uhu dozes; silence', () {
      fakeAsync((async) {
        setUpGuide(async);
        guide.guide(const [MapVoiceKeys.greetingFirst]);
        // The greeting lasts 1 s, then 15 s of idle.
        async.elapse(const Duration(seconds: 15, milliseconds: 900));
        expect(idles(), 0);
        async.elapse(const Duration(milliseconds: 200));
        expect(idles(), 1);
        expect(prompts, 1);
        expect(voice.said.last.remember, isFalse);
        async.elapse(const Duration(seconds: 1 + 30));
        expect(idles(), 2);
        async.elapse(const Duration(seconds: 2));
        expect(dozingLog, [true]);
        async.elapse(const Duration(minutes: 5));
        expect(idles(), 2, reason: 'then silence');
        guide.touch();
        expect(dozingLog, [true, false], reason: 'a touch wakes Uhu');
        guide.dispose();
      });
    });

    test('pause stops the voice and the timers; resume starts over', () {
      fakeAsync((async) {
        setUpGuide(async);
        guide.guide(const [MapVoiceKeys.next]);
        async.elapse(const Duration(seconds: 1));
        guide.pause();
        expect(voice.stops, 1);
        expect(guide.active, isFalse);
        async.elapse(const Duration(minutes: 2));
        expect(idles(), 0, reason: 'no idle prompts while covered');
        guide.resume();
        async.elapse(const Duration(seconds: 15, milliseconds: 100));
        expect(idles(), 1);
        guide.dispose();
      });
    });

    test('Repeat says the guidance; locked feedback once per 10 s', () {
      fakeAsync((async) {
        setUpGuide(async);
        guide.repeat();
        expect(voice.keys.last, MapVoiceKeys.idle, reason: 'no guidance yet');
        guide.guide(const [MapVoiceKeys.next]);
        async.elapse(const Duration(seconds: 2));
        guide.repeat();
        expect(voice.keys.last, MapVoiceKeys.next);
        async.elapse(const Duration(seconds: 2));
        guide
          ..sleepingTapped()
          ..sleepingTapped();
        expect(
          voice.keys.where((k) => k == MapVoiceKeys.locked),
          hasLength(1),
        );
        async.elapse(const Duration(seconds: 11));
        guide.sleepingTapped();
        expect(
          voice.keys.where((k) => k == MapVoiceKeys.locked),
          hasLength(2),
        );
        guide.dispose();
      });
    });
  });

  group('MapArrival.between (map.md §5–6)', () {
    final catalog = _realCatalog();
    LessonMap mapWith(Map<String, LessonProgress> progress, [AgeMode? mode]) =>
        buildLessonMap(
          catalog: catalog,
          mode: mode ?? AgeMode.toddler,
          progress: progress,
        );

    final fresh = mapWith(const {});
    final ids = [for (final l in fresh.lessons) l.lessonId];

    test('cold start: greeting (first / back)', () {
      final a = MapArrival.between(null, fresh);
      expect(a.kind, MapArrivalKind.coldStart);
      expect(a.lines(greeted: false, map: fresh), [
        MapVoiceKeys.greetingFirst,
      ]);
      expect(a.lines(greeted: true, map: fresh), [MapVoiceKeys.greetingBack]);
    });

    test('back with no new result', () {
      final a = MapArrival.between(MapSnapshot.of(fresh), fresh);
      expect(a.kind, MapArrivalKind.back);
      expect(a.lines(greeted: true, map: fresh), [MapVoiceKeys.greetingBack]);
    });

    test('a completed lesson: stars pop, Uhu hops, "next"', () {
      final after = mapWith({ids[0]: _done(ids[0], 3)});
      final a = MapArrival.between(MapSnapshot.of(fresh), after);
      expect(a.kind, MapArrivalKind.progressed);
      expect(a.playedLessonId, ids[0]);
      expect(a.hopFrom, ids[0]);
      expect(a.wokeChapters, isEmpty);
      expect(a.lines(greeted: true, map: after), [MapVoiceKeys.next]);
    });

    test('finishing a chapter wakes the next glade', () {
      final chapter1 = fresh.chapters.first.lessons.map((l) => l.lessonId);
      final allButLast = {
        for (final id in chapter1.take(chapter1.length - 1)) id: _done(id, 2),
      };
      final before = mapWith(allButLast);
      final last = chapter1.last;
      final after = mapWith({...allButLast, last: _done(last, 1)});
      final a = MapArrival.between(MapSnapshot.of(before), after);
      expect(a.playedLessonId, last);
      expect(a.wokeChapters, {fresh.chapters[1].chapter.id});
      expect(a.lines(greeted: true, map: after), [
        MapVoiceKeys.chapterOpen,
        MapVoiceKeys.next,
      ]);
    });

    test('a better replay is progress without a hop', () {
      final before = mapWith({ids[0]: _done(ids[0], 1)});
      final after = mapWith({ids[0]: _done(ids[0], 3)});
      final a = MapArrival.between(MapSnapshot.of(before), after);
      expect(a.kind, MapArrivalKind.progressed);
      expect(a.playedLessonId, ids[0]);
      expect(a.hopFrom, isNull);
    });

    test('age mode switched: silent jump', () {
      final junior = mapWith(const {}, AgeMode.junior);
      final a = MapArrival.between(MapSnapshot.of(fresh), junior);
      expect(a.kind, MapArrivalKind.modeChanged);
    });

    test('everything done: "all done"', () {
      final all = mapWith({for (final id in ids) id: _done(id, 3)});
      final a = MapArrival.between(MapSnapshot.of(fresh), all);
      expect(a.newlyAllDone, isTrue);
      expect(a.lines(greeted: true, map: all), [MapVoiceKeys.allDone]);
    });
  });
}
