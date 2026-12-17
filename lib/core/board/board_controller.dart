import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:flutter/foundation.dart';

/// Something that happened on the board because of a touch.
///
/// The board widget turns these into host callbacks, sounds, haptics and
/// animations (see `BoardFeedback`). No chess rules are decided here: the
/// controller only asks the [Position].
@immutable
sealed class BoardEvent {
  const BoardEvent();
}

/// A movable piece was selected (tap, or touch-down before a drag).
final class PieceSelected extends BoardEvent {
  const PieceSelected(this.square);
  final Square square;
}

/// The selection was cleared without a move.
final class SelectionCleared extends BoardEvent {
  const SelectionCleared();
}

/// The child made a legal move. The host applies it and passes the new
/// position back (with `lastMove`).
final class MoveChosen extends BoardEvent {
  const MoveChosen(this.move, {required this.viaDrag});
  final Move move;

  /// Whether the piece was dropped (snap animation) rather than tapped.
  final bool viaDrag;
}

/// The child tried a destination that is not legal (a gentle miss), or a
/// legal move the host's `acceptMove` filter rejected.
final class IllegalAttempt extends BoardEvent {
  const IllegalAttempt(
    this.from,
    this.to, {
    required this.viaDrag,
    this.rejectedByHost = false,
  });
  final Square from;
  final Square to;
  final bool viaDrag;

  /// The move was legal but `acceptMove` said no (e.g. not the lesson's
  /// goal). Feedback is identical to an illegal attempt.
  final bool rejectedByHost;
}

/// The child picked up an own piece that has no legal move right now
/// (blocked, pinned). It wiggles; nothing is selected and later taps are
/// not counted as mistakes.
final class PieceHasNoMoves extends BoardEvent {
  const PieceHasNoMoves(this.square);
  final Square square;
}

/// The child touched a piece that may not move now.
final class NotYourTurn extends BoardEvent {
  const NotYourTurn(this.square, {required this.reported});
  final Square square;

  /// `false` while the board is disabled: wiggle only, no host event.
  final bool reported;
}

/// An empty square was touched with nothing selected.
final class EmptySquareTouched extends BoardEvent {
  const EmptySquareTouched(this.square);
  final Square square;
}

/// Tap mode only: a square (empty or occupied, any side) was tapped.
/// Neutral feedback; the host judges the tap (lesson tap tasks).
final class SquareTapped extends BoardEvent {
  const SquareTapped(this.square);
  final Square square;
}

/// A drag ended off the board or was cancelled: the piece goes home.
/// Never a mistake.
final class DragReturned extends BoardEvent {
  const DragReturned(this.square);
  final Square square;
}

/// A pawn reached the last rank and the chooser must be shown.
final class PromotionRequested extends BoardEvent {
  const PromotionRequested(this.from, this.to);
  final Square from;
  final Square to;
}

/// The chooser was dismissed: the Bunny springs back. Never a mistake.
final class PromotionCancelled extends BoardEvent {
  const PromotionCancelled(this.from, this.to);
  final Square from;
  final Square to;
}

/// While dragging, the finger entered a legal destination.
final class HoverEnteredLegal extends BoardEvent {
  const HoverEnteredLegal(this.square);
  final Square square;
}

/// A promotion waiting for the child's choice.
@immutable
class PendingPromotion {
  const PendingPromotion(this.from, this.to);
  final Square from;
  final Square to;
}

/// Interaction state of one board: selection, drag and pending promotion.
///
/// Inputs are already converted to squares (`null` = off the board). Every
/// input produces at most one host-relevant [BoardEvent] through [onEvent].
class BoardController extends ChangeNotifier {
  BoardController({
    required Position position,
    required this.onEvent,
    InteractiveSides interactiveSides = InteractiveSides.both,
    PromotionPolicy promotionPolicy = PromotionPolicy.ask,
    bool enabled = true,
    bool Function(Move move)? acceptMove,
    Set<Square>? movableSquares,
    bool tapMode = false,
  }) : _position = position,
       _tapMode = tapMode,
       _interactiveSides = interactiveSides,
       _promotionPolicy = promotionPolicy,
       _enabled = enabled,
       _acceptMove = acceptMove,
       _movableSquares = movableSquares;

  /// Receives every event synchronously.
  final void Function(BoardEvent event) onEvent;

  Position _position;
  InteractiveSides _interactiveSides;
  PromotionPolicy _promotionPolicy;
  bool _enabled;
  bool Function(Move move)? _acceptMove;
  Set<Square>? _movableSquares;
  bool _tapMode;

  Square? _selected;
  List<Move> _selectedMoves = const [];
  Square? _dragFrom;
  Square? _hovered;
  PendingPromotion? _pending;
  bool _selectedOnDown = false;

  Position get position => _position;
  InteractiveSides get interactiveSides => _interactiveSides;
  PromotionPolicy get promotionPolicy => _promotionPolicy;
  bool get enabled => _enabled;

  /// Tap mode: no piece can be picked up; every on-board tap is reported
  /// as [SquareTapped] (docs/content/LESSON_SCHEMA.md §10).
  bool get tapMode => _tapMode;

  /// The selected square, or `null`.
  Square? get selected => _selected;

  /// Square being dragged from, or `null`.
  Square? get dragFrom => _dragFrom;

  /// Square under the finger during a drag, or `null`.
  Square? get hovered => _hovered;

  /// Promotion waiting for the chooser, or `null`.
  PendingPromotion? get pendingPromotion => _pending;

  /// Legal destinations of the selected piece (castling: the king's target).
  Set<Square> get targets => {for (final m in _selectedMoves) m.to};

  /// Destinations that capture (including en passant).
  Set<Square> get captureTargets => {
    for (final m in _selectedMoves)
      if (_position.pieceAt(m.to) != null ||
          (_position.pieceAt(m.from)?.type == PieceType.pawn &&
              m.from.file != m.to.file))
        m.to,
  };

  /// Whether the piece on [square] may be picked up now: its side is
  /// interactive and to move, and (if the host froze pieces) it is listed
  /// in `movableSquares`.
  bool isMovable(Square square) {
    if (!_enabled || _tapMode || !_position.size.contains(square)) {
      return false;
    }
    final piece = _position.pieceAt(square);
    final allowed = _movableSquares;
    return piece != null &&
        piece.side == _position.sideToMove &&
        _interactiveSides.allows(piece.side) &&
        (allowed == null || allowed.contains(square));
  }

  bool _hasMoves(Square square) => _position.legalMovesFrom(square).isNotEmpty;

  bool _accepts(Move move) => _acceptMove?.call(move) ?? true;

  /// Updates inputs from the host. A new position clears selection, drag
  /// and pending promotion (a running drag returns home).
  void configure({
    required Position position,
    required InteractiveSides interactiveSides,
    required PromotionPolicy promotionPolicy,
    required bool enabled,
    bool Function(Move move)? acceptMove,
    Set<Square>? movableSquares,
    bool tapMode = false,
  }) {
    _tapMode = tapMode;
    final positionChanged = position != _position;
    final policyChanged = promotionPolicy != _promotionPolicy;
    _position = position;
    _interactiveSides = interactiveSides;
    _promotionPolicy = promotionPolicy;
    _enabled = enabled;
    _acceptMove = acceptMove;
    _movableSquares = movableSquares;
    var changed = positionChanged;
    if (positionChanged || !enabled) {
      final drag = _dragFrom;
      if (drag != null) {
        _clearDrag();
        onEvent(DragReturned(drag));
      }
    }
    final pending = _pending;
    if (pending != null && (positionChanged || !enabled || policyChanged)) {
      _pending = null;
      changed = true;
      // Same position: the Bunny is still at home and springs back.
      if (!positionChanged) {
        onEvent(PromotionCancelled(pending.from, pending.to));
      }
    }
    final selected = _selected;
    if (selected != null && (positionChanged || !isMovable(selected))) {
      _clearSelection();
      onEvent(const SelectionCleared());
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// A completed tap (or a screen-reader activation) on [square]
  /// (`null` = off the board).
  void tap(Square? square) {
    if (_pending != null) return;
    final selected = _selected;
    if (square == null || !_position.size.contains(square)) {
      if (selected != null) _deselect();
      return;
    }
    final piece = _position.pieceAt(square);
    if (!_enabled) {
      onEvent(
        piece == null
            ? EmptySquareTouched(square)
            : NotYourTurn(square, reported: false),
      );
      return;
    }
    if (_tapMode) {
      onEvent(SquareTapped(square));
      return;
    }
    if (selected != null) {
      if (square == selected) {
        _deselect();
        return;
      }
      final destination = _resolveDestination(selected, square);
      if (destination != null) {
        _attemptMove(selected, destination, viaDrag: false);
      } else if (isMovable(square)) {
        _selectOrWiggle(square);
      } else {
        onEvent(IllegalAttempt(selected, square, viaDrag: false));
      }
      return;
    }
    if (piece == null) {
      onEvent(EmptySquareTouched(square));
    } else if (isMovable(square)) {
      _selectOrWiggle(square);
    } else {
      onEvent(NotYourTurn(square, reported: true));
    }
  }

  /// Selects [square], or — if the piece cannot move at all — wiggles it
  /// without selecting (U1: no mistakes can follow from that touch).
  void _selectOrWiggle(Square square) {
    if (_hasMoves(square)) {
      _select(square);
    } else {
      onEvent(PieceHasNoMoves(square));
    }
  }

  /// Touch-down on [square]. Selects a movable piece immediately (same
  /// feedback as a tap). Returns whether a drag may start from here.
  bool pointerDown(Square? square) {
    _selectedOnDown = false;
    if (_pending != null || square == null || !isMovable(square)) {
      return false;
    }
    // A piece without moves is handled on touch-up (wiggle, no selection).
    if (!_hasMoves(square)) return false;
    final selected = _selected;
    if (selected != square) {
      // Touching the castling rook with the king selected is a move, not a
      // selection switch; it is handled when the touch ends.
      if (selected != null && _resolveDestination(selected, square) != null) {
        return false;
      }
      _select(square);
      _selectedOnDown = true;
    }
    return true;
  }

  /// Touch-up without a drag on [square] (the touch-down square).
  void pointerUp(Square? square) {
    if (_selectedOnDown) {
      _selectedOnDown = false;
      return;
    }
    tap(square);
  }

  /// The finger moved far enough: start dragging the selected piece.
  void dragStart(Square from) {
    if (_selected != from || !isMovable(from)) return;
    _selectedOnDown = false;
    _dragFrom = from;
    _hovered = from;
    notifyListeners();
  }

  /// The finger is over [square] during a drag.
  void dragHover(Square? square) {
    final from = _dragFrom;
    if (from == null || square == _hovered) return;
    _hovered = square;
    if (square != null &&
        square != from &&
        _resolveDestination(from, square) != null) {
      onEvent(HoverEnteredLegal(square));
    }
    notifyListeners();
  }

  /// The finger lifted over [square] (`null` = off the board).
  void dragEnd(Square? square) {
    final from = _dragFrom;
    if (from == null) return;
    _clearDrag();
    if (square == null || !_position.size.contains(square)) {
      onEvent(DragReturned(from));
    } else if (square != from) {
      final destination = _resolveDestination(from, square);
      if (destination != null) {
        _attemptMove(from, destination, viaDrag: true);
        return;
      }
      onEvent(IllegalAttempt(from, square, viaDrag: true));
    }
    notifyListeners();
  }

  /// The system cancelled the drag: the piece returns home, no mistake.
  void dragCancel() {
    final from = _dragFrom;
    _selectedOnDown = false;
    if (from == null) return;
    _clearDrag();
    onEvent(DragReturned(from));
    notifyListeners();
  }

  /// The child picked [type] in the chooser.
  void choosePromotion(PieceType type) {
    final pending = _pending;
    if (pending == null) return;
    final move = Move(pending.from, pending.to, promotion: type);
    if (!_position.isLegal(move)) return;
    _pending = null;
    if (_accepts(move)) {
      onEvent(MoveChosen(move, viaDrag: false));
    } else {
      onEvent(PromotionCancelled(pending.from, pending.to));
      _rejected(pending.from, pending.to, viaDrag: false);
    }
    notifyListeners();
  }

  /// The chooser was dismissed (scrim, Home): the Bunny springs back.
  void cancelPromotion() {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    onEvent(PromotionCancelled(pending.from, pending.to));
    notifyListeners();
  }

  /// The real destination for a touch on [to] with [from] selected, or
  /// `null` if not legal. Touching the king's own castling rook castles
  /// (§5.4), so that returns the king's target square.
  Square? _resolveDestination(Square from, Square to) {
    final moves = from == _selected
        ? _selectedMoves
        : _position.legalMovesFrom(from);
    for (final m in moves) {
      if (m.to == to) return to;
    }
    final mover = _position.pieceAt(from);
    final target = _position.pieceAt(to);
    if (mover?.type == PieceType.king &&
        target == Piece(mover!.side, PieceType.rook)) {
      for (final m in moves) {
        final info = _position.describe(m);
        if (info.isCastling && info.rookFrom == to) return m.to;
      }
    }
    return null;
  }

  void _attemptMove(Square from, Square to, {required bool viaDrag}) {
    _clearSelection();
    final Move move;
    if (_position.needsPromotionChoice(from, to)) {
      switch (_promotionPolicy) {
        case AskPromotion():
          final anyAccepted = PieceType.promotionTypes.any(
            (t) => _accepts(Move(from, to, promotion: t)),
          );
          if (!anyAccepted) {
            _rejected(from, to, viaDrag: viaDrag);
            notifyListeners();
            return;
          }
          _pending = PendingPromotion(from, to);
          onEvent(PromotionRequested(from, to));
          notifyListeners();
          return;
        case FixedPromotion(:final type):
          final fixed = Move(from, to, promotion: type);
          move = _position.isLegal(fixed)
              ? fixed
              : Move(from, to, promotion: PieceType.queen);
      }
    } else {
      move = Move(from, to);
    }
    if (_accepts(move)) {
      onEvent(MoveChosen(move, viaDrag: viaDrag));
    } else {
      _rejected(from, to, viaDrag: viaDrag);
    }
    notifyListeners();
  }

  /// A legal move the host refused: same as a gentle miss, and the piece
  /// stays selected so the child can try again.
  void _rejected(Square from, Square to, {required bool viaDrag}) {
    if (_position.pieceAt(from) != null && isMovable(from)) {
      _selected = from;
      _selectedMoves = _position.legalMovesFrom(from);
    }
    onEvent(
      IllegalAttempt(from, to, viaDrag: viaDrag, rejectedByHost: true),
    );
  }

  void _select(Square square) {
    _selected = square;
    _selectedMoves = _position.legalMovesFrom(square);
    onEvent(PieceSelected(square));
    notifyListeners();
  }

  void _deselect() {
    _clearSelection();
    onEvent(const SelectionCleared());
    notifyListeners();
  }

  void _clearSelection() {
    _selected = null;
    _selectedMoves = const [];
    _selectedOnDown = false;
  }

  void _clearDrag() {
    _dragFrom = null;
    _hovered = null;
  }
}
