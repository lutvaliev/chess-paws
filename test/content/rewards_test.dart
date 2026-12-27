import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/data/content/reward_parser.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/minigame_solver.dart';

const _dir = 'assets/content';

String _read(String path) => File('$_dir/$path').readAsStringSync();

Map<String, MinigameLevel> _levelsIn(String folder) => {
  for (final f in Directory('$_dir/$folder').listSync().whereType<File>())
    if (f.path.endsWith('.json'))
      f.uri.pathSegments.last.replaceAll('.json', ''): parseMinigameLevel(
        f.readAsStringSync(),
        source: f.uri.pathSegments.last,
      ),
};

/// The shipped rewards and daily quests against every rule of
/// docs/content/REWARDS_SCHEMA.md §4.
void main() {
  final rewards = parseRewards(_read('rewards.json'));
  final problems = <String>[];
  final quests = parseDailyEntries(_read('daily.json'), problems: problems);
  final levels = _levelsIn('daily');
  final chapters = parseChapters(_read('chapters.json'));
  final games = parseMinigameCatalog(_read('minigames.json'));
  final voice = VoiceLines.parse(_read('voice_lines.json'));

  test('a mini-game sticker needs every level of its game', () {
    for (final g in games.games) {
      expect(GamePicture.gameIds, contains(g.id));
      final rule =
          rewards.stickers.singleWhere((s) => s.id == 'game_${g.id}').rule
              as CompletedRule;
      for (final mode in g.ageModes) {
        expect(rule.lists[mode], g.levelsFor(mode), reason: g.id);
      }
    }
  });

  test('a chapter sticker needs every lesson of its chapter', () {
    for (final c in chapters.chapters) {
      final rule =
          rewards.stickers.singleWhere((s) => s.id == 'chapter_${c.id}').rule
              as CompletedRule;
      for (final mode in c.ageModes) {
        expect(rule.lists[mode], c.lessonsFor(mode), reason: c.id);
      }
    }
  });

  /// Every result a child can store in [mode]. Opponents are junior only.
  Set<String> resultIds(AgeMode mode) => {
    ...chapters.lessonSequence(mode),
    for (final g in games.gamesFor(mode)) ...g.levelsFor(mode),
    if (mode == AgeMode.junior)
      for (final o in ForestOpponent.values) o.progressId,
  };

  /// All of [mode] done with three stars, and [daily] quests.
  RewardProgress everythingIn(AgeMode mode, {int daily = 0}) => RewardProgress(
    results: {
      for (final id in resultIds(mode))
        id: LessonProgress(
          lessonId: id,
          bestStars: 3,
          completedAt: DateTime(2026),
          attempts: 1,
        ),
    },
    dailyCompleted: daily,
  );

  /// Quests can be completed on any number of days, so any count is
  /// reachable as long as the mode has quests without requirements.
  bool reachable(RewardRule rule, AgeMode mode) => isEarned(
    rule,
    everythingIn(mode, daily: rule is DailyRule ? rule.count : 0),
  );

  group('rewards.json', () {
    test('1. ids are unique and every entry is valid', () {
      expect(rewards.problems, isEmpty);
      expect(rewards.stickers, isNotEmpty);
      expect(rewards.costumes, isNotEmpty);
      expect(rewards.themes, isNotEmpty);
    });

    test('1. every art id is known', () {
      final known = {
        StickerArtKind.animal: ForestAnimal.values.map((a) => a.name).toSet(),
        StickerArtKind.opponent: {
          for (final o in ForestOpponent.values) o.name,
        },
        StickerArtKind.chapter: {for (final c in chapters.chapters) c.id},
        StickerArtKind.minigame: {for (final g in games.games) g.id},
        StickerArtKind.leaf: {for (var i = 1; i <= 12; i++) 'leaf_$i'},
      };
      for (final s in rewards.stickers) {
        expect(known[s.art.kind], contains(s.art.id), reason: s.id);
      }
    });

    test('2. lists cover exactly the age modes of the sticker', () {
      for (final s in rewards.stickers) {
        if (s.rule case CompletedRule(:final lists)) {
          expect(lists.keys.toSet(), s.ageModes, reason: s.id);
        }
      }
    });

    test('3. every id in a list exists in that age mode', () {
      for (final r in rewards.all) {
        if (r.rule case CompletedRule(:final lists)) {
          for (final MapEntry(key: mode, value: ids) in lists.entries) {
            expect(resultIds(mode), containsAll(ids), reason: r.key);
          }
        }
      }
    });

    test('4. star counts are within the maximum of both age modes', () {
      for (final r in rewards.all) {
        if (r.rule case StarsRule(:final count)) {
          for (final mode in AgeMode.values) {
            expect(
              count,
              lessThanOrEqualTo(everythingIn(mode).stars),
              reason: '${r.key} ${mode.name}',
            );
          }
        }
      }
    });

    // "No consecutive days" needs no check: no rule type can express it.
    test('5. only the default theme is owned from the start', () {
      expect(
        [
          for (final r in rewards.all)
            if (r.rule is AlwaysRule) r.key,
        ],
        ['theme:$kDefaultBoardTheme'],
      );
    });

    test('every sticker can be earned in each age mode it lists', () {
      for (final s in rewards.stickers) {
        for (final mode in s.ageModes) {
          expect(reachable(s.rule, mode), isTrue, reason: '${s.id} $mode');
        }
      }
    });

    test('every costume and theme can be earned in both age modes', () {
      for (final r in [...rewards.costumes, ...rewards.themes]) {
        for (final mode in AgeMode.values) {
          expect(reachable(r.rule, mode), isTrue, reason: '${r.key} $mode');
        }
      }
    });
  });

  group('daily.json', () {
    test('1. every level is listed once and has a file, and back', () {
      expect(problems, isEmpty);
      expect(quests.map((q) => q.levelId).toSet(), levels.keys.toSet());
      for (final MapEntry(key: id, value: level) in levels.entries) {
        expect(level.id, id);
        expect(level.gameId, DailyContentRepository.gameId, reason: id);
      }
    });

    test('2. age modes match, requirements are lessons of the mode', () {
      for (final q in quests) {
        expect(levels[q.levelId]!.ageModes, q.ageModes, reason: q.levelId);
        for (final mode in q.ageModes) {
          expect(
            chapters.lessonSequence(mode),
            containsAll(q.requires),
            reason: q.levelId,
          );
        }
      }
    });

    test('3. at least 14 quests per mode, 4 without requirements', () {
      for (final mode in AgeMode.values) {
        final own = quests.where((q) => q.ageModes.contains(mode));
        expect(own.length, greaterThanOrEqualTo(14), reason: mode.name);
        expect(
          own.where((q) => q.requires.isEmpty).length,
          greaterThanOrEqualTo(4),
          reason: mode.name,
        );
      }
    });

    for (final MapEntry(key: id, value: level) in levels.entries) {
      test('4. $id is solvable via authored solution', () {
        expectSolvable(level);
      });
    }

    test('4. no position is used by another level', () {
      final users = <String, List<String>>{};
      for (final l in [...levels.values, ..._levelsIn('minigames').values]) {
        users.putIfAbsent(l.position.toFen(), () => []).add(l.id);
      }
      expect(
        users.values.where(
          (ids) => ids.length > 1 && ids.any(levels.containsKey),
        ),
        isEmpty,
      );
    });

    test('5. toddlers: boards up to 5×5, no counting, no mates', () {
      for (final l in levels.values.where((l) => l.isToddler)) {
        expect(l.position.size.files, lessThanOrEqualTo(5), reason: l.id);
        expect(l.position.size.ranks, lessThanOrEqualTo(5), reason: l.id);
        expect(
          l.type,
          isNot(
            anyOf(
              MinigameType.countThreats,
              MinigameType.mateInOne,
              MinigameType.mateInTwo,
            ),
          ),
          reason: l.id,
        );
      }
    });

    test('6. mate in one has exactly one mating move', () {
      for (final l in levels.values.whereType<MateInOneLevel>()) {
        final mates = [
          for (final m in l.position.legalMoves)
            if (l.position.play(m).isCheckmate) m.uci,
        ];
        expect(mates, l.solution, reason: l.id);
      }
    });

    test('6. par is the shortest solution', () {
      for (final l in levels.values) {
        switch (l) {
          case CollectCarrotsLevel():
            expect(l.solutionMoves, hasLength(l.par), reason: l.id);
            expect(_shortest(l), l.par, reason: l.id);
          case HideLionLevel():
            expect(l.par, 1, reason: l.id);
          case BunnyBattleLevel() ||
              WhereCanGoLevel() ||
              CountThreatsLevel() ||
              MateInOneLevel() ||
              MateInTwoLevel():
            break;
        }
      }
    });

    test('7. collect carrots: no move leaves a carrot out of reach', () {
      for (final l in levels.values.whereType<CollectCarrotsLevel>()) {
        expect(_deadEnds(l), isEmpty, reason: l.id);
      }
    });

    test('7. toddlers: a carrot is one move away at every step', () {
      for (final l in levels.values.whereType<CollectCarrotsLevel>().where(
        (l) => l.isToddler,
      )) {
        var state = _CarrotState(l.position, l.carrots, l.movable);
        for (final move in l.solutionMoves) {
          expect(
            _steps(
              l,
              state,
            ).any((s) => s.$2.carrots.length < state.carrots.length),
            isTrue,
            reason: '${l.id} before ${move.uci}',
          );
          state = _steps(l, state).firstWhere((s) => s.$1.uci == move.uci).$2;
        }
      }
    });
  });

  test('every voice key exists in az, ru and en', () {
    final keys = {
      for (final r in rewards.all) ...r.voiceKeys,
      for (final l in levels.values) ...l.voiceKeys,
    };
    final missing = [
      for (final key in keys)
        for (final lang in ['az', 'ru', 'en'])
          if (voice.text(key, lang) == null) '$key ($lang)',
    ];
    expect(missing, isEmpty);
  });
}

/// Fewest moves that collect every carrot, looking no deeper than the par;
/// `null` if there is no such line.
int? _shortest(CollectCarrotsLevel level) {
  String key(Position p, Set<Square> carrots, Set<Square>? movable) {
    String names(Set<Square> s) =>
        (s.map((q) => q.name).toList()..sort()).join();
    return '${p.toFen().split(' ').first} ${names(carrots)} '
        '${movable == null ? '' : names(movable)}';
  }

  var frontier = [(level.position, level.carrots, level.movable)];
  final seen = {key(level.position, level.carrots, level.movable)};
  for (var depth = 1; depth <= level.par; depth++) {
    final next = <(Position, Set<Square>, Set<Square>?)>[];
    for (final (position, carrots, movable) in frontier) {
      for (final move in position.legalMoves) {
        if (movable != null && !movable.contains(move.from)) continue;
        if (!level.allowCaptures && position.pieceAt(move.to) != null) continue;
        final left = {...carrots}..remove(move.to);
        if (left.isEmpty) return depth;
        final after = position.playKeepingTurn(move);
        final moved = movable == null
            ? null
            : ({...movable}
                ..remove(move.from)
                ..add(move.to));
        if (seen.add(key(after, left, moved))) next.add((after, left, moved));
      }
    }
    frontier = next;
  }
  return null;
}

/// What a collect carrots board looks like between moves.
final class _CarrotState {
  _CarrotState(this.position, this.carrots, this.movable);

  final Position position;
  final Set<Square> carrots;
  final Set<Square>? movable;

  String get key {
    String names(Set<Square> s) =>
        (s.map((q) => q.name).toList()..sort()).join();
    return '${position.toFen().split(' ').first} ${names(carrots)} '
        '${movable == null ? '' : names(movable!)}';
  }
}

/// Every move the child may make from [state], with the state it leads to.
List<(Move, _CarrotState)> _steps(
  CollectCarrotsLevel level,
  _CarrotState state,
) => [
  for (final move in state.position.legalMoves)
    if ((state.movable?.contains(move.from) ?? true) &&
        (level.allowCaptures || state.position.pieceAt(move.to) == null))
      (
        move,
        _CarrotState(
          state.position.playKeepingTurn(move),
          {...state.carrots}..remove(move.to),
          state.movable == null
              ? null
              : ({...state.movable!}
                  ..remove(move.from)
                  ..add(move.to)),
        ),
      ),
];

/// States the child can reach from which the remaining carrots can no longer
/// all be collected; the level has no reset button, so this must be empty.
List<String> _deadEnds(CollectCarrotsLevel level) {
  final start = _CarrotState(level.position, level.carrots, level.movable);
  final next = <String, List<String>>{};
  final finished = <String>{};
  final queue = [start];
  next[start.key] = [];
  while (queue.isNotEmpty) {
    final state = queue.removeLast();
    for (final (_, after) in _steps(level, state)) {
      if (after.carrots.isEmpty) {
        finished.add(state.key);
        continue;
      }
      next[state.key]!.add(after.key);
      if (!next.containsKey(after.key)) {
        next[after.key] = [];
        queue.add(after);
      }
    }
    expect(next.length, lessThan(200000), reason: level.id);
  }
  var grew = true;
  while (grew) {
    grew = false;
    for (final MapEntry(:key, :value) in next.entries) {
      if (!finished.contains(key) && value.any(finished.contains)) {
        grew = finished.add(key) || grew;
      }
    }
  }
  return [
    for (final key in next.keys)
      if (!finished.contains(key)) key,
  ];
}
