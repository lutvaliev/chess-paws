/// Where a reward is found, for hints and the sticker's source line.
library;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/reward_models.dart';

sealed class RewardPlace {
  const RewardPlace();
}

final class ChapterPlace extends RewardPlace {
  const ChapterPlace(this.chapter);

  final Chapter chapter;
}

final class GamePlace extends RewardPlace {
  const GamePlace(this.game);

  final MinigameInfo game;
}

final class OpponentPlace extends RewardPlace {
  const OpponentPlace(this.opponentId);

  final String opponentId;
}

final class DailyPlace extends RewardPlace {
  const DailyPlace();
}

final class StarsPlace extends RewardPlace {
  const StarsPlace();
}

/// The place of [rule], preferring the list of [mode]; `null` if unknown.
RewardPlace? rewardPlace(
  RewardRule rule, {
  required AgeMode mode,
  ChapterCatalog? chapters,
  MinigameCatalog? games,
}) {
  switch (rule) {
    case DailyRule():
      return const DailyPlace();
    case StarsRule():
      return const StarsPlace();
    case AlwaysRule():
      return null;
    case CompletedRule(:final lists):
      final id = (lists[mode] ?? lists.values.first).first;
      if (id.startsWith('play_')) return OpponentPlace(id.substring(5));
      for (final m in AgeMode.values) {
        final chapter = chapters?.chapterOfLesson(id, m);
        if (chapter != null) return ChapterPlace(chapter);
        final game = games?.gameOfLevel(id, m);
        if (game != null) return GamePlace(game);
      }
      return null;
  }
}
