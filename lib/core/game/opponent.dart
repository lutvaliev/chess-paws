import 'dart:isolate';

import 'package:chess_paws/chess/chess.dart';

/// Who plays the other side. The game screen and `GameSession` know only
/// this interface, so a remote player can be added later (PROJECT_BRIEF §6).
// One method today, but a named role with several implementations.
// ignore: one_member_abstracts
abstract interface class Opponent {
  /// The reply in [game], where it is this opponent's turn. `null` means the
  /// move is made on the same board (two children, one device).
  Future<Move>? requestMove(Game game);
}

/// Two players on one device: both sides move on the board.
class LocalHotseatOpponent implements Opponent {
  const LocalHotseatOpponent();

  @override
  Future<Move>? requestMove(Game game) => null;
}

/// The computer, thinking in a background isolate so the board stays smooth.
class LocalAIOpponent implements Opponent {
  const LocalAIOpponent(this.level);

  final AiLevel level;

  @override
  Future<Move> requestMove(Game game) {
    final (start, moves, level) = (game.start, game.uciMoves, this.level);
    return Isolate.run(
      () => ComputerPlayer(level).chooseMove(Game.fromUci(start, moves))!,
    );
  }
}

/// Finds a good move for the child ("Uhu is thinking…").
typedef HintSource = Future<Move?> Function(Game game);

/// [HintSource] that searches in a background isolate.
Future<Move?> computeHint(Game game) {
  final (start, moves) = (game.start, game.uciMoves);
  return Isolate.run(
    () => ComputerPlayer.bestMove(Game.fromUci(start, moves)),
  );
}
