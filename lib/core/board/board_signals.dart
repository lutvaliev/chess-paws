import 'package:chess_paws/chess/chess.dart';
import 'package:flutter/foundation.dart';

/// One-shot square feedback a host can trigger on a `ChessBoard`
/// (docs/content/LESSON_SCHEMA.md §10.2, docs/ux/lesson.md §5).
enum BoardSignalKind {
  /// Wrong square in a tap task: soft ripple (reduced motion: flash),
  /// `sfx.board.bounce`, light haptic.
  miss,

  /// Correct square found: sparkle, `sfx.lesson.found`, light haptic.
  found,

  /// Re-tap of an already found square: a small twinkle, no extra sound.
  twinkle,

  /// Success sparkle on target squares; silent (the host plays
  /// `sfx.lesson.task_done`).
  celebrate,

  /// "Your turn": the piece on the square hops once (empty square: a soft
  /// outline flash). Silent.
  invite,
}

/// A signal for [square]; [id] makes every signal unique.
@immutable
class BoardSignal {
  const BoardSignal(this.kind, this.square, this.id);

  final BoardSignalKind kind;
  final Square square;
  final int id;

  @override
  String toString() => 'BoardSignal(${kind.name}, ${square.name})';
}

/// Host → board channel for transient square effects. Create one per
/// screen, pass it to `ChessBoard.signals`, and call [miss] / [found] / …;
/// the board drains and animates them. Signals sent while no board is
/// attached are dropped when the next board attaches.
class BoardSignals extends ChangeNotifier {
  final List<BoardSignal> _pending = [];
  var _next = 0;

  /// Gentle miss on [square].
  void miss(Square square) => _add(BoardSignalKind.miss, [square]);

  /// "Found" sparkle on [square].
  void found(Square square) => _add(BoardSignalKind.found, [square]);

  /// Twinkle on an already found [square].
  void twinkle(Square square) => _add(BoardSignalKind.twinkle, [square]);

  /// Success sparkle on [squares].
  void celebrate(Iterable<Square> squares) =>
      _add(BoardSignalKind.celebrate, squares);

  /// Invite bounce on [squares].
  void invite(Iterable<Square> squares) =>
      _add(BoardSignalKind.invite, squares);

  void _add(BoardSignalKind kind, Iterable<Square> squares) {
    var added = false;
    for (final s in squares) {
      _pending.add(BoardSignal(kind, s, _next++));
      added = true;
    }
    if (added) notifyListeners();
  }

  /// Signals not yet shown, oldest first; clears the queue.
  List<BoardSignal> takePending() {
    final out = List<BoardSignal>.of(_pending);
    _pending.clear();
    return out;
  }
}
