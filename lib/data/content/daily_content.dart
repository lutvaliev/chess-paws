/// Daily quest content (`assets/content/daily.json` + level files, D-026).
library;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/json_fields.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One line of `daily.json`.
final class DailyEntry {
  const DailyEntry({
    required this.levelId,
    required this.ageModes,
    this.requires = const {},
  });

  final String levelId;
  final Set<AgeMode> ageModes;

  /// Lessons the child must have completed; may be empty.
  final Set<String> requires;
}

/// Parses `daily.json`. Broken or duplicate entries are skipped and added to
/// [problems]; a [ContentException] is thrown only when the file as a whole
/// is unusable.
List<DailyEntry> parseDailyEntries(
  String json, {
  required List<String> problems,
  String source = 'daily.json',
}) {
  final root = JsonFields.root(json, source)..schemaVersion();
  final entries = <DailyEntry>[];
  final ids = <String>{};
  for (final item in root.list('quests')) {
    try {
      final q = item.obj('');
      final entry = DailyEntry(
        levelId: q.id('levelId'),
        ageModes: q.ageModes('ageModes'),
        requires: Set.unmodifiable({
          for (final v in q.list('requires')) v.string(''),
        }),
      );
      if (!ids.add(entry.levelId)) {
        q.fail('levelId', 'duplicate level "${entry.levelId}"');
      }
      entries.add(entry);
    } on ContentException catch (e) {
      problems.add(e.toString());
    }
  }
  return entries;
}

/// Loaded daily quests: only entries whose level can be played.
@immutable
class DailyContent {
  const DailyContent({
    this.entries = const [],
    this.levels = const {},
    this.problems = const [],
  });

  /// In file order; each has a level in [levels].
  final List<DailyEntry> entries;
  final Map<String, MinigameLevel> levels;
  final List<String> problems;

  /// The level if it exists and is meant for [mode].
  MinigameLevel? levelFor(String levelId, AgeMode mode) =>
      entries.any((e) => e.levelId == levelId && e.ageModes.contains(mode))
      ? levels[levelId]
      : null;
}

/// Loads `assets/content/daily.json` and its level files.
class DailyContentRepository {
  DailyContentRepository(this._bundle, {void Function(String)? warn})
    : _warn = warn ?? debugPrint;

  final AssetBundle _bundle;
  final void Function(String message) _warn;

  /// `gameId` of every daily level.
  static const gameId = 'daily';

  static const catalogKey = 'assets/content/daily.json';

  static String levelKey(String id) => 'assets/content/daily/$id.json';

  /// Never throws: an unreadable catalog gives no quests.
  Future<DailyContent> load() async {
    final problems = <String>[];
    final entries = <DailyEntry>[];
    final levels = <String, MinigameLevel>{};
    try {
      final listed = parseDailyEntries(
        await _bundle.loadString(catalogKey, cache: false),
        problems: problems,
      );
      for (final entry in listed) {
        try {
          levels[entry.levelId] = await _loadLevel(entry);
          entries.add(entry);
        } on Object catch (e) {
          problems.add('${entry.levelId}: $e');
        }
      }
    } on Object catch (e) {
      problems.add('$e');
    }
    for (final problem in problems) {
      _warn('Content: daily quest skipped: $problem');
    }
    return DailyContent(
      entries: List.unmodifiable(entries),
      levels: Map.unmodifiable(levels),
      problems: List.unmodifiable(problems),
    );
  }

  Future<MinigameLevel> _loadLevel(DailyEntry entry) async {
    final source = '${entry.levelId}.json';
    final level = parseMinigameLevel(
      await _bundle.loadString(levelKey(entry.levelId), cache: false),
      source: source,
    );
    if (level.id != entry.levelId) {
      throw ContentException(source, 'has id "${level.id}"');
    }
    if (level.gameId != gameId) {
      throw ContentException(source, 'gameId must be "$gameId"');
    }
    if (!level.ageModes.containsAll(entry.ageModes)) {
      throw ContentException(source, 'ageModes differ from daily.json');
    }
    return level;
  }
}

/// All playable daily quests in the app bundle.
final dailyContentProvider = FutureProvider<DailyContent>(
  (ref) => DailyContentRepository(rootBundle).load(),
);
