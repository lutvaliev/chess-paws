/// Typed mini-game content (docs/content/MINIGAME_SCHEMA.md, schema v1).
library;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';

export 'package:chess_paws/data/content/content_models.dart'
    show ContentTier, StarThresholds, TaskVoice;

/// Mini-game engine kinds (MINIGAME_SCHEMA §2).
enum MinigameType {
  collectCarrots,
  hideLion,
  bunnyBattle,
  whereCanGo,
  countThreats,
  mateInOne,
  mateInTwo
  ;

  /// Whether the child moves pieces (vs taps / picks a number).
  bool get isMoveGame =>
      this == collectCarrots ||
      this == hideLion ||
      this == bunnyBattle ||
      this == mateInOne ||
      this == mateInTwo;

  /// Whether the board is in tap mode.
  bool get isTapGame => this == whereCanGo;

  /// Number-picker interaction.
  bool get isCountGame => this == countThreats;
}

/// One game in the hub catalog.
final class MinigameInfo {
  const MinigameInfo({
    required this.id,
    required this.type,
    required this.ageModes,
    required this.tier,
    required this.titleVoiceKey,
    required this.icon,
    required this.levels,
  });

  final String id;
  final MinigameType type;
  final Set<AgeMode> ageModes;
  final ContentTier tier;
  final String titleVoiceKey;
  final String icon;

  /// Ordered level ids per age mode.
  final Map<AgeMode, List<String>> levels;

  List<String> levelsFor(AgeMode mode) => levels[mode] ?? const [];
}

/// `minigames.json`.
final class MinigameCatalog {
  MinigameCatalog(List<MinigameInfo> games)
    : games = List<MinigameInfo>.unmodifiable(games);

  final List<MinigameInfo> games;

  List<MinigameInfo> gamesFor(AgeMode mode) => [
    for (final g in games)
      if (g.ageModes.contains(mode)) g,
  ];

  MinigameInfo? game(String id) {
    for (final g in games) {
      if (g.id == id) return g;
    }
    return null;
  }

  MinigameInfo? gameOfLevel(String levelId, AgeMode mode) {
    for (final g in gamesFor(mode)) {
      if (g.levelsFor(mode).contains(levelId)) return g;
    }
    return null;
  }
}

/// Common fields of every level.
sealed class MinigameLevel {
  const MinigameLevel({
    required this.id,
    required this.gameId,
    required this.ageModes,
    required this.titleVoiceKey,
    required this.intro,
    required this.position,
    required this.voice,
    required this.stars,
    required this.outro,
    required this.solution,
  });

  final String id;
  final String gameId;
  final Set<AgeMode> ageModes;
  final String titleVoiceKey;
  final List<String> intro;
  final Position position;
  final TaskVoice voice;
  final StarThresholds stars;
  final String outro;

  /// Authored answer for the solvability test (UCI, squares, or a number).
  final List<String> solution;

  MinigameType get type;

  bool get isToddler => ageModes.contains(AgeMode.toddler);

  Set<String> get voiceKeys => {
    titleVoiceKey,
    ...intro,
    outro,
    ...voice.keys,
  };
}

final class CollectCarrotsLevel extends MinigameLevel {
  const CollectCarrotsLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.carrots,
    required this.par,
    required this.solutionMoves,
    this.movable,
    this.allowCaptures = true,
  });

  final Set<Square> carrots;
  final int par;
  final List<Move> solutionMoves;
  final Set<Square>? movable;
  final bool allowCaptures;

  @override
  MinigameType get type => MinigameType.collectCarrots;
}

final class HideLionLevel extends MinigameLevel {
  const HideLionLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.piece,
    required this.par,
    required this.solutionMoves,
  });

  final Square piece;
  final int par;
  final List<Move> solutionMoves;

  @override
  MinigameType get type => MinigameType.hideLion;
}

final class BunnyBattleLevel extends MinigameLevel {
  const BunnyBattleLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.childSide,
    required this.solutionMoves,
    required this.opponentScript,
  });

  final Side childSide;
  final List<Move> solutionMoves;

  /// Fixed opponent replies for the solvability test (interleaved after
  /// each child move except the last if the child promotes first).
  final List<Move> opponentScript;

  @override
  MinigameType get type => MinigameType.bunnyBattle;
}

final class WhereCanGoLevel extends MinigameLevel {
  const WhereCanGoLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.piece,
  });

  final Square piece;

  @override
  MinigameType get type => MinigameType.whereCanGo;
}

final class CountThreatsLevel extends MinigameLevel {
  const CountThreatsLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.target,
    required this.by,
    required this.answer,
  });

  final Square target;
  final Side by;
  final int answer;

  @override
  MinigameType get type => MinigameType.countThreats;
}

final class MateInOneLevel extends MinigameLevel {
  const MateInOneLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.solutionMoves,
    this.alternativeSolutions = const [],
  });

  final List<Move> solutionMoves;
  final List<List<Move>> alternativeSolutions;

  @override
  MinigameType get type => MinigameType.mateInOne;
}

final class MateInTwoLevel extends MinigameLevel {
  const MateInTwoLevel({
    required super.id,
    required super.gameId,
    required super.ageModes,
    required super.titleVoiceKey,
    required super.intro,
    required super.position,
    required super.voice,
    required super.stars,
    required super.outro,
    required super.solution,
    required this.finish,
    required this.solutionMoves,
    required this.reply,
  });

  /// Uhu's lines for the second move; [voice] is for the first one.
  final TaskVoice finish;

  /// The first move and the mating move after [reply].
  final List<Move> solutionMoves;

  /// The opponent's answer to the authored first move.
  final Move reply;

  @override
  MinigameType get type => MinigameType.mateInTwo;

  @override
  Set<String> get voiceKeys => {...super.voiceKeys, ...finish.keys};
}
