// All classes here are deeply immutable (final fields only); the lint cannot
// see that without package:meta, which lib/chess does not depend on.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:chess_paws/chess/src/exceptions.dart';
import 'package:chess_paws/chess/src/move.dart';
import 'package:chess_paws/chess/src/position.dart';
import 'package:chess_paws/chess/src/types.dart';

/// Final result of a game.
enum GameResult {
  /// White won.
  whiteWins,

  /// Black won.
  blackWins,

  /// Draw.
  draw,
}

/// Why a game ended.
enum GameEndReason {
  /// The side to move is checkmated.
  checkmate,

  /// The side to move has no legal move and is not in check.
  stalemate,

  /// Neither side can checkmate.
  insufficientMaterial,

  /// The same position occurred for the third time.
  threefoldRepetition,

  /// 100 half-moves without a capture or pawn move.
  fiftyMoveRule,
}

/// How a game ended: [result] and [reason].
final class GameOutcome {
  /// Creates an outcome.
  const GameOutcome(this.result, this.reason);

  /// Who won (or draw).
  final GameResult result;

  /// Why the game ended.
  final GameEndReason reason;

  /// The winning side, or `null` for a draw.
  Side? get winner => switch (result) {
    GameResult.whiteWins => Side.white,
    GameResult.blackWins => Side.black,
    GameResult.draw => null,
  };

  @override
  bool operator ==(Object other) =>
      other is GameOutcome && other.result == result && other.reason == reason;

  @override
  int get hashCode => Object.hash(result, reason);

  @override
  String toString() => 'GameOutcome(${result.name}, ${reason.name})';
}

/// An immutable two-sided game: a start position plus the moves played
/// from it, sides alternating. Not meant for one-sided lessons/mini-games
/// (use `Position.playKeepingTurn` and goal checks on the position there).
///
/// [play] and [undo] return new games. A game can be rebuilt from its start
/// position and UCI move list ([Game.fromUci], [uciMoves]).
///
/// Draws by threefold repetition and the fifty-move rule are applied
/// automatically (no claim needed). On boards where a side has no king,
/// the game never ends by checkmate; a side without legal moves counts as
/// stalemate — so capturing the opponent's last piece ends the game as a
/// stalemate draw.
final class Game {
  /// Starts a game from [start] (standard initial position by default).
  factory Game([Position? start]) {
    final position = start ?? Position.initial();
    return Game._(List.unmodifiable([position]), const []);
  }

  /// Rebuilds a game by playing [uciMoves] from [start]. Throws
  /// [IllegalMoveException] at the first malformed or illegal move.
  /// Like [play], a move after the game is over (including automatic
  /// draws) is rejected.
  factory Game.fromUci(Position start, Iterable<String> uciMoves) {
    var game = Game(start);
    for (final uci in uciMoves) {
      game = game.playUci(uci);
    }
    return game;
  }

  const Game._(this.positions, this.moves);

  /// Every position of the game, starting with [start]; one more than
  /// [moves].
  final List<Position> positions;

  /// Moves played so far.
  final List<Move> moves;

  /// The start position.
  Position get start => positions.first;

  /// The current position.
  Position get position => positions.last;

  /// Moves in UCI notation (input for [Game.fromUci]).
  List<String> get uciMoves => [for (final m in moves) m.uci];

  /// Whether there is a move to undo.
  bool get canUndo => moves.isNotEmpty;

  /// Plays [move]. Throws [IllegalMoveException] if it is illegal or the
  /// game is already over.
  Game play(Move move) {
    if (isOver) throw IllegalMoveException(move.uci, position.toFen());
    final next = position.play(move);
    return Game._(
      List.unmodifiable([...positions, next]),
      List.unmodifiable([...moves, move]),
    );
  }

  /// Parses and plays a UCI move (see [play]).
  Game playUci(String uci) {
    final move = Move.tryParseUci(uci);
    if (move == null) throw IllegalMoveException(uci, position.toFen());
    return play(move);
  }

  /// Takes back the last move. Throws [StateError] if there is none.
  Game undo() {
    if (!canUndo) throw StateError('No move to undo');
    return Game._(
      List.unmodifiable(positions.sublist(0, positions.length - 1)),
      List.unmodifiable(moves.sublist(0, moves.length - 1)),
    );
  }

  /// How often the current position has occurred (by
  /// [Position.repetitionKey]).
  int get repetitionCount {
    final key = position.repetitionKey;
    return positions.where((p) => p.repetitionKey == key).length;
  }

  /// Whether the current position occurred at least three times.
  bool get isThreefoldRepetition => repetitionCount >= 3;

  /// The outcome, or `null` while the game is in progress.
  GameOutcome? get outcome {
    final p = position;
    if (p.legalMoves.isEmpty) {
      if (p.isCheck) {
        return GameOutcome(
          p.sideToMove == Side.white
              ? GameResult.blackWins
              : GameResult.whiteWins,
          GameEndReason.checkmate,
        );
      }
      return const GameOutcome(GameResult.draw, GameEndReason.stalemate);
    }
    if (p.isInsufficientMaterial) {
      return const GameOutcome(
        GameResult.draw,
        GameEndReason.insufficientMaterial,
      );
    }
    if (isThreefoldRepetition) {
      return const GameOutcome(
        GameResult.draw,
        GameEndReason.threefoldRepetition,
      );
    }
    if (p.isFiftyMoveRule) {
      return const GameOutcome(GameResult.draw, GameEndReason.fiftyMoveRule);
    }
    return null;
  }

  /// Whether the game has ended.
  bool get isOver => outcome != null;
}
