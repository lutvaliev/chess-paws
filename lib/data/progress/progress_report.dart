import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:flutter/foundation.dart';

/// One chapter or mini-game as a grown-up sees it in the parent area.
@immutable
class TopicProgress {
  const TopicProgress({
    required this.id,
    required this.titleVoiceKey,
    required this.isGame,
    required this.done,
    required this.total,
    required this.struggled,
  });

  final String id;

  /// The topic's name is the text of this voice line.
  final String titleVoiceKey;

  /// A mini-game rather than a chapter of lessons.
  final bool isGame;

  /// Completed lessons or levels.
  final int done;
  final int total;

  /// Completed items whose best result is a single star: they took many
  /// hints (lesson.md §9), so the topic is worth practising together.
  final int struggled;

  bool get isWeak => struggled > 0;

  @override
  bool operator ==(Object other) =>
      other is TopicProgress &&
      other.id == id &&
      other.titleVoiceKey == titleVoiceKey &&
      other.isGame == isGame &&
      other.done == done &&
      other.total == total &&
      other.struggled == struggled;

  @override
  int get hashCode =>
      Object.hash(id, titleVoiceKey, isGame, done, total, struggled);

  @override
  String toString() =>
      'TopicProgress($id, $done/$total, struggled: $struggled)';
}

/// What the parent area shows about the child's learning (PROJECT_BRIEF
/// §3.6) in one age mode.
@immutable
class ProgressReport {
  const ProgressReport({required this.chapters, required this.games});

  /// Chapters in map order.
  final List<TopicProgress> chapters;

  /// Mini-games in hub order.
  final List<TopicProgress> games;

  int get lessonsDone => chapters.fold(0, (sum, c) => sum + c.done);
  int get lessonsTotal => chapters.fold(0, (sum, c) => sum + c.total);
  int get levelsDone => games.fold(0, (sum, g) => sum + g.done);
  int get levelsTotal => games.fold(0, (sum, g) => sum + g.total);

  /// Topics worth practising, most single-star items first, then in order.
  List<TopicProgress> get weakTopics {
    final all = [...chapters, ...games];
    final weak =
        [
          for (var i = 0; i < all.length; i++)
            if (all[i].isWeak) (i, all[i]),
        ]..sort((a, b) {
          final byCount = b.$2.struggled.compareTo(a.$2.struggled);
          return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
        });
    return [for (final (_, t) in weak) t];
  }
}

/// Builds the report for [mode] from stored [results] (lesson and level
/// ids share one table, D-021).
ProgressReport buildProgressReport({
  required ChapterCatalog chapters,
  required MinigameCatalog games,
  required Map<String, LessonProgress> results,
  required AgeMode mode,
}) {
  TopicProgress topic(
    String id,
    String title,
    List<String> items, {
    required bool isGame,
  }) {
    var done = 0;
    var struggled = 0;
    for (final item in items) {
      final result = results[item];
      if (result == null) continue;
      done++;
      if (result.bestStars <= 1) struggled++;
    }
    return TopicProgress(
      id: id,
      titleVoiceKey: title,
      isGame: isGame,
      done: done,
      total: items.length,
      struggled: struggled,
    );
  }

  return ProgressReport(
    chapters: [
      for (final c in chapters.chaptersFor(mode))
        topic(c.id, c.titleVoiceKey, c.lessonsFor(mode), isGame: false),
    ],
    games: [
      for (final g in games.gamesFor(mode))
        topic(g.id, g.titleVoiceKey, g.levelsFor(mode), isGame: true),
    ],
  );
}
