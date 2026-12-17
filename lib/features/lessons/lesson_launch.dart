import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;

/// What opening a lesson route resolves to.
sealed class LessonLaunch {
  const LessonLaunch();
}

/// The lesson can start.
final class LaunchReady extends LessonLaunch {
  const LaunchReady({
    required this.lesson,
    required this.mode,
    required this.isReplay,
    required this.after,
    required this.subtitles,
  });

  final Lesson lesson;
  final AgeMode mode;

  /// Completed before (toddler: Play shows at once).
  final bool isReplay;

  /// Reward buttons (computed as if this run completes it).
  final AfterCompletion after;

  /// Junior subtitles setting.
  final bool subtitles;
}

/// The id is not a lesson of any chapter (bad deep link): back to the map.
final class LaunchUnknown extends LessonLaunch {
  const LaunchUnknown();
}

/// The lesson is listed but its file is missing / invalid, or the child
/// may not open it (sleeping / premium): Uhu says "oops", Map only.
final class LaunchBroken extends LessonLaunch {
  const LaunchBroken();
}

/// Resolves a lesson id once per opening. Progress and settings are read,
/// not watched: saving the result must not restart the lesson.
final FutureProviderFamily<LessonLaunch, String> lessonLaunchProvider =
    FutureProvider.autoDispose.family<LessonLaunch, String>((ref, id) async {
      final catalog = await ref.watch(contentCatalogProvider.future);
      final settings = await ref.read(storedSettingsProvider.future);
      // Fresh from the database, not `lessonProgressProvider`: its only
      // watcher (the map) sits under the lesson route and Riverpod pauses
      // it there, so "Next lesson" would see the progress before the
      // result just saved and think the next lesson is still asleep.
      final progress = await ref
          .read(progressRepositoryProvider)
          .load(kDefaultProfileId);
      final entitlements = ref.read(entitlementServiceProvider);
      final mode = settings.ageMode;
      final listed = AgeMode.values.any(
        (m) => catalog.chapters.chapterOfLesson(id, m) != null,
      );
      if (!listed) return const LaunchUnknown();
      final lesson = catalog.lesson(id);
      if (lesson == null) return const LaunchBroken();
      final map = buildLessonMap(
        catalog: catalog,
        mode: mode,
        progress: progress,
        entitlements: entitlements,
      );
      final node = map.node(id);
      // A lesson of the other age mode (debug switch) may still be played;
      // a sleeping / premium one may not (deep links).
      if (node != null && !node.status.isPlayable) return const LaunchBroken();
      return LaunchReady(
        lesson: lesson,
        mode: mode,
        isReplay: progress.containsKey(id),
        after: afterCompletion(
          catalog: catalog,
          mode: mode,
          progress: progress,
          lessonId: id,
          entitlements: entitlements,
        ),
        subtitles: settings.subtitles,
      );
    });
