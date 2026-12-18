import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:flutter_test/flutter_test.dart';

const _contentDir = 'assets/content';

void main() {
  final catalog = parseMinigameCatalog(
    File('$_contentDir/minigames.json').readAsStringSync(),
  );
  final voice = VoiceLines.parse(
    File('$_contentDir/voice_lines.json').readAsStringSync(),
  );
  final files =
      Directory('$_contentDir/minigames')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final levels = <String, MinigameLevel>{};
  final parseErrors = <String, String>{};
  for (final f in files) {
    final name = f.uri.pathSegments.last;
    try {
      levels[name.replaceAll('.json', '')] = parseMinigameLevel(
        f.readAsStringSync(),
        source: name,
      );
    } on ContentException catch (e) {
      parseErrors[name] = e.toString();
    }
  }

  test('minigame content exists', () {
    expect(catalog.games, isNotEmpty);
    expect(files, hasLength(greaterThanOrEqualTo(18)));
  });

  test('every minigame level parses', () {
    expect(parseErrors, isEmpty);
  });

  group('minigames.json', () {
    test('every listed level file exists and is referenced once', () {
      final seen = <String>{};
      for (final g in catalog.games) {
        for (final mode in g.ageModes) {
          for (final id in g.levelsFor(mode)) {
            expect(
              File('$_contentDir/minigames/$id.json').existsSync(),
              isTrue,
              reason: 'game ${g.id} lists missing level $id',
            );
            expect(seen.add('$mode:$id'), isTrue, reason: 'duplicate $id');
          }
        }
      }
    });

    test('every level is listed in the catalog', () {
      for (final MapEntry(key: id, value: level) in levels.entries) {
        for (final mode in level.ageModes) {
          final game = catalog.gameOfLevel(id, mode);
          expect(game, isNotNull, reason: '$id not in catalog for $mode');
          expect(game!.id, level.gameId);
          expect(game.type, level.type);
        }
      }
    });

    test('each game has at least 3 levels per age mode', () {
      for (final g in catalog.games) {
        for (final mode in g.ageModes) {
          expect(g.levelsFor(mode).length, greaterThanOrEqualTo(3));
        }
      }
    });
  });

  test('every minigame voice key exists in voice_lines.json', () {
    final missing = <String>[];
    for (final g in catalog.games) {
      if (!voice.contains(g.titleVoiceKey)) missing.add(g.titleVoiceKey);
    }
    for (final level in levels.values) {
      for (final key in level.voiceKeys) {
        if (!voice.contains(key)) missing.add(key);
      }
    }
    for (final lang in ['en', 'ru', 'az']) {
      for (final key in [
        'uhu.minigame.hub.welcome',
        'uhu.minigame.common.almost',
        'uhu.minigame.common.locked',
      ]) {
        expect(voice.text(key, lang), isNotNull, reason: '$key $lang');
      }
    }
    expect(missing, isEmpty, reason: missing.join(', '));
  });

  group('solvability', () {
    for (final MapEntry(key: id, value: level) in levels.entries) {
      test('$id is solvable via authored solution', () {
        final session = openSession(level)..startPlaying();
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
            expect(last?.won, isTrue, reason: id);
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
            fail('bunny battle $id did not win on the authored line');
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
        }
      });
    }
  });

  test('toddler boards stay within 5×5', () {
    for (final level in levels.values) {
      if (!level.ageModes.contains(AgeMode.toddler)) continue;
      expect(level.position.size.files, lessThanOrEqualTo(5));
      expect(level.position.size.ranks, lessThanOrEqualTo(5));
    }
  });
}
