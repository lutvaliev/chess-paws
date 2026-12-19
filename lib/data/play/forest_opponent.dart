import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/content/content_models.dart';

/// The animals a child can play against, weakest first (PROJECT_BRIEF §3.3).
/// Only the first one is free (§4).
enum ForestOpponent {
  hedgehog(AiLevel.easy, ContentTier.free),
  badger(AiLevel.medium, ContentTier.premium),
  wolf(AiLevel.hard, ContentTier.premium),
  bear(AiLevel.expert, ContentTier.premium)
  ;

  const ForestOpponent(this.level, this.tier);

  final AiLevel level;
  final ContentTier tier;

  /// Key of the "beaten" mark in the progress table.
  String get progressId => 'play_$name';

  /// Uhu introduces this opponent.
  String get introKey => 'uhu.play.$name.intro';

  static ForestOpponent? byId(String id) => values.asNameMap()[id];
}
