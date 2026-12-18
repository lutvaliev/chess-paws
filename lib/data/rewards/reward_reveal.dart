/// What a level just earned (docs/ux/rewards.md §6).
library;

import 'package:chess_paws/core/rewards/reward_card.dart';
import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Saves a result and finds out what it earned.
class RewardLedger {
  const RewardLedger({
    required RewardsRepository repository,
    required Future<RewardCatalog> Function() catalog,
  }) : _repository = repository,
       _catalog = catalog;

  final RewardsRepository _repository;
  final Future<RewardCatalog> Function() _catalog;

  /// Runs [save] and returns the rewards that are new because of it. Never
  /// throws: [save] runs even if the rewards cannot be evaluated, and any
  /// failure only means an empty list.
  Future<List<Reward>> record(Future<void> Function() save) async {
    RewardProgress? before;
    try {
      before = await _repository.loadProgress(kDefaultProfileId);
    } on Object catch (e) {
      debugPrint('Rewards: progress before a level failed: ${e.runtimeType}');
    }
    try {
      await save();
    } on Object catch (e) {
      debugPrint('Saving a level result failed: ${e.runtimeType}');
      return const [];
    }
    if (before == null) return const [];
    try {
      return newlyEarned(
        catalog: await _catalog(),
        before: before,
        after: await _repository.loadProgress(kDefaultProfileId),
      );
    } on Object catch (e) {
      debugPrint('Rewards: evaluation after a level failed: ${e.runtimeType}');
      return const [];
    }
  }
}

final rewardLedgerProvider = Provider<RewardLedger>(
  (ref) => RewardLedger(
    repository: ref.watch(rewardsRepositoryProvider),
    catalog: () => ref.read(rewardCatalogProvider.future),
  ),
);

/// What Uhu says about [rewards]; empty for none. Several at once are not
/// listed by name.
List<String> newRewardLines(List<Reward> rewards) => switch (rewards) {
  [] => const [],
  [final one] => [
    switch (one) {
      StickerReward() => 'uhu.rewards.new.sticker',
      CostumeReward() => 'uhu.rewards.new.costume',
      ThemeReward() => 'uhu.rewards.new.theme',
    },
    one.nameVoiceKey,
  ],
  _ => const [kNewRewardsKey],
};

/// The cards of [rewards] for the strip.
List<RewardCard> rewardCards(List<Reward> rewards) => [
  for (final r in rewards)
    switch (r) {
      StickerReward(:final art) => RewardCard.sticker(
        artKind: art.kind.name,
        id: art.id,
        nameKey: r.nameVoiceKey,
      ),
      CostumeReward() => RewardCard.costume(id: r.id, nameKey: r.nameVoiceKey),
      ThemeReward() => RewardCard.theme(id: r.id, nameKey: r.nameVoiceKey),
    },
];
