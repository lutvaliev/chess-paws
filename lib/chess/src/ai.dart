import 'dart:math';

import 'package:chess_paws/chess/src/game.dart';
import 'package:chess_paws/chess/src/move.dart';
import 'package:chess_paws/chess/src/position.dart';

/// Strength of the computer player, weakest first.
enum AiLevel {
  /// Looks at its own move only and often plays just anything.
  easy(depth: 1, mistakeChance: 0.5, margin: 80),

  /// Sees simple captures, still careless.
  medium(depth: 1, mistakeChance: 0.2, margin: 40),

  /// Sees the reply to its move, rarely careless.
  hard(depth: 2, mistakeChance: 0.07, margin: 25),

  /// Looks three half-moves ahead and makes no deliberate mistakes.
  expert(depth: 3, mistakeChance: 0, margin: 10)
  ;

  const AiLevel({
    required this.depth,
    required this.mistakeChance,
    required this.margin,
  });

  /// Half-moves searched before captures are resolved.
  final int depth;

  /// Probability of playing a random legal move instead of a good one.
  final double mistakeChance;

  /// Moves this many centipawns below the best are equally likely, so
  /// games differ.
  final int margin;
}

/// Picks moves for the computer. Pure and synchronous: run it in an isolate.
final class ComputerPlayer {
  /// Creates a player; inject [random] for repeatable games.
  ComputerPlayer(this.level, {Random? random}) : _random = random ?? Random();

  /// Playing strength.
  final AiLevel level;
  final Random _random;

  /// A legal move for the side to move in [game], or `null` if it is over.
  Move? chooseMove(Game game) {
    if (game.isOver) return null;
    final legal = game.position.legalMoves;
    if (_random.nextDouble() < level.mistakeChance) {
      return legal[_random.nextInt(legal.length)];
    }
    final ranked = MoveSearch(
      depth: level.depth,
    ).rank(game.position, margin: level.margin, drawn: _drawnKeys(game));
    // A forced mate is never traded for a merely good move.
    if (ranked.first.score > MoveSearch.mateScore ~/ 2) {
      return ranked.first.move;
    }
    return ranked[_random.nextInt(ranked.length)].move;
  }

  /// A good move for a hint, or `null` if [game] is over.
  static Move? bestMove(Game game) {
    if (game.isOver) return null;
    return MoveSearch(
      depth: AiLevel.expert.depth,
    ).rank(game.position, drawn: _drawnKeys(game)).first.move;
  }

  /// Positions that already occurred twice: once more is a draw.
  static Set<String> _drawnKeys(Game game) {
    final seen = <String>{};
    return {
      for (final p in game.positions)
        if (!seen.add(p.repetitionKey)) p.repetitionKey,
    };
  }
}
