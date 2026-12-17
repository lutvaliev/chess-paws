import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_signals.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:flutter/foundation.dart';

/// Sound + haptic for one moment (docs/ux/board.md §6 feedback table).
@immutable
class BoardCue {
  const BoardCue({this.sound, this.haptic});

  static const none = BoardCue();

  final Sfx? sound;
  final Haptic? haptic;

  @override
  bool operator ==(Object other) =>
      other is BoardCue && other.sound == sound && other.haptic == haptic;

  @override
  int get hashCode => Object.hash(sound, haptic);

  @override
  String toString() => 'BoardCue($sound, $haptic)';
}

/// Maps board moments to their sound and haptic. Pure, so the table is
/// unit-tested.
abstract final class BoardFeedback {
  /// Feedback for an interaction event. Moves give no feedback here: they
  /// are confirmed when the host passes the new position ([forMove]).
  static BoardCue forEvent(BoardEvent event) => switch (event) {
    PieceSelected() => const BoardCue(
      sound: Sfx.select,
      haptic: Haptic.selection,
    ),
    EmptySquareTouched() => const BoardCue(sound: Sfx.select),
    SquareTapped() => const BoardCue(
      sound: Sfx.select,
      haptic: Haptic.selection,
    ),
    IllegalAttempt() => const BoardCue(
      sound: Sfx.bounce,
      haptic: Haptic.light,
    ),
    NotYourTurn() || PieceHasNoMoves() => const BoardCue(
      sound: Sfx.wiggle,
      haptic: Haptic.selection,
    ),
    DragReturned() || PromotionCancelled() => const BoardCue(
      sound: Sfx.returnHome,
    ),
    HoverEnteredLegal() => const BoardCue(haptic: Haptic.selection),
    SelectionCleared() || MoveChosen() || PromotionRequested() => BoardCue.none,
  };

  /// Feedback when a move lands on the board.
  static BoardCue forMove(MoveInfo info) {
    if (info.isPromotion) {
      return const BoardCue(sound: Sfx.promote, haptic: Haptic.medium);
    }
    if (info.isCastling) {
      return const BoardCue(sound: Sfx.castle, haptic: Haptic.medium);
    }
    if (info.isCapture) {
      return const BoardCue(sound: Sfx.capture, haptic: Haptic.medium);
    }
    return const BoardCue(sound: Sfx.move, haptic: Haptic.light);
  }

  /// Feedback after the move animation finished: check, and the closing
  /// light tap of a promotion.
  static List<BoardCue> afterMove(MoveInfo info) => [
    if (info.isPromotion) const BoardCue(haptic: Haptic.light),
    if (info.givesCheck) const BoardCue(sound: Sfx.check, haptic: Haptic.light),
  ];

  /// Feedback for a host signal (docs/ux/lesson.md §5.1).
  static BoardCue forSignal(BoardSignalKind kind) => switch (kind) {
    BoardSignalKind.miss => const BoardCue(
      sound: Sfx.bounce,
      haptic: Haptic.light,
    ),
    BoardSignalKind.found => const BoardCue(
      sound: Sfx.lessonFound,
      haptic: Haptic.light,
    ),
    BoardSignalKind.twinkle ||
    BoardSignalKind.celebrate ||
    BoardSignalKind.invite => BoardCue.none,
  };

  /// The "try here" glow appeared.
  static const glowAppeared = BoardCue(sound: Sfx.hint);
}
