import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:flutter/foundation.dart';

/// One two-sided game between the child and an [Opponent].
///
/// Owns the moves, whose turn it is, take-backs and hints; knows nothing
/// about widgets, sound or voice.
class GameSession extends ChangeNotifier {
  GameSession({
    required this.opponent,
    this.childSide = Side.white,
    this.hintSource = computeHint,
    this.minReplyDelay = const Duration(milliseconds: 900),
    Game? game,
  }) : _game = game ?? Game() {
    _requestReply();
  }

  final Opponent opponent;
  final Side childSide;
  final HintSource hintSource;

  /// The reply never comes sooner: the child's move animation ends first and
  /// the opponent seems to think.
  final Duration minReplyDelay;

  Game _game;
  Move? _lastMove;
  Move? _hint;
  var _thinking = false;
  var _hintPending = false;
  var _failed = false;
  var _disposed = false;

  /// Bumped whenever the position changes, so late answers are ignored.
  var _turn = 0;

  Game get game => _game;

  /// The move to animate; `null` after a take-back or restart.
  Move? get lastMove => _lastMove;

  /// The opponent is choosing a move.
  bool get thinking => _thinking;

  /// Uhu is looking for a hint.
  bool get hintPending => _hintPending;

  /// The suggested move, until the position changes.
  Move? get hint => _hint;

  /// The opponent could not answer; [retry] asks again.
  bool get replyFailed => _failed;

  /// A move may be made on this board now.
  bool get canMove => !_thinking && !_failed && !_game.isOver;

  /// There is a move of the child to take back.
  bool get canUndo =>
      _game.moves.length > (_game.start.sideToMove == childSide ? 0 : 1);

  /// Plays a move made on the board. Illegal or out-of-turn moves are
  /// ignored.
  void play(Move move) {
    if (!canMove || !_game.position.isLegal(move)) return;
    _apply(move);
    _requestReply();
  }

  /// Takes back the child's last move together with the reply to it. Also
  /// works while the opponent is thinking and after the game has ended.
  void undo() {
    if (!canUndo) return;
    var game = _game.undo();
    if (opponent is! LocalHotseatOpponent) {
      while (game.position.sideToMove != childSide) {
        game = game.undo();
      }
    }
    _reset(game);
  }

  /// Starts again from the same start position.
  void restart() {
    _reset(Game(_game.start));
    _requestReply();
  }

  /// Asks for a hint; the answer appears in [hint].
  Future<void> requestHint() async {
    if (!canMove || _hintPending || _hint != null) return;
    final turn = _turn;
    _hintPending = true;
    notifyListeners();
    Move? move;
    try {
      move = await hintSource(_game);
    } on Object catch (e) {
      debugPrint('GameSession: no hint: $e');
    }
    if (_disposed || turn != _turn) return;
    _hintPending = false;
    _hint = move;
    notifyListeners();
  }

  /// Asks the opponent again after [replyFailed].
  void retry() {
    if (_failed) _requestReply();
  }

  void _apply(Move move) {
    _changed();
    _game = _game.play(move);
    _lastMove = move;
    notifyListeners();
  }

  void _reset(Game game) {
    _changed();
    _game = game;
    _lastMove = null;
    notifyListeners();
  }

  void _changed() {
    _turn++;
    _thinking = false;
    _failed = false;
    _hintPending = false;
    _hint = null;
  }

  void _requestReply() {
    if (_game.isOver || _game.position.sideToMove == childSide) return;
    final reply = opponent.requestMove(_game);
    if (reply == null) return;
    _thinking = true;
    _failed = false;
    notifyListeners();
    unawaited(_awaitReply(reply, _turn));
  }

  Future<void> _awaitReply(Future<Move> reply, int turn) async {
    Move? move;
    try {
      (move, _) = await (
        reply,
        Future<void>.delayed(minReplyDelay),
      ).wait;
    } on Object catch (e) {
      debugPrint('GameSession: the opponent did not answer: $e');
    }
    if (_disposed || turn != _turn) return;
    if (move == null || !_game.position.isLegal(move)) {
      _thinking = false;
      _failed = true;
      notifyListeners();
      return;
    }
    _apply(move);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
