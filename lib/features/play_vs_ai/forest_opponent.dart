import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/game/game_session.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Builds the player behind a [ForestOpponent]; replaced in tests.
final opponentFactoryProvider = Provider<Opponent Function(AiLevel level)>(
  (ref) => LocalAIOpponent.new,
);

/// Finds hints; replaced in tests.
final hintSourceProvider = Provider<HintSource>((ref) => computeHint);

/// Unfinished games of this app run, so going home does not lose a game.
/// Kept as move lists, the same form an online game would use.
class UnfinishedGames {
  final _moves = <ForestOpponent, List<String>>{};

  Game resume(ForestOpponent opponent) =>
      Game.fromUci(Position.initial(), _moves[opponent] ?? const []);

  void save(ForestOpponent opponent, GameSession session) {
    if (session.game.isOver) {
      _moves.remove(opponent);
    } else {
      _moves[opponent] = session.game.uciMoves;
    }
  }
}

final unfinishedGamesProvider = Provider<UnfinishedGames>(
  (ref) => UnfinishedGames(),
);
