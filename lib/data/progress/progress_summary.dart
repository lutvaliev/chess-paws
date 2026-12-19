import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/play/forest_opponent.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One lesson, mini-game level or computer opponent.
final class LevelSummary {
  const LevelSummary({required this.id, this.bestStars, this.attempts = 0});

  final String id;

  /// 1-3; `null` = not completed yet.
  final int? bestStars;

  /// How many times it was completed. Tries that were left are not stored.
  final int attempts;

  bool get isCompleted => bestStars != null;

  /// How much it looks like practice would help (parent_zone.md §4.3).
  /// Three stars never count, whatever the attempts: the child likes it.
  int get practicePoints => switch (bestStars) {
    1 => 2,
    2 when attempts >= 2 => 1,
    _ => 0,
  };
}

enum TopicKind { chapter, minigame, opponents }

/// One chapter, one mini-game, or all computer opponents.
final class TopicSummary {
  const TopicSummary({
    required this.kind,
    required this.id,
    required this.titleVoiceKey,
    required this.levels,
  });

  final TopicKind kind;

  /// Chapter id, game id or `opponents`.
  final String id;

  /// Key of the spoken title, whose text names the topic; `null` for the
  /// opponents.
  final String? titleVoiceKey;

  /// In the order they are played; broken content is left out.
  final List<LevelSummary> levels;

  int get completedCount => levels.where((l) => l.isCompleted).length;

  int get stars => levels.fold(0, (sum, l) => sum + (l.bestStars ?? 0));

  int get practicePoints => levels.fold(0, (sum, l) => sum + l.practicePoints);
}

/// What the parent zone shows about progress (parent_zone.md §4). Daily
/// quests are not part of it.
final class ProgressSummary {
  const ProgressSummary({
    required this.mode,
    required this.topics,
    required this.hasOtherModeResults,
  });

  final AgeMode mode;

  /// All topics of [mode] in content order, also those not begun.
  final List<TopicSummary> topics;

  /// The other age mode has results too; they are not counted here.
  final bool hasOtherModeResults;

  int get levelsCompleted => topics.fold(0, (sum, t) => sum + t.completedCount);

  int get stars => topics.fold(0, (sum, t) => sum + t.stars);
}

/// Computes the [ProgressSummary] of [mode] from the stored [results].
ProgressSummary summarizeProgress({
  required ContentCatalog catalog,
  required MinigameContent minigames,
  required AgeMode mode,
  required Map<String, LessonProgress> results,
}) {
  List<LevelSummary> levels(Iterable<String> ids) => List.unmodifiable([
    for (final id in ids)
      LevelSummary(
        id: id,
        bestStars: results[id]?.bestStars,
        attempts: results[id]?.attempts ?? 0,
      ),
  ]);

  List<TopicSummary> topicsOf(AgeMode mode) => List.unmodifiable([
    for (final c in catalog.chapters.chaptersFor(mode))
      TopicSummary(
        kind: TopicKind.chapter,
        id: c.id,
        titleVoiceKey: c.titleVoiceKey,
        levels: levels(c.lessonsFor(mode).where(catalog.isAvailable)),
      ),
    for (final g in minigames.catalog.gamesFor(mode))
      TopicSummary(
        kind: TopicKind.minigame,
        id: g.id,
        titleVoiceKey: g.titleVoiceKey,
        levels: levels(g.levelsFor(mode).where(minigames.isAvailable)),
      ),
    if (mode == AgeMode.junior)
      TopicSummary(
        kind: TopicKind.opponents,
        id: 'opponents',
        titleVoiceKey: null,
        levels: levels(ForestOpponent.values.map((o) => o.progressId)),
      ),
  ]);

  return ProgressSummary(
    mode: mode,
    topics: topicsOf(mode),
    hasOtherModeResults: AgeMode.values
        .where((m) => m != mode)
        .expand(topicsOf)
        .any((t) => t.completedCount > 0),
  );
}

/// "Good to practice" (parent_zone.md §4.3): at most three topics, most
/// points first, then content order. Always empty in the 3-5 mode, where
/// every completion gives three stars and the data cannot tell.
List<TopicSummary> topicsToPractice(ProgressSummary summary) {
  if (summary.mode == AgeMode.toddler) return const [];
  final ranked =
      [
        for (final (i, t) in summary.topics.indexed)
          if (t.practicePoints > 0) (order: i, topic: t),
      ]..sort((a, b) {
        final points = b.topic.practicePoints.compareTo(a.topic.practicePoints);
        return points != 0 ? points : a.order.compareTo(b.order);
      });
  return [for (final r in ranked.take(3)) r.topic];
}

/// Progress of the default profile in its current age mode.
final progressSummaryProvider = FutureProvider<ProgressSummary>((ref) async {
  final mode = await ref.watch(
    storedSettingsProvider.selectAsync((s) => s.ageMode),
  );
  return summarizeProgress(
    catalog: await ref.watch(contentCatalogProvider.future),
    minigames: await ref.watch(minigameContentProvider.future),
    mode: mode,
    results: await ref.watch(lessonProgressProvider.future),
  );
});
