/// Typed rewards (`assets/content/rewards.json`, D-026).
library;

import 'package:chess_paws/core/settings/age_mode.dart';

/// Board theme every child owns; also used when a stored theme is unknown.
const String kDefaultBoardTheme = 'meadow';

/// What a reward is earned for.
sealed class RewardRule {
  const RewardRule();
}

/// All results of any one age mode's list are stored.
final class CompletedRule extends RewardRule {
  const CompletedRule(this.lists);

  /// Result ids per age mode; at least one mode, never an empty list.
  final Map<AgeMode, List<String>> lists;
}

/// The best stars of all results add up to [count].
final class StarsRule extends RewardRule {
  const StarsRule(this.count);

  final int count;
}

/// [count] daily quests were completed.
final class DailyRule extends RewardRule {
  const DailyRule(this.count);

  final int count;
}

/// Owned from the start.
final class AlwaysRule extends RewardRule {
  const AlwaysRule();
}

/// Anything a child can earn.
sealed class Reward {
  const Reward({
    required this.id,
    required this.nameVoiceKey,
    required this.hintVoiceKey,
    required this.rule,
  });

  /// Unique within its kind.
  final String id;
  final String nameVoiceKey;

  /// Uhu tells how to find it.
  final String hintVoiceKey;
  final RewardRule rule;

  /// Unique over all kinds and stored in the database: never change the
  /// format. E.g. `sticker:beaver`.
  String get key;

  Set<String> get voiceKeys => {nameVoiceKey, hintVoiceKey};
}

/// What a sticker's picture shows.
enum StickerArtKind { animal, chapter, minigame, opponent, leaf }

final class StickerArt {
  const StickerArt(this.kind, this.id);

  final StickerArtKind kind;
  final String id;
}

final class StickerReward extends Reward {
  const StickerReward({
    required super.id,
    required super.nameVoiceKey,
    required super.hintVoiceKey,
    required super.rule,
    required this.ageModes,
    required this.art,
    required this.factVoiceKey,
  });

  /// Modes whose album offers this sticker.
  final Set<AgeMode> ageModes;
  final StickerArt art;
  final String factVoiceKey;

  @override
  String get key => 'sticker:$id';

  @override
  Set<String> get voiceKeys => {...super.voiceKeys, factVoiceKey};
}

final class CostumeReward extends Reward {
  const CostumeReward({
    required super.id,
    required super.nameVoiceKey,
    required super.hintVoiceKey,
    required super.rule,
  });

  @override
  String get key => 'costume:$id';
}

final class ThemeReward extends Reward {
  const ThemeReward({
    required super.id,
    required super.nameVoiceKey,
    required super.hintVoiceKey,
    required super.rule,
  });

  @override
  String get key => 'theme:$id';
}

/// `rewards.json`, valid entries only, in file order.
final class RewardCatalog {
  RewardCatalog({
    List<StickerReward> stickers = const [],
    List<CostumeReward> costumes = const [],
    List<ThemeReward> themes = const [],
    List<String> problems = const [],
  }) : stickers = List.unmodifiable(stickers),
       costumes = List.unmodifiable(costumes),
       themes = List.unmodifiable(themes),
       problems = List.unmodifiable(problems);

  final List<StickerReward> stickers;
  final List<CostumeReward> costumes;
  final List<ThemeReward> themes;

  /// Why entries were skipped.
  final List<String> problems;

  Iterable<Reward> get all => [...stickers, ...costumes, ...themes];

  /// The costume, or `null` (= none) if [id] is null or unknown.
  CostumeReward? costume(String? id) {
    for (final c in costumes) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// [id] if such a theme exists, else [kDefaultBoardTheme].
  String themeIdOrDefault(String? id) =>
      id != null && themes.any((t) => t.id == id) ? id : kDefaultBoardTheme;
}
