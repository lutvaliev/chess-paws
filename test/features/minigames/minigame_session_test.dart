import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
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

  CollectCarrotsLevel carrots({
    String fen = '4/4/4/R3 w - - 0 1',
    Set<Square>? carrots,
    int par = 1,
  }) => CollectCarrotsLevel(
    id: 't',
    gameId: 'collect_carrots',
    ageModes: const {AgeMode.junior},
    titleVoiceKey: 'uhu.minigame.test.title',
    intro: const ['uhu.minigame.test.intro'],
    position: Position.fromFen(fen),
    voice: voice,
    stars: stars,
    outro: 'uhu.minigame.test.outro',
    solution: const ['a1a4'],
    carrots: carrots ?? {Square.tryParse('a4')!},
    par: par,
    solutionMoves: [Move.fromUci('a1a4')],
  );

  group('stars and glow', () {
    test('one move over par costs one hint point, as in lessons', () {
      final session = CollectCarrotsSession(carrots())
        ..startPlaying()
        ..onMove(Move.fromUci('a1b1'));
      expect(session.onMove(Move.fromUci('b1b4')).won, isFalse);
      expect(session.onMove(Move.fromUci('b4a4')).won, isTrue);
      // Over par with no misses: one hint point, which is two stars here.
      expect(session.starsFor(mode: AgeMode.junior), 2);
    });

    test('glow after two misses is for toddlers only', () {
      for (final mode in AgeMode.values) {
        final session = openSession(carrots(), mode: mode)
          ..startPlaying()
          ..onMove(Move.fromUci('a1b2'))
          ..onMove(Move.fromUci('a1b2'));
        expect(
          session.state.glowSquares,
          mode == AgeMode.toddler ? isNotEmpty : isEmpty,
          reason: mode.name,
        );
      }
    });

    test('the child plays the side to move', () {
      final level = carrots(
        fen: '4/4/4/r3 b - - 0 1',
      );
      expect(openSession(level).state.childSide, Side.black);
    });
  });

  group('BunnyBattleSession', () {
    BunnyBattleLevel battle(String fen) => BunnyBattleLevel(
      id: 't',
      gameId: 'bunny_battle',
      ageModes: const {AgeMode.toddler},
      titleVoiceKey: 'uhu.minigame.test.title',
      intro: const ['uhu.minigame.test.intro'],
      position: Position.fromFen(
        fen,
        rules: RuleSet.defaultFor(
          Position.fromFen(fen).size,
        ).copyWith(allowPawnDoubleStep: false),
      ),
      voice: voice,
      stars: stars,
      outro: 'uhu.minigame.test.outro',
      solution: const [],
      childSide: Side.white,
      solutionMoves: const [],
      opponentScript: const [],
    );

    test('promotion wins', () {
      final session = BunnyBattleSession(battle('5/P4/5/4p/5 w - - 0 1'))
        ..startPlaying();
      final result = session.onMove(Move.fromUci('a4a5'));
      expect(result.won, isTrue);
      expect(session.state.opponentThinking, isFalse);
    });

    test('a stuck opponent counts as a win', () {
      // After b3xc4 Moon has no pawn left.
      final session = BunnyBattleSession(battle('5/5/2p2/1P3/5 w - - 0 1'))
        ..startPlaying();
      expect(session.onMove(Move.fromUci('b2c3')).won, isTrue);
    });

    test('opponent promotion or a stuck child is a soft loss', () {
      final session = BunnyBattleSession(battle('5/5/5/4p/P4 w - - 0 1'))
        ..startPlaying()
        ..onMove(Move.fromUci('a1a2'));
      final reply = session.pickOpponentMove()!;
      final result = session.applyOpponentMove(reply);
      expect(result.softLost, isTrue);
      expect(result.state.spokenKey, 'uhu.minigame.common.almost');
      expect(result.state.boardEnabled, isFalse);
      expect(
        session.onMove(Move.fromUci('a2a3')).state.position,
        result.state.position,
        reason: 'moves are ignored during the soft retry',
      );
      session.softReset();
      expect(session.state.phase, MinigamePhase.playing);
      expect(session.state.position.pieceAt(Square.tryParse('a1')!), isNotNull);
    });
  });

  group('misses', () {
    test('a non-mating move bounces without a last-move mark', () {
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
      final result = session.onMove(Move.fromUci('a1a7'));
      expect(result.cue, MinigameCue.miss);
      expect(result.state.lastMove, isNull);
      expect(result.state.position, level.position);
      expect(result.state.spokenKey, voice.hint);
    });

    test('where can it go: wrong taps miss, all targets win', () {
      final level = WhereCanGoLevel(
        id: 't',
        gameId: 'where_can_go',
        ageModes: const {AgeMode.toddler},
        titleVoiceKey: 'uhu.minigame.test.title',
        intro: const ['uhu.minigame.test.intro'],
        position: Position.fromFen('3/3/R2 w - - 0 1'),
        voice: voice,
        stars: stars,
        outro: 'uhu.minigame.test.outro',
        solution: const ['a3', 'a2', 'b1', 'c1'],
        piece: Square.tryParse('a1')!,
      );
      final session = WhereCanGoSession(level)..startPlaying();
      expect(session.onTap(Square.tryParse('b2')!).cue, MinigameCue.miss);
      expect(session.hintPoints, 1);
      for (final s in ['a3', 'a2', 'b1']) {
        expect(session.onTap(Square.tryParse(s)!).won, isFalse);
      }
      expect(session.onTap(Square.tryParse('c1')!).won, isTrue);
    });

    test('count the dangers: each wrong number is a miss', () {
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
      final session = CountThreatsSession(level)
        ..startPlaying()
        ..onCount(0)
        ..onCount(3);
      expect(session.hintPoints, 2);
      expect(session.onCount(2).won, isTrue);
      expect(session.starsFor(mode: AgeMode.junior), 2);
    });
  });

  group('MateInTwoSession', () {
    const finish = TaskVoice(
      instruction: 'uhu.minigame.test.finish',
      hint: 'uhu.minigame.test.finish_hint',
      success: 'uhu.minigame.test.finish_success',
    );
    // Two first moves work here: f6f7 (authored) and f6g6.
    MateInTwoLevel puzzle() => MateInTwoLevel(
      id: 't',
      gameId: 'mate_in_two',
      ageModes: const {AgeMode.junior},
      titleVoiceKey: 'uhu.minigame.test.title',
      intro: const ['uhu.minigame.test.intro'],
      position: Position.fromFen('7k/8/5K2/8/8/8/8/R7 w - - 0 1'),
      voice: voice,
      stars: stars,
      outro: 'uhu.minigame.test.outro',
      solution: const ['f6f7', 'a1h1'],
      finish: finish,
      solutionMoves: [Move.fromUci('f6f7'), Move.fromUci('a1h1')],
      reply: Move.fromUci('h8h7'),
    );
    MinigameSession open() => openSession(puzzle())..startPlaying();

    test('first move, reply, mate', () {
      final session = open();
      final first = session.onMove(Move.fromUci('f6f7'));
      expect(first.won, isFalse);
      expect(first.cue, MinigameCue.move);
      expect(first.state.opponentThinking, isTrue);
      expect(first.state.boardEnabled, isFalse);

      final reply = session.applyOpponentMove(session.pickOpponentMove()!);
      expect(reply.newTask, isTrue);
      expect(reply.state.lastMove, Move.fromUci('h8h7'));
      expect(reply.state.spokenKey, finish.instruction);
      expect(reply.state.boardEnabled, isTrue);
      expect(reply.state.childSide, Side.white);

      final mate = session.onMove(Move.fromUci('a1h1'));
      expect(mate.won, isTrue);
      expect(mate.state.spokenKey, finish.success);
      expect(session.starsFor(mode: AgeMode.junior), 3);
    });

    test('another first move that forces mate is accepted too', () {
      final session = open();
      expect(session.onMove(Move.fromUci('f6g6')).cue, MinigameCue.move);
      final reply = session.pickOpponentMove()!;
      expect(reply, Move.fromUci('h8g8'));
      session.applyOpponentMove(reply);
      expect(session.onMove(Move.fromUci('a1a8')).won, isTrue);
    });

    test('a move that lets the lion go bounces back', () {
      final session = open();
      final result = session.onMove(Move.fromUci('a1a8'));
      expect(result.cue, MinigameCue.miss);
      expect(result.state.position, puzzle().position);
      expect(result.state.lastMove, isNull);
      expect(result.state.spokenKey, voice.hint);
      expect(session.pickOpponentMove(), isNull);
    });

    test('a miss in the second step keeps the first move', () {
      final session = open()..onMove(Move.fromUci('f6f7'));
      session.applyOpponentMove(session.pickOpponentMove()!);
      final before = session.state.position;
      final result = session.onMove(Move.fromUci('a1a2'));
      expect(result.cue, MinigameCue.miss);
      expect(result.state.position, before);
      expect(result.state.spokenKey, finish.hint);
      expect(session.onMove(Move.fromUci('a1h1')).won, isTrue);
      expect(session.starsFor(mode: AgeMode.junior), 2);
    });

    test('two misses in a step light the animal to move, for that step', () {
      final session = open()..onMove(Move.fromUci('a1a2'));
      expect(session.state.glowSquares, isEmpty);
      session.onIllegal();
      expect(session.state.glowSquares, {Square.tryParse('f6')});
      session.onMove(Move.fromUci('f6f7'));
      expect(session.state.glowSquares, isEmpty);
      session
        ..applyOpponentMove(session.pickOpponentMove()!)
        ..onMove(Move.fromUci('a1a2'));
      expect(session.state.glowSquares, isEmpty);
      session.onMove(Move.fromUci('a1a2'));
      expect(session.state.glowSquares, {Square.tryParse('a1')});
    });

    test('moves are ignored while the opponent thinks', () {
      final session = open()..onMove(Move.fromUci('f6f7'));
      final waiting = session.onMove(Move.fromUci('a1h1'));
      expect(waiting.cue, isNull);
      expect(session.onIllegal().cue, isNull);
      expect(session.hintPoints, 0);
    });

    test('a soft reset starts from the first move', () {
      final session = open()..onMove(Move.fromUci('f6f7'));
      session
        ..applyOpponentMove(session.pickOpponentMove()!)
        ..softReset();
      expect(session.state.position, puzzle().position);
      expect(session.state.spokenKey, voice.instruction);
      expect(session.onMove(Move.fromUci('f6f7')).cue, MinigameCue.move);
    });
  });

  group('real mate-in-two levels', () {
    MateInTwoLevel load(String id) =>
        parseMinigameLevel(
              File('assets/content/minigames/$id.json').readAsStringSync(),
              source: id,
            )
            as MateInTwoLevel;

    test('step 2 takes only checkmate, not a slower forced mate', () {
      final level = load('mate2_j1');
      final s = openSession(level)
        ..startPlaying()
        ..onMove(level.solutionMoves.first)
        ..applyOpponentMove(level.reply);
      final slow = Move.fromUci('g1g2');
      expect(s.state.position.forcesMate(slow, within: 2), isTrue);
      expect(s.onMove(slow).cue, MinigameCue.miss);
    });

    test('captures sound like captures, in both halves of the move', () {
      final level = load('mate2_j6');
      final s = openSession(level)..startPlaying();
      expect(s.onMove(level.solutionMoves.first).cue, MinigameCue.capture);
      expect(s.applyOpponentMove(level.reply).cue, MinigameCue.capture);
    });

    test('misses of both steps add up to the stars', () {
      int stars(int first, int second) {
        final level = load('mate2_j2');
        final s = openSession(level)..startPlaying();
        for (var i = 0; i < first; i++) {
          s.onIllegal();
        }
        s
          ..onMove(level.solutionMoves.first)
          ..applyOpponentMove(level.reply);
        for (var i = 0; i < second; i++) {
          s.onIllegal();
        }
        expect(s.onMove(level.solutionMoves.last).won, isTrue);
        return s.starsFor(mode: AgeMode.junior);
      }

      expect(
        [stars(1, 1), stars(2, 1), stars(2, 3), stars(3, 3)],
        [3, 2, 2, 1],
      );
    });
  });
}
