import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart'
    show ContentLoadException;
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loaded mini-game content.
@immutable
class MinigameContent {
  const MinigameContent({
    required this.catalog,
    required this.levels,
    this.problems = const {},
  });

  final MinigameCatalog catalog;
  final Map<String, MinigameLevel> levels;
  final Map<String, String> problems;

  MinigameLevel? level(String id) => levels[id];

  bool isAvailable(String id) => levels.containsKey(id);
}

/// Loads `assets/content/minigames.json` and level files.
class MinigameRepository {
  MinigameRepository(this._bundle, {void Function(String)? warn})
    : _warn = warn ?? debugPrint;

  final AssetBundle _bundle;
  final void Function(String message) _warn;

  static const catalogKey = 'assets/content/minigames.json';

  static String levelKey(String id) => 'assets/content/minigames/$id.json';

  Future<MinigameContent> load() async {
    final MinigameCatalog catalog;
    try {
      catalog = parseMinigameCatalog(
        await _bundle.loadString(catalogKey, cache: false),
      );
    } on ContentException catch (e) {
      throw ContentLoadException(e.toString());
    } on Object catch (e) {
      throw ContentLoadException('minigames.json could not be read: $e');
    }

    final levels = <String, MinigameLevel>{};
    final problems = <String, String>{};
    for (final game in catalog.games) {
      for (final mode in game.ageModes) {
        for (final id in game.levelsFor(mode)) {
          if (levels.containsKey(id) || problems.containsKey(id)) continue;
          try {
            final text = await _bundle.loadString(levelKey(id), cache: false);
            final level = parseMinigameLevel(text, source: '$id.json');
            if (level.gameId != game.id) {
              problems[id] = '$id gameId ${level.gameId} != catalog ${game.id}';
              continue;
            }
            if (level.type != game.type) {
              problems[id] = '$id type ${level.type} != catalog ${game.type}';
              continue;
            }
            if (!level.ageModes.contains(mode)) {
              problems[id] = '$id is not a ${mode.name} level';
              continue;
            }
            levels[id] = level;
          } on ContentException catch (e) {
            problems[id] = e.toString();
            _warn('Content: minigame level $id unavailable: $e');
          } on Object catch (e) {
            problems[id] = '$id could not be read: $e';
            _warn('Content: minigame level $id unavailable: $e');
          }
        }
      }
    }
    return MinigameContent(
      catalog: catalog,
      levels: Map.unmodifiable(levels),
      problems: Map.unmodifiable(problems),
    );
  }
}

final minigameContentProvider = FutureProvider<MinigameContent>((ref) async {
  final repo = MinigameRepository(rootBundle);
  return repo.load();
});

/// Hub model: games + unlock state for [mode].
@immutable
class MinigameHub {
  const MinigameHub({
    required this.mode,
    required this.games,
  });

  final AgeMode mode;
  final List<MinigameHubGame> games;

  /// Whether [levelId] may be played now: it is listed for [mode], its game
  /// is accessible and the level is not locked.
  bool canPlay(String levelId) {
    for (final game in games) {
      for (final level in game.levels) {
        if (level.id == levelId) {
          return level.status != MinigameLevelStatus.locked;
        }
      }
    }
    return false;
  }
}

@immutable
class MinigameHubGame {
  const MinigameHubGame({
    required this.info,
    required this.levels,
  });

  final MinigameInfo info;
  final List<MinigameHubLevel> levels;
}

enum MinigameLevelStatus { locked, available, completed }

@immutable
class MinigameHubLevel {
  const MinigameHubLevel({
    required this.id,
    required this.status,
    this.bestStars,
    this.level,
  });

  final String id;
  final MinigameLevelStatus status;
  final int? bestStars;
  final MinigameLevel? level;
}

/// Builds hub unlock state from progress (first level free; then sequential).
MinigameHub buildHub({
  required MinigameContent content,
  required AgeMode mode,
  required Map<String, int> bestStarsByLevel,
  required bool Function(ContentTier tier) canAccess,
}) {
  final games = <MinigameHubGame>[];
  for (final info in content.catalog.gamesFor(mode)) {
    if (!canAccess(info.tier)) {
      games.add(
        MinigameHubGame(
          info: info,
          levels: [
            for (final id in info.levelsFor(mode))
              MinigameHubLevel(id: id, status: MinigameLevelStatus.locked),
          ],
        ),
      );
      continue;
    }
    final ids = info.levelsFor(mode);
    final levels = <MinigameHubLevel>[];
    var previousDone = true;
    for (final id in ids) {
      final stars = bestStarsByLevel[id];
      final available = content.isAvailable(id);
      final MinigameLevelStatus status;
      if (!available) {
        status = MinigameLevelStatus.locked;
      } else if (stars != null) {
        status = MinigameLevelStatus.completed;
      } else if (previousDone) {
        status = MinigameLevelStatus.available;
      } else {
        status = MinigameLevelStatus.locked;
      }
      levels.add(
        MinigameHubLevel(
          id: id,
          status: status,
          bestStars: stars,
          level: content.level(id),
        ),
      );
      previousDone = stars != null;
    }
    games.add(MinigameHubGame(info: info, levels: levels));
  }
  return MinigameHub(mode: mode, games: games);
}
