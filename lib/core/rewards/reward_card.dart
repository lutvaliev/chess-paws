import 'package:flutter/foundation.dart';

/// Voice line of two or more rewards at once, and of the pile card.
const kNewRewardsKey = 'uhu.rewards.new.many';

enum RewardCardKind { sticker, costume, theme }

/// What one reward card shows.
@immutable
class RewardCard {
  const RewardCard.sticker({
    required String this.artKind,
    required this.id,
    required this.nameKey,
  }) : kind = RewardCardKind.sticker;

  const RewardCard.costume({required this.id, required this.nameKey})
    : kind = RewardCardKind.costume,
      artKind = null;

  const RewardCard.theme({required this.id, required this.nameKey})
    : kind = RewardCardKind.theme,
      artKind = null;

  final RewardCardKind kind;

  /// Stickers only: `art.kind` of `rewards.json`.
  final String? artKind;

  /// Art id of a sticker, else the id of the costume or theme.
  final String id;

  /// Voice key of the name.
  final String nameKey;
}
