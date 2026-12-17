// Unlock rules over the real chapters.json (both age modes) plus a few
// synthetic edge cases: walking the whole map one lesson at a time,
// reward "Next" vs chapter end, replays, foreign / unknown progress.
import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw StateError('missing $key');
    return ByteData.sublistView(utf8.encode(s));
  }
}

Map<String, String> _realFiles() => {
  ContentRepository.chaptersKey: File(
    'assets/content/chapters.json',
  ).readAsStringSync(),
  for (final f in Directory(
    'assets/content/lessons',
  ).listSync().whereType<File>())
    'assets/content/lessons/${f.uri.pathSegments.last}': f.readAsStringSync(),
};

LessonProgress _done(String id, [int stars = 3]) => LessonProgress(
  lessonId: id,
  bestStars: stars,
  completedAt: DateTime.utc(2026),
  attempts: 1,
);

void main() {
  late ContentCatalog catalog;
  setUpAll(() async {
    catalog = await ContentRepository(_Bundle(_realFiles())).load();
    expect(catalog.problems, isEmpty);
  });

  for (final mode in AgeMode.values) {
    group('real content, ${mode.name}', () {
      test('walking the map: exactly one current stone, in chapter order; '
          '"Next" only inside a chapter', () {
        final chapters = catalog.chapters.chaptersFor(mode).toList();
        final order = [for (final c in chapters) ...c.lessonsFor(mode)];
        expect(order, isNotEmpty);
        final progress = <String, LessonProgress>{};
        for (final (i, id) in order.indexed) {
          final map = buildLessonMap(
            catalog: catalog,
            mode: mode,
            progress: progress,
          );
          expect(map.currentLessonId, id, reason: 'step $i');
          expect(
            map.lessons.where((l) => l.status == LessonStatus.current),
            hasLength(1),
          );
          // Everything after the current stone sleeps (previousLesson).
          for (final later in order.skip(i + 1)) {
            expect(
              map.node(later)!.status,
              LessonStatus.sleeping,
              reason: '$later while $id is current',
            );
            expect(map.node(later)!.status.isPlayable, isFalse);
          }
          // Reward buttons for finishing [id].
          final chapter = chapters.firstWhere(
            (c) => c.lessonsFor(mode).contains(id),
          );
          final inChapter = chapter.lessonsFor(mode);
          final last = inChapter.last == id;
          final after = afterCompletion(
            catalog: catalog,
            mode: mode,
            progress: progress,
            lessonId: id,
          );
          expect(after.completesChapter, last, reason: id);
          expect(
            after.nextLessonId,
            last ? null : inChapter[inChapter.indexOf(id) + 1],
            reason: id,
          );
          expect(progress.containsKey(id), isFalse, reason: 'pure');
          progress[id] = _done(id, 1 + i % 3);
        }
        final end = buildLessonMap(
          catalog: catalog,
          mode: mode,
          progress: progress,
        );
        expect(end.allCompleted, isTrue);
        expect(end.currentLessonId, isNull);
        expect(
          end.chapters.map((c) => c.status),
          everyElement(ChapterStatus.completed),
        );
      });

      test('the next glade sleeps until the last stone before it is done', () {
        final chapters = catalog.chapters.chaptersFor(mode).toList();
        expect(chapters.length, greaterThan(1));
        final first = chapters.first.lessonsFor(mode);
        final allButLast = {
          for (final id in first.take(first.length - 1)) id: _done(id),
        };
        var map = buildLessonMap(
          catalog: catalog,
          mode: mode,
          progress: allButLast,
        );
        expect(map.chapters[1].status, ChapterStatus.sleeping);
        map = buildLessonMap(
          catalog: catalog,
          mode: mode,
          progress: {...allButLast, first.last: _done(first.last)},
        );
        expect(map.chapters.first.status, ChapterStatus.completed);
        expect(map.chapters[1].status, ChapterStatus.open);
        expect(
          map.currentLessonId,
          chapters[1].lessonsFor(mode).first,
        );
      });

      test('replaying a lesson whose next is done still offers "Next"', () {
        final first = catalog.chapters.chaptersFor(mode).first.lessonsFor(mode);
        final progress = {for (final id in first) id: _done(id)};
        final after = afterCompletion(
          catalog: catalog,
          mode: mode,
          progress: progress,
          lessonId: first.first,
        );
        expect(after.nextLessonId, first[1]);
        expect(
          after.completesChapter,
          isTrue,
          reason: 'the chapter is already complete',
        );
      });
    });
  }

  test('progress of the other age mode never unlocks this one', () {
    final toddlerIds = catalog.chapters.lessonSequence(AgeMode.toddler);
    final map = buildLessonMap(
      catalog: catalog,
      mode: AgeMode.junior,
      progress: {for (final id in toddlerIds) id: _done(id)},
    );
    expect(
      map.lessons.where((l) => l.status == LessonStatus.completed),
      isEmpty,
    );
    expect(
      map.currentLessonId,
      catalog.chapters.lessonSequence(AgeMode.junior).first,
    );
  });

  test('unknown lesson ids in the progress table are ignored', () {
    final map = buildLessonMap(
      catalog: catalog,
      mode: AgeMode.toddler,
      progress: {'deleted_lesson': _done('deleted_lesson')},
    );
    expect(
      map.currentLessonId,
      catalog.chapters.lessonSequence(AgeMode.toddler).first,
    );
  });

  test('a gap (later lesson done, earlier not, e.g. debug): one current, '
      'the done lesson stays completed', () {
    final ids = catalog.chapters.lessonSequence(AgeMode.junior);
    final map = buildLessonMap(
      catalog: catalog,
      mode: AgeMode.junior,
      progress: {ids[1]: _done(ids[1], 2)},
    );
    expect(map.node(ids[0])!.status, LessonStatus.current);
    expect(map.node(ids[1])!.status, LessonStatus.completed);
    expect(map.node(ids[1])!.stars, 2);
    expect(
      map.lessons.where((l) => l.status == LessonStatus.current),
      hasLength(1),
    );
  });

  test('a broken FIRST lesson does not block the mode', () async {
    final files = _realFiles();
    final firstId = catalog.chapters.lessonSequence(AgeMode.toddler).first;
    files[ContentRepository.lessonKey(firstId)] = '{"broken": true}';
    final c = await ContentRepository(_Bundle(files), warn: (_) {}).load();
    final map = buildLessonMap(
      catalog: c,
      mode: AgeMode.toddler,
      progress: const {},
    );
    expect(map.node(firstId)!.status, LessonStatus.unavailable);
    expect(
      map.currentLessonId,
      catalog.chapters.lessonSequence(AgeMode.toddler)[1],
    );
  });

  test('a chapter whose every lesson is broken never counts as asleep '
      'forever: the path continues past it', () async {
    final files = _realFiles();
    final chapters = catalog.chapters.chaptersFor(AgeMode.toddler).toList();
    for (final id in chapters[1].lessonsFor(AgeMode.toddler)) {
      files[ContentRepository.lessonKey(id)] = '{}';
    }
    final c = await ContentRepository(_Bundle(files), warn: (_) {}).load();
    final map = buildLessonMap(
      catalog: c,
      mode: AgeMode.toddler,
      progress: {
        for (final id in chapters[0].lessonsFor(AgeMode.toddler)) id: _done(id),
      },
    );
    expect(
      map.currentLessonId,
      chapters[2].lessonsFor(AgeMode.toddler).first,
      reason: 'chapter 3 is reachable',
    );
    expect(map.allCompleted, isFalse);
  });
}
