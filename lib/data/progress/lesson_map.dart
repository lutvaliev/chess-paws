import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;

/// State of one lesson stone on the map (docs/ux/map.md §2.1).
enum LessonStatus {
  /// First available, not completed lesson in map order (Uhu sits here).
  current,

  /// Unlocked, not completed.
  available,

  /// Completed at least once (1–3 stars).
  completed,

  /// Locked by progress (previous lesson not completed yet).
  sleeping,

  /// `EntitlementService` denies access (never while `kUnlockAll`).
  premium,

  /// The lesson file is missing or invalid: shown, never playable.
  unavailable
  ;

  /// Whether tapping the stone opens the lesson.
  bool get isPlayable =>
      this == current || this == available || this == completed;
}

/// State of one chapter glade (map.md §2.2).
enum ChapterStatus { open, sleeping, premium, completed }

/// One stone.
final class LessonNode {
  const LessonNode({
    required this.lessonId,
    required this.chapterId,
    required this.number,
    required this.status,
    this.stars,
  });

  final String lessonId;
  final String chapterId;

  /// 1-based number within the chapter (semantics "Lesson 3").
  final int number;
  final LessonStatus status;

  /// Best stars (1–3) if completed.
  final int? stars;
}

/// One glade with its stones.
final class ChapterNode {
  const ChapterNode({
    required this.chapter,
    required this.number,
    required this.status,
    required this.lessons,
  });

  final Chapter chapter;

  /// 1-based number in this age mode's map.
  final int number;
  final ChapterStatus status;
  final List<LessonNode> lessons;
}

/// The map for one age mode: chapters, stone states and unlock rules
/// (LESSON_SCHEMA §3). Pure; built by [buildLessonMap].
final class LessonMap {
  const LessonMap({required this.mode, required this.chapters});

  final AgeMode mode;
  final List<ChapterNode> chapters;

  /// All stones in map order.
  Iterable<LessonNode> get lessons => chapters.expand((c) => c.lessons);

  /// Id of the current stone, or `null` when everything is completed.
  String? get currentLessonId {
    for (final l in lessons) {
      if (l.status == LessonStatus.current) return l.lessonId;
    }
    return null;
  }

  /// Whether every playable lesson is completed.
  bool get allCompleted => lessons.every(
    (l) =>
        l.status == LessonStatus.completed ||
        l.status == LessonStatus.unavailable,
  );

  LessonNode? node(String lessonId) {
    for (final l in lessons) {
      if (l.lessonId == lessonId) return l;
    }
    return null;
  }

  /// The reward's "Next lesson" target: the next lesson in map order if it
  /// is in the **same chapter** and playable (lesson.md §9), else `null`.
  String? nextLessonInChapter(String lessonId) {
    for (final c in chapters) {
      for (var i = 0; i < c.lessons.length; i++) {
        if (c.lessons[i].lessonId != lessonId) continue;
        if (i + 1 >= c.lessons.length) return null;
        final next = c.lessons[i + 1];
        return next.status.isPlayable ? next.lessonId : null;
      }
    }
    return null;
  }

  /// Whether completing [lessonId] finished its chapter.
  bool completesChapter(String lessonId) {
    for (final c in chapters) {
      if (c.lessons.any((l) => l.lessonId == lessonId)) {
        return c.lessons.every(
          (l) =>
              l.status == LessonStatus.completed ||
              l.status == LessonStatus.unavailable,
        );
      }
    }
    return false;
  }
}

/// Applies the unlock rules (LESSON_SCHEMA §3) to [progress].
///
/// `previousLesson`: a lesson is unlocked when the lesson before it in the
/// mode's flattened sequence is completed; the first lesson of a mode is
/// always unlocked. Broken lessons are skipped by the chain (they can
/// never be completed, so they must not block the path). `always`: every
/// lesson of the chapter is unlocked. Premium (no entitlement) overrides
/// both.
LessonMap buildLessonMap({
  required ContentCatalog catalog,
  required AgeMode mode,
  required Map<String, LessonProgress> progress,
  EntitlementService entitlements = const EntitlementService(),
}) {
  final chapters = <ChapterNode>[];
  var previousCompleted = true; // The first lesson is always unlocked.
  var currentAssigned = false;
  for (final (ci, chapter) in catalog.chapters.chaptersFor(mode).indexed) {
    final access = entitlements.canAccess(chapter.tier);
    final nodes = <LessonNode>[];
    for (final (li, id) in chapter.lessonsFor(mode).indexed) {
      final done = progress[id];
      final LessonStatus status;
      if (!catalog.isAvailable(id)) {
        status = LessonStatus.unavailable;
      } else if (!access) {
        status = LessonStatus.premium;
        previousCompleted = done != null;
      } else {
        final unlocked =
            chapter.unlock == UnlockRule.always || previousCompleted;
        if (done != null) {
          status = LessonStatus.completed;
        } else if (!unlocked) {
          status = LessonStatus.sleeping;
        } else if (!currentAssigned) {
          status = LessonStatus.current;
          currentAssigned = true;
        } else {
          status = LessonStatus.available;
        }
        previousCompleted = done != null;
      }
      nodes.add(
        LessonNode(
          lessonId: id,
          chapterId: chapter.id,
          number: li + 1,
          status: status,
          stars: done?.bestStars,
        ),
      );
    }
    final playable = nodes.where((n) => n.status != LessonStatus.unavailable);
    final ChapterStatus chapterStatus;
    if (!access) {
      chapterStatus = ChapterStatus.premium;
    } else if (playable.isNotEmpty &&
        playable.every((n) => n.status == LessonStatus.completed)) {
      chapterStatus = ChapterStatus.completed;
    } else if (playable.every((n) => n.status == LessonStatus.sleeping)) {
      chapterStatus = ChapterStatus.sleeping;
    } else {
      chapterStatus = ChapterStatus.open;
    }
    chapters.add(
      ChapterNode(
        chapter: chapter,
        number: ci + 1,
        status: chapterStatus,
        lessons: List.unmodifiable(nodes),
      ),
    );
  }
  return LessonMap(mode: mode, chapters: List.unmodifiable(chapters));
}

/// The map for [AgeMode] from content + the default profile's progress.
final FutureProviderFamily<LessonMap, AgeMode> lessonMapProvider =
    FutureProvider.family<LessonMap, AgeMode>((ref, mode) async {
      final catalog = await ref.watch(contentCatalogProvider.future);
      final progress = await ref.watch(lessonProgressProvider.future);
      return buildLessonMap(
        catalog: catalog,
        mode: mode,
        progress: progress,
        entitlements: ref.watch(entitlementServiceProvider),
      );
    });

/// What the reward screen offers after a lesson is completed
/// (lesson.md §9), computed as if the result were already stored.
final class AfterCompletion {
  const AfterCompletion({this.nextLessonId, this.completesChapter = false});

  /// Next lesson in the **same chapter** that will be playable, or `null`.
  final String? nextLessonId;

  /// Completing the lesson finishes its chapter (only Map is shown).
  final bool completesChapter;
}

/// [AfterCompletion] for [lessonId] in [mode]. Pure: inserts a completion
/// into [progress] and re-applies the unlock rules.
AfterCompletion afterCompletion({
  required ContentCatalog catalog,
  required AgeMode mode,
  required Map<String, LessonProgress> progress,
  required String lessonId,
  EntitlementService entitlements = const EntitlementService(),
}) {
  final map = buildLessonMap(
    catalog: catalog,
    mode: mode,
    progress: {
      ...progress,
      lessonId:
          progress[lessonId] ??
          LessonProgress(
            lessonId: lessonId,
            bestStars: 1,
            completedAt: DateTime.utc(2000),
            attempts: 1,
          ),
    },
    entitlements: entitlements,
  );
  return AfterCompletion(
    nextLessonId: map.nextLessonInChapter(lessonId),
    completesChapter: map.completesChapter(lessonId),
  );
}
