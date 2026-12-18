import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_report.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The child's learning in the current age mode, for the parent area.
final FutureProvider<ProgressReport> progressReportProvider =
    FutureProvider.autoDispose<ProgressReport>((
      ref,
    ) async {
      final content = await ref.watch(contentCatalogProvider.future);
      final games = await ref.watch(minigameContentProvider.future);
      final results = await ref.watch(lessonProgressProvider.future);
      final settings = await ref.watch(storedSettingsProvider.future);
      return buildProgressReport(
        chapters: content.chapters,
        games: games.catalog,
        results: results,
        mode: settings.ageMode,
      );
    });

/// Time in the app over the last seven days, oldest first.
final StreamProvider<List<DayUsage>> recentUsageProvider =
    StreamProvider.autoDispose<List<DayUsage>>(
      (ref) => ref
          .watch(usageRepositoryProvider)
          .watchRecent(kDefaultProfileId, ref.watch(currentDayProvider)),
    );

/// Today's time and extra minutes.
final StreamProvider<DayUsage> todayUsageProvider =
    StreamProvider.autoDispose<DayUsage>(
      (ref) => ref
          .watch(usageRepositoryProvider)
          .watchDay(kDefaultProfileId, ref.watch(currentDayProvider)),
    );
