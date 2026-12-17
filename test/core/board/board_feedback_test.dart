import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_feedback.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:flutter_test/flutter_test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  test('interaction events map to the spec table (§6)', () {
    final a = sq('a1');
    expect(
      BoardFeedback.forEvent(PieceSelected(a)),
      const BoardCue(sound: Sfx.select, haptic: Haptic.selection),
    );
    expect(
      BoardFeedback.forEvent(IllegalAttempt(a, a, viaDrag: true)),
      const BoardCue(sound: Sfx.bounce, haptic: Haptic.light),
    );
    expect(
      BoardFeedback.forEvent(NotYourTurn(a, reported: true)),
      const BoardCue(sound: Sfx.wiggle, haptic: Haptic.selection),
    );
    expect(
      BoardFeedback.forEvent(DragReturned(a)),
      const BoardCue(sound: Sfx.returnHome),
    );
    expect(
      BoardFeedback.forEvent(HoverEnteredLegal(a)),
      const BoardCue(haptic: Haptic.selection),
    );
    expect(BoardFeedback.forEvent(const SelectionCleared()), BoardCue.none);
    // No touch is silent.
    expect(
      BoardFeedback.forEvent(EmptySquareTouched(a)).sound,
      Sfx.select,
    );
  });

  test('moves: move / capture / castle / promote, then check', () {
    MoveInfo info(String fen, String uci) =>
        Position.fromFen(fen).describe(Move.fromUci(uci));
    expect(
      BoardFeedback.forMove(Position.initial().describe(Move.fromUci('e2e4'))),
      const BoardCue(sound: Sfx.move, haptic: Haptic.light),
    );
    expect(
      BoardFeedback.forMove(
        info('4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1', 'e4d5'),
      ).sound,
      Sfx.capture,
    );
    expect(
      BoardFeedback.forMove(
        info('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1', 'e1g1'),
      ).sound,
      Sfx.castle,
    );
    final promo = info('7k/P7/8/8/8/8/8/K7 w - - 0 1', 'a7a8q');
    expect(BoardFeedback.forMove(promo).sound, Sfx.promote);
    expect(BoardFeedback.afterMove(promo), [
      const BoardCue(haptic: Haptic.light),
      const BoardCue(sound: Sfx.check, haptic: Haptic.light),
    ]);
  });
}
