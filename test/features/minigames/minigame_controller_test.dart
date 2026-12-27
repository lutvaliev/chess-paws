import 'dart:async';
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/default_voice_service.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:chess_paws/features/minigames/minigame_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

MinigameLevel _load(String id) => parseMinigameLevel(
  File('assets/content/minigames/$id.json').readAsStringSync(),
  source: '$id.json',
);

final VoiceLines _realLines = VoiceLines.parse(
  File(VoiceLines.bundleKey).readAsStringSync(),
);

/// Never used: without a voice every line is only simulated.
class _NoBackend implements VoiceAudioBackend, TtsBackend {
  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoSession implements AudioSessionPlatform {
  @override
  Future<void> apply(AudioSessionMode mode) async {}
}

/// White a1 vs black e2 on 5×5 without double steps: Moon promotes first.
BunnyBattleLevel _losingBattle(AgeMode mode) {
  const fen = '5/5/5/4p/P4 w - - 0 1';
  return BunnyBattleLevel(
    id: 'b',
    gameId: 'bunny_battle',
    ageModes: {mode},
    titleVoiceKey: 'uhu.t.title',
    intro: const ['uhu.t.intro'],
    position: Position.fromFen(
      fen,
      rules: RuleSet.defaultFor(
        Position.fromFen(fen).size,
      ).copyWith(allowPawnDoubleStep: false),
    ),
    voice: const TaskVoice(
      instruction: 'uhu.t.instruction',
      hint: 'uhu.t.hint',
      success: 'uhu.t.success',
    ),
    stars: const StarThresholds(threeMaxHintPoints: 0, twoMaxHintPoints: 2),
    outro: 'uhu.t.outro',
    solution: const [],
    childSide: Side.white,
    solutionMoves: const [],
    opponentScript: const [],
  );
}

/// Runs [body] in fake time and returns uncaught async errors.
List<Object> _guarded(void Function(FakeAsync async) body) {
  final errors = <Object>[];
  runZonedGuarded(() => fakeAsync(body), (e, _) => errors.add(e));
  return errors;
}

void main() {
  late FakeVoice voice;
  late List<int> won;

  MinigameController make(MinigameLevel level, AgeMode mode) {
    voice = FakeVoice();
    won = [];
    return MinigameController(
      level: level,
      mode: mode,
      voice: voice,
      sfx: FakeSfx(),
      haptics: FakeHaptics(),
      onWon: won.add,
    );
  }

  void startAndPlay(FakeAsync async, MinigameController c) {
    unawaited(c.start());
    async.elapse(const Duration(seconds: 10));
    expect(c.state.phase, MinigamePhase.playing);
  }

  test('a double tap on the right count wins once', () {
    final level = _load('threats_j1') as CountThreatsLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      unawaited(c.onCount(level.answer));
      async.elapse(const Duration(milliseconds: 50));
      unawaited(c.onCount(level.answer));
      async.elapse(const Duration(seconds: 10));
      expect(c.state.phase, MinigamePhase.reward);
    });
    expect(errors, isEmpty);
    expect(won, [3]);
    expect(
      voice.keys.where((k) => k == level.outro),
      hasLength(1),
      reason: 'the outro plays once',
    );
  });

  test('the reward opens before the praise line ends', () {
    final level = _load('threats_j1') as CountThreatsLevel;
    _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      unawaited(c.onCount(level.answer));
      async.elapse(const Duration(milliseconds: 10));
      expect(c.state.phase, MinigamePhase.reward);
      expect(won, [3]);
    });
  });

  test('leaving during the intro stops Uhu and throws nothing', () {
    final level = _load('carrots_t1');
    late int keysAtDispose;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.toddler);
      unawaited(c.start());
      async.elapse(const Duration(milliseconds: 300));
      keysAtDispose = voice.keys.length;
      c.dispose();
      async.elapse(const Duration(seconds: 10));
    });
    expect(errors, isEmpty);
    expect(voice.keys.sublist(keysAtDispose), isEmpty);
  });

  test('leaving during a bunny battle move line throws nothing', () {
    final level = _load('battle_t1') as BunnyBattleLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.toddler);
      startAndPlay(async, c);
      unawaited(c.onMove(level.solutionMoves.first));
      async.elapse(const Duration(milliseconds: 200));
      c.dispose();
      async.elapse(const Duration(seconds: 10));
    });
    expect(errors, isEmpty);
  });

  for (final mode in AgeMode.values) {
    test('${mode.name}: a soft loss resets the board by itself', () {
      final errors = _guarded((async) {
        final c = make(_losingBattle(mode), mode);
        startAndPlay(async, c);
        unawaited(c.onMove(Move.fromUci('a1a2')));
        async.elapse(const Duration(seconds: 6));
        expect(c.state.phase, MinigamePhase.playing);
        expect(c.state.boardEnabled, isTrue);
        expect(c.state.position.pieceAt(Square.tryParse('a1')!), isNotNull);
      });
      expect(errors, isEmpty);
      expect(voice.keys, contains('uhu.minigame.common.almost'));
      expect(won, isEmpty);
    });
  }

  test('leaving during the soft-retry beat throws nothing', () {
    final errors = _guarded((async) {
      final c = make(_losingBattle(AgeMode.toddler), AgeMode.toddler);
      startAndPlay(async, c);
      unawaited(c.onMove(Move.fromUci('a1a2')));
      async.elapse(const Duration(milliseconds: 1500));
      expect(c.state.phase, MinigamePhase.softRetry);
      c.dispose();
      async.elapse(const Duration(seconds: 5));
    });
    expect(errors, isEmpty);
  });

  test('battle_t3: capturing the last Moon bunny wins', () {
    final level = _load('battle_t3') as BunnyBattleLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.toddler);
      startAndPlay(async, c);
      unawaited(c.onMove(Move.fromUci('b2b3')));
      // The only Moon reply is c5c4.
      async.elapse(const Duration(seconds: 5));
      expect(
        c.state.position.pieceAt(Square.tryParse('c4')!)?.side,
        Side.black,
      );
      unawaited(c.onMove(Move.fromUci('b3c4')));
      async.elapse(const Duration(seconds: 5));
      expect(c.state.phase, MinigamePhase.reward);
    });
    expect(errors, isEmpty);
    expect(won, [3]);
  });

  test('a wrong move in hide the Lion speaks the hint', () {
    final level = _load('hide_j1') as HideLionLevel;
    _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      voice.said.clear();
      final illegal = [
        for (final to in level.position.size.squares)
          if (!level.position.isLegal(Move(level.piece, to)) &&
              to != level.piece)
            Move(level.piece, to),
      ].first;
      unawaited(c.onMove(illegal));
      async.elapse(const Duration(seconds: 3));
    });
    expect(voice.keys, [level.voice.hint]);
    expect(won, isEmpty);
  });

  test('the opponent replies without waiting for a voice line', () {
    final level = _load('battle_t1') as BunnyBattleLevel;
    _guarded((async) {
      final c = make(level, AgeMode.toddler);
      startAndPlay(async, c);
      voice.said.clear();
      unawaited(c.onMove(level.solutionMoves.first));
      async.elapse(const Duration(milliseconds: 750));
      expect(c.state.opponentThinking, isFalse);
      expect(c.state.boardEnabled, isTrue);
      expect(c.state.position.sideToMove, level.childSide);
    });
    expect(voice.keys, isEmpty, reason: 'a good step is not narrated');
  });

  test('mate in two: reply after the pause, then Uhu gives the new task', () {
    final level = _load('mate2_j2') as MateInTwoLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      voice.said.clear();
      unawaited(c.onMove(level.solutionMoves.first));
      async.elapse(const Duration(milliseconds: 300));
      expect(c.state.opponentThinking, isTrue);
      expect(c.state.boardEnabled, isFalse);
      expect(voice.keys, isEmpty);
      async.elapse(const Duration(milliseconds: 450));
      expect(c.state.lastMove, level.reply);
      expect(c.state.boardEnabled, isTrue);
      expect(voice.keys, [level.finish.instruction]);
      unawaited(c.onMove(level.solutionMoves.last));
      async.elapse(const Duration(seconds: 5));
      expect(c.state.phase, MinigamePhase.reward);
    });
    expect(errors, isEmpty);
    expect(won, [3]);
    expect(voice.keys, [
      level.finish.instruction,
      level.finish.success,
      level.outro,
    ]);
  });

  test('mate in two: leaving before the reply stays quiet', () {
    final level = _load('mate2_j2') as MateInTwoLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      voice.said.clear();
      unawaited(c.onMove(level.solutionMoves.first));
      c.leave();
      async.elapse(const Duration(seconds: 3));
      c.dispose();
    });
    expect(errors, isEmpty);
    expect(voice.keys, isEmpty);
    expect(won, isEmpty);
  });

  test('leaving after a win stops the praise and skips the outro', () {
    final level = _load('threats_j1') as CountThreatsLevel;
    final errors = _guarded((async) {
      final c = make(level, AgeMode.junior);
      startAndPlay(async, c);
      unawaited(c.onCount(level.answer));
      async.elapse(const Duration(milliseconds: 200));
      final stops = voice.stops;
      c.leave();
      expect(voice.stops, stops + 1);
      async.elapse(const Duration(seconds: 5));
      c.dispose();
    });
    expect(errors, isEmpty);
    expect(voice.keys, isNot(contains(level.outro)));
    expect(won, [3]);
  });

  group('new reward and Repeat, with the real voice rules', () {
    const news = 'uhu.rewards.new.sticker';
    final level = _load('threats_j1') as CountThreatsLevel;

    /// Wins, taps Repeat after [repeatAt] ms, and has the reward ready after
    /// [newsAt] ms. Returns the lines that were started.
    List<String> run({required List<int> repeatAt, required int newsAt}) {
      final started = <String>[];
      final errors = _guarded((async) {
        final start = DateTime(2026);
        final service = DefaultVoiceService(
          lines: Future.value(_realLines),
          language: () => 'en',
          audio: _NoBackend(),
          tts: _NoBackend(),
          bundledAssets: () async => const {},
          sfx: FakeSfx(),
          session: AudioSessionCoordinator(_NoSession()),
          simulateNoVoice: () => true,
          now: () => start.add(async.elapsed),
        );
        late final MinigameController c;
        c = MinigameController(
          level: level,
          mode: AgeMode.junior,
          voice: service,
          sfx: FakeSfx(),
          haptics: FakeHaptics(),
          onWon: (_) => c.rewardLines = Future.delayed(
            Duration(milliseconds: newsAt),
            () => const [news],
          ),
        );
        startAndPlay(async, c);
        async.elapse(const Duration(seconds: 30));
        service.lineChanges.listen((line) {
          if (line != null) started.add(line.key);
        });
        unawaited(c.onCount(level.answer));
        for (final ms in repeatAt) {
          Timer(Duration(milliseconds: ms), () => unawaited(c.repeat()));
        }
        async.elapse(const Duration(seconds: 60));
        c.dispose();
      });
      expect(errors, isEmpty);
      return started;
    }

    test('no Repeat: praise, outro, reward', () {
      expect(run(repeatAt: [], newsAt: 10), [
        level.voice.success,
        level.outro,
        news,
      ]);
    });

    test('Repeat during the praise: one outro, the reward once', () {
      for (final newsAt in [10, 300, 5000, 20000]) {
        expect(run(repeatAt: [100], newsAt: newsAt), [
          level.voice.success,
          level.outro,
          news,
        ], reason: 'news after $newsAt ms');
      }
    });

    test('a late reward never cuts off Repeat', () {
      // Any moment, also right after a line has begun or ended.
      for (var at = 0; at < 12000; at += 250) {
        final started = run(repeatAt: [at], newsAt: 4000);
        expect(started.last, news, reason: 'Repeat at $at ms');
        final outros = started.where((k) => k == level.outro).length;
        expect(outros, inInclusiveRange(1, 2), reason: 'Repeat at $at ms');
      }
    });
  });
}
