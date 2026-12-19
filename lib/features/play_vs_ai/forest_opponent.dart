import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/data/play/forest_opponent.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/play/forest_opponent.dart';

/// Builds the player behind a [ForestOpponent]; replaced in tests.
final opponentFactoryProvider = Provider<Opponent Function(AiLevel level)>(
  (ref) => LocalAIOpponent.new,
);

/// Finds hints; replaced in tests.
final hintSourceProvider = Provider<HintSource>((ref) => computeHint);

/// Unfinished games, so neither going home nor closing the app loses one
/// ("our game will wait for you"). Kept in memory for this run and stored on
/// the device after every move.
class UnfinishedGames {
  UnfinishedGames(this._stored);

  final SavedGamesRepository _stored;
  final _games = <ForestOpponent, Game>{};

  /// The game to go on with, if this run knows it already.
  Game? known(ForestOpponent opponent) => _games[opponent];

  /// The game to go on with, or a new one. Never fails: a game that cannot
  /// be read starts anew.
  Future<Game> resume(ForestOpponent opponent) async {
    final known = _games[opponent];
    if (known != null) return known;
    Game? stored;
    try {
      stored = await _stored.load(kDefaultProfileId, opponent.name);
    } on Object catch (e) {
      debugPrint('Unfinished game not read: ${e.runtimeType}');
    }
    return _games[opponent] ??= stored ?? Game();
  }

  /// Remembers [game]. One that is over or begins again is forgotten.
  Future<void> save(ForestOpponent opponent, Game game) async {
    _games[opponent] = game.isOver ? Game() : game;
    try {
      await _stored.save(kDefaultProfileId, opponent.name, game);
    } on Object catch (e) {
      debugPrint('Unfinished game not stored: ${e.runtimeType}');
    }
  }
}

final unfinishedGamesProvider = Provider<UnfinishedGames>(
  (ref) => UnfinishedGames(ref.watch(savedGamesRepositoryProvider)),
);
