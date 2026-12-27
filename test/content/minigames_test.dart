import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/minigame_solver.dart';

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
        expectSolvable(level);
      });
    }
  });

  group('mate puzzles', () {
    test('mate in one: exactly one mating move', () {
      for (final l in levels.values.whereType<MateInOneLevel>()) {
        final mates = l.position.matingMoves(within: 1);
        expect([for (final m in mates) m.uci], l.solution, reason: l.id);
      }
    });

    test('mate in two: no faster mate and exactly one first move', () {
      final puzzles = levels.values.whereType<MateInTwoLevel>();
      expect(puzzles, hasLength(6));
      for (final l in puzzles) {
        expect(l.position.matingMoves(within: 1), isEmpty, reason: l.id);
        expect(
          l.position.matingMoves(within: 2),
          [l.solutionMoves.first],
          reason: l.id,
        );
      }
    });

    test('mate in two: one mating move after every reply', () {
      for (final l in levels.values.whereType<MateInTwoLevel>()) {
        final after = l.position.play(l.solutionMoves.first);
        for (final reply in after.legalMoves) {
          expect(
            after.play(reply).matingMoves(within: 1),
            hasLength(1),
            reason: '${l.id} ${reply.uci}',
          );
        }
      }
    });

    test('the parser turns down a broken mate in two', () {
      final json =
          jsonDecode(
                File(
                  '$_contentDir/minigames/mate2_j2.json',
                ).readAsStringSync(),
              )
              as Map<String, Object?>;
      void rejects(Map<String, Object?> change) => expect(
        () => parseMinigameLevel(
          jsonEncode({...json, ...change}),
          source: 'broken.json',
        ),
        throwsA(isA<ContentException>()),
        reason: '$change',
      );
      rejects({
        'solution': ['e2e8'],
      });
      rejects({
        'solution': ['e2e7', 'e1e8'],
      });
      rejects({
        'solution': ['e2e8', 'e1e7'],
      });
      rejects({'opponentScript': <String>[]});
      rejects({
        'opponentScript': ['g8f8'],
      });
      rejects({
        'ageModes': ['toddler'],
      });
      rejects({'finish': null});
    });

    test('no position is used twice', () {
      final seen = <String>{};
      for (final l in levels.values) {
        if (l is! MateInOneLevel && l is! MateInTwoLevel) continue;
        expect(seen.add(l.position.toFen()), isTrue, reason: l.id);
      }
    });
  });

  test('toddler boards stay within 5×5', () {
    for (final level in levels.values) {
      if (!level.ageModes.contains(AgeMode.toddler)) continue;
      expect(level.position.size.files, lessThanOrEqualTo(5));
      expect(level.position.size.ranks, lessThanOrEqualTo(5));
    }
  });
}
