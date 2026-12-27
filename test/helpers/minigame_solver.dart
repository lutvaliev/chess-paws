import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays the authored solution in the real session and expects a win.
void expectSolvable(MinigameLevel level) {
  final session = openSession(level, mode: level.ageModes.single)
    ..startPlaying();
  switch (level) {
    case CollectCarrotsLevel(:final solutionMoves):
      MinigameStepResult? last;
      for (final m in solutionMoves) {
        last = session.onMove(m);
        expect(last.cue, isNot(MinigameCue.miss), reason: m.uci);
      }
      expect(last?.won, isTrue);
    case HideLionLevel(:final solutionMoves):
      MinigameStepResult? last;
      for (final m in solutionMoves) {
        last = session.onMove(m);
      }
      expect(last?.won, isTrue, reason: level.id);
    case BunnyBattleLevel(
      :final solutionMoves,
      :final opponentScript,
      :final childSide,
    ):
      var opp = 0;
      for (var i = 0; i < solutionMoves.length; i++) {
        final r = session.onMove(solutionMoves[i]);
        if (r.won) return;
        expect(session.state.position.sideToMove, isNot(childSide));
        expect(opp, lessThan(opponentScript.length));
        session.applyOpponentMove(opponentScript[opp++]);
      }
      fail('bunny battle ${level.id} did not win on the authored line');
    case WhereCanGoLevel():
      MinigameStepResult? last;
      for (final name in level.solution) {
        last = session.onTap(Square.tryParse(name)!);
        expect(last.cue, isNot(MinigameCue.miss), reason: name);
      }
      expect(last?.won, isTrue);
    case CountThreatsLevel(:final answer):
      expect(session.onCount(answer).won, isTrue);
    case MateInOneLevel(:final solutionMoves):
      expect(session.onMove(solutionMoves.first).won, isTrue);
    case MateInTwoLevel(:final solutionMoves, :final reply):
      final first = session.onMove(solutionMoves.first);
      expect(first.cue, isNot(MinigameCue.miss), reason: level.id);
      expect(first.won, isFalse, reason: level.id);
      expect(session.pickOpponentMove(), reply, reason: level.id);
      session.applyOpponentMove(reply);
      expect(session.onMove(solutionMoves.last).won, isTrue, reason: level.id);
  }
}
