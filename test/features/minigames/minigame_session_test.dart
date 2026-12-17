import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const voice = TaskVoice(
    instruction: 'uhu.minigame.test.instruction',
    hint: 'uhu.minigame.test.hint',
    success: 'uhu.minigame.test.success',
  );
  const stars = StarThresholds(threeMaxHintPoints: 0, twoMaxHintPoints: 2);

  group('CollectCarrotsSession', () {
    test('wins after collecting every carrot', () {
      final level = CollectCarrotsLevel(
        id: 't',
        gameId: 'collect_carrots',
        ageModes: const {AgeMode.toddler},
        titleVoiceKey: 'uhu.minigame.test.title',
        intro: const ['uhu.minigame.test.intro'],
        position: Position.fromFen('4/4/4/R3 w - - 0 1'),
        voice: voice,
        stars: stars,
        outro: 'uhu.minigame.test.outro',
        solution: const ['a1a4'],
        carrots: {Square.tryParse('a4')!},
        par: 1,
        solutionMoves: [Move.fromUci('a1a4')],
        movable: {Square.tryParse('a1')!},
      );
      final session = CollectCarrotsSession(level)..startPlaying();
      final result = session.onMove(Move.fromUci('a1a4'));
      expect(result.won, isTrue);
      expect(session.starsFor(mode: AgeMode.toddler), 3);
    });
  });

  group('HideLionSession', () {
    test('wins when the lion escapes check', () {
      final level = HideLionLevel(
        id: 't',
        gameId: 'hide_lion',
        ageModes: const {AgeMode.toddler},
        titleVoiceKey: 'uhu.minigame.test.title',
        intro: const ['uhu.minigame.test.intro'],
        position: Position.fromFen('r3/4/4/K3 w - - 0 1'),
        voice: voice,
        stars: stars,
        outro: 'uhu.minigame.test.outro',
        solution: const ['a1b1'],
        piece: Square.tryParse('a1')!,
        par: 1,
        solutionMoves: [Move.fromUci('a1b1')],
      );
      final session = HideLionSession(level)..startPlaying();
      expect(session.onMove(Move.fromUci('a1b1')).won, isTrue);
    });
  });

  group('MateInOneSession', () {
    test('wins only on a mating move', () {
      final level = MateInOneLevel(
        id: 't',
        gameId: 'mate_in_one',
        ageModes: const {AgeMode.junior},
        titleVoiceKey: 'uhu.minigame.test.title',
        intro: const ['uhu.minigame.test.intro'],
        position: Position.fromFen('6k1/5ppp/8/8/8/8/8/R3K3 w Q - 0 1'),
        voice: voice,
        stars: stars,
        outro: 'uhu.minigame.test.outro',
        solution: const ['a1a8'],
        solutionMoves: [Move.fromUci('a1a8')],
      );
      final session = MateInOneSession(level)..startPlaying();
      expect(session.onMove(Move.fromUci('a1b1')).won, isFalse);
      expect(session.onMove(Move.fromUci('a1a8')).won, isTrue);
    });
  });

  group('CountThreatsSession', () {
    test('accepts the correct count', () {
      final level = CountThreatsLevel(
        id: 't',
        gameId: 'count_threats',
        ageModes: const {AgeMode.junior},
        titleVoiceKey: 'uhu.minigame.test.title',
        intro: const ['uhu.minigame.test.intro'],
        position: Position.fromFen('8/8/8/4p3/8/3N4/8/4R3 w - - 0 1'),
        voice: voice,
        stars: stars,
        outro: 'uhu.minigame.test.outro',
        solution: const ['2'],
        target: Square.tryParse('e5')!,
        by: Side.white,
        answer: 2,
      );
      final session = CountThreatsSession(level)..startPlaying();
      expect(session.onCount(1).won, isFalse);
      expect(session.onCount(2).won, isTrue);
    });
  });
}
