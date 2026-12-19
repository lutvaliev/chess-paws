import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Interrupted games against the computer, one per opponent
/// (docs/ux/parent_zone.md §10.3). Opponents are named by
/// `ForestOpponent.name`.
class SavedGamesRepository {
  SavedGamesRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Stores [game], replacing the one saved for [opponentId]. A game that is
  /// over or has no moves only clears it: there is nothing to go on with.
  Future<void> save(String profileId, String opponentId, Game game) async {
    if (game.isOver || game.moves.isEmpty) return clear(profileId, opponentId);
    await _db
        .into(_db.savedGames)
        .insertOnConflictUpdate(
          SavedGamesCompanion.insert(
            profileId: profileId,
            opponentId: opponentId,
            moves: game.uciMoves.join(' '),
            updatedAt: _now(),
          ),
        );
  }

  /// The saved game, or `null`. One that cannot be replayed is thrown away.
  Future<Game?> load(String profileId, String opponentId) async {
    final row =
        await (_db.select(_db.savedGames)..where(
              (g) =>
                  g.profileId.equals(profileId) &
                  g.opponentId.equals(opponentId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    try {
      final game = Game.fromUci(Position.initial(), row.moves.split(' '));
      if (!game.isOver) return game;
    } on Object catch (e) {
      debugPrint('Saved game dropped: ${e.runtimeType}');
    }
    await clear(profileId, opponentId);
    return null;
  }

  Future<void> clear(String profileId, String opponentId) =>
      (_db.delete(_db.savedGames)..where(
            (g) =>
                g.profileId.equals(profileId) & g.opponentId.equals(opponentId),
          ))
          .go();
}

final savedGamesRepositoryProvider = Provider<SavedGamesRepository>(
  (ref) => SavedGamesRepository(ref.watch(appDatabaseProvider)),
);
