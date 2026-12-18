/// Which rewards a child has (D-026). Pure: rewards are computed from stored
/// results, never granted.
library;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/reward_models.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';

/// Everything the reward rules look at.
final class RewardProgress {
  const RewardProgress({this.results = const {}, this.dailyCompleted = 0});

  /// Stored results (lessons, mini-games, opponents) by id.
  final Map<String, LessonProgress> results;

  /// Number of completed daily quests.
  final int dailyCompleted;

  /// Best stars over all results.
  int get stars => results.values.fold(0, (sum, r) => sum + r.bestStars);
}

/// Whether [rule] is met.
bool isEarned(RewardRule rule, RewardProgress progress) => switch (rule) {
  CompletedRule(:final lists) => lists.values.any(
    (ids) => ids.every(progress.results.containsKey),
  ),
  StarsRule(:final count) => progress.stars >= count,
  DailyRule(:final count) => progress.dailyCompleted >= count,
  AlwaysRule() => true,
};

enum RewardState {
  locked,

  /// Earned, not looked at yet (the "new" mark).
  fresh,

  /// Earned and seen.
  earned
  ;

  bool get isOwned => this != locked;
}

/// One reward with its state.
final class RewardStatus<T extends Reward> {
  const RewardStatus(this.reward, this.state);

  final T reward;
  final RewardState state;
}

/// Everything the album, costume and theme screens show.
final class RewardOverview {
  const RewardOverview({
    this.stickers = const [],
    this.costumes = const [],
    this.themes = const [],
  });

  /// Stickers of the current age mode plus any already earned.
  final List<RewardStatus<StickerReward>> stickers;
  final List<RewardStatus<CostumeReward>> costumes;
  final List<RewardStatus<ThemeReward>> themes;

  /// Whether anything carries the "new" mark.
  bool get hasNew => <RewardStatus<Reward>>[
    ...stickers,
    ...costumes,
    ...themes,
  ].any((s) => s.state == RewardState.fresh);
}

/// The state of every reward. [seen] holds [Reward.key]s. Rewards owned from
/// the start are never "new".
RewardOverview evaluateRewards({
  required RewardCatalog catalog,
  required RewardProgress progress,
  required Set<String> seen,
  required AgeMode mode,
}) {
  RewardStatus<T> status<T extends Reward>(T reward) {
    final RewardState state;
    if (!isEarned(reward.rule, progress)) {
      state = RewardState.locked;
    } else if (reward.rule is AlwaysRule || seen.contains(reward.key)) {
      state = RewardState.earned;
    } else {
      state = RewardState.fresh;
    }
    return RewardStatus(reward, state);
  }

  return RewardOverview(
    stickers: List.unmodifiable([
      for (final s in catalog.stickers.map(status))
        if (s.reward.ageModes.contains(mode) || s.state.isOwned) s,
    ]),
    costumes: List.unmodifiable(catalog.costumes.map(status)),
    themes: List.unmodifiable(catalog.themes.map(status)),
  );
}

/// Rewards earned in [after] but not in [before], in catalog order.
List<Reward> newlyEarned({
  required RewardCatalog catalog,
  required RewardProgress before,
  required RewardProgress after,
}) => [
  for (final r in catalog.all)
    if (isEarned(r.rule, after) && !isEarned(r.rule, before)) r,
];
