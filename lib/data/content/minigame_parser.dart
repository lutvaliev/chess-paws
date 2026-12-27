/// Strict parsing of mini-game content (docs/content/MINIGAME_SCHEMA.md v1).
library;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart'
    show ContentException;
import 'package:chess_paws/data/content/json_fields.dart';
import 'package:chess_paws/data/content/minigame_models.dart';

export 'package:chess_paws/data/content/content_parser.dart'
    show ContentException, contentSchemaVersion;

/// Parses `minigames.json`.
MinigameCatalog parseMinigameCatalog(
  String json, {
  String source = 'minigames.json',
}) {
  final root = JsonFields.root(json, source)..schemaVersion();
  final list = root.list('games');
  if (list.isEmpty) root.fail('games', 'must not be empty');
  final games = <MinigameInfo>[];
  final ids = <String>{};
  for (final (i, item) in list.indexed) {
    final g = item.obj('games[$i]');
    final id = g.id('id');
    if (!ids.add(id)) g.fail('id', 'duplicate game id "$id"');
    final type = g.enumValue('type', MinigameType.values);
    final modes = g.ageModes('ageModes');
    final levelsObj = g.obj('levels');
    final levels = <AgeMode, List<String>>{};
    for (final mode in modes) {
      final ids = [
        for (final (j, v) in levelsObj.list(mode.name).indexed)
          v.string('levels.${mode.name}[$j]'),
      ];
      if (ids.isEmpty) levelsObj.fail(mode.name, 'must not be empty');
      if (ids.toSet().length != ids.length) {
        levelsObj.fail(mode.name, 'duplicate level id');
      }
      if (ids.length < 3) {
        levelsObj.fail(mode.name, 'needs at least 3 levels');
      }
      levels[mode] = List.unmodifiable(ids);
    }
    games.add(
      MinigameInfo(
        id: id,
        type: type,
        ageModes: modes,
        tier: g.enumValue('tier', ContentTier.values),
        titleVoiceKey: g.voiceKey('titleVoiceKey'),
        icon: g.string('icon'),
        levels: Map.unmodifiable(levels),
      ),
    );
  }
  return MinigameCatalog(games);
}

/// Parses one level file.
MinigameLevel parseMinigameLevel(String json, {required String source}) {
  final l = JsonFields.root(json, source)..schemaVersion();
  final id = l.id('id');
  final gameId = l.id('gameId');
  final type = l.enumValue('type', MinigameType.values);
  final modes = l.ageModes('ageModes');
  if (modes.length != 1) {
    l.fail('ageModes', 'v1 levels list exactly one age mode');
  }
  final toddler = modes.contains(AgeMode.toddler);
  if (toddler &&
      (type == MinigameType.countThreats ||
          type == MinigameType.mateInOne ||
          type == MinigameType.mateInTwo)) {
    l.fail('type', '${type.name} is junior-only');
  }
  final intro = [
    for (final (i, v) in l.list('intro').indexed) v.voiceKey('intro[$i]'),
  ];
  if (intro.isEmpty || intro.length > 3) l.fail('intro', 'needs 1–3 lines');
  final position = _parsePosition(l.obj('position'));
  if (toddler && (position.size.files > 5 || position.size.ranks > 5)) {
    l.fail('position', 'toddler boards are at most 5×5');
  }
  final voice = _parseVoice(l.obj('voice'));
  final starsObj = l.obj('stars');
  final stars = StarThresholds(
    threeMaxHintPoints: starsObj.integer('threeMaxHintPoints', min: 0),
    twoMaxHintPoints: starsObj.integer('twoMaxHintPoints', min: 0),
  );
  if (stars.twoMaxHintPoints < stars.threeMaxHintPoints) {
    starsObj.fail('twoMaxHintPoints', 'must be ≥ threeMaxHintPoints');
  }
  final outro = l.voiceKey('outro');
  final solution = [
    for (final (i, v) in l.list('solution').indexed) v.string('solution[$i]'),
  ];
  if (solution.isEmpty) l.fail('solution', 'must not be empty');

  return switch (type) {
    MinigameType.collectCarrots => _collect(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.hideLion => _hideLion(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.bunnyBattle => _bunny(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.whereCanGo => _whereCanGo(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.countThreats => _countThreats(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.mateInOne => _mateInOne(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
    MinigameType.mateInTwo => _mateInTwo(
      l,
      id: id,
      gameId: gameId,
      modes: modes,
      intro: intro,
      position: position,
      voice: voice,
      stars: stars,
      outro: outro,
      solution: solution,
    ),
  };
}

CollectCarrotsLevel _collect(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  final carrots = {
    for (final (i, v) in l.list('carrots').indexed)
      v.square('carrots[$i]', position.size),
  };
  if (carrots.isEmpty) l.fail('carrots', 'must not be empty');
  final par = l.integer('par', min: 1);
  final allowCaptures = !l.has('allowCaptures') || l.boolean('allowCaptures');
  Set<Square>? movable;
  if (l.has('board')) {
    final board = l.obj('board');
    if (board.has('movable')) {
      movable = {
        for (final (i, v) in board.list('movable').indexed)
          v.square('board.movable[$i]', position.size),
      };
    }
  }
  final moves = _parseMoves(solution, position, 'solution');
  return CollectCarrotsLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    carrots: Set.unmodifiable(carrots),
    par: par,
    solutionMoves: moves,
    movable: movable == null ? null : Set.unmodifiable(movable),
    allowCaptures: allowCaptures,
  );
}

HideLionLevel _hideLion(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  final piece = l.field('piece').square('piece', position.size);
  final king = position.pieceAt(piece);
  if (king == null || king.type != PieceType.king) {
    l.fail('piece', 'must be a lion (king)');
  } else if (king.side != position.sideToMove) {
    l.fail('piece', 'must belong to the side to move');
  }
  if (!position.isCheck) {
    l.fail('position', 'the lion must start in check');
  }
  final par = l.integer('par', min: 1);
  final moves = _parseMoves(solution, position, 'solution');
  if (moves.length != 1) {
    l.fail('solution', 'hideLion needs exactly one UCI');
  }
  return HideLionLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    piece: piece,
    par: par,
    solutionMoves: moves,
  );
}

BunnyBattleLevel _bunny(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  for (final entry in position.pieces.entries) {
    if (entry.value.type != PieceType.pawn) {
      l.fail('position', 'bunnyBattle allows pawns only (${entry.key.name})');
    }
  }
  final childSide = l.has('childSide')
      ? l.enumValue('childSide', Side.values)
      : Side.white;
  if (position.sideToMove != childSide) {
    l.fail('position', 'sideToMove must be the child side');
  }
  final script = l.has('opponentScript')
      ? [
          for (final (i, v) in l.list('opponentScript').indexed)
            v.string('opponentScript[$i]'),
        ]
      : const <String>[];
  final childMoves = _parseUciList(solution, 'solution');
  final oppMoves = _parseUciList(script, 'opponentScript');
  return BunnyBattleLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    childSide: childSide,
    solutionMoves: childMoves,
    opponentScript: oppMoves,
  );
}

WhereCanGoLevel _whereCanGo(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  final piece = l.field('piece').square('piece', position.size);
  if (position.pieceAt(piece) == null) {
    l.fail('piece', 'empty square');
  }
  final expected = {
    for (final s in position.reachableSquares(piece)) s.name,
  };
  final authored = {...solution};
  if (authored.length != expected.length || !authored.containsAll(expected)) {
    l.fail(
      'solution',
      'must list reachable squares $expected, got $authored',
    );
  }
  return WhereCanGoLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    piece: piece,
  );
}

CountThreatsLevel _countThreats(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  final target = l.field('target').square('target', position.size);
  final by = l.enumValue('by', Side.values);
  // The count pad offers 0 to 8.
  final answer = l.integer('answer', min: 0, max: 8);
  final truth = position.attackersOf(target, by).length;
  if (answer != truth) {
    l.fail('answer', 'attackersOf = $truth, authored $answer');
  }
  if (solution.length != 1 || solution.first != '$answer') {
    l.fail('solution', 'must be ["$answer"]');
  }
  return CountThreatsLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    target: target,
    by: by,
    answer: answer,
  );
}

MateInOneLevel _mateInOne(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  if (solution.length != 1) {
    l.fail('solution', 'mateInOne needs exactly one UCI (the mating move)');
  }
  final move = Move.fromUci(solution.first);
  if (!position.isLegal(move)) {
    l.fail('solution', '${solution.first} is illegal');
  }
  final after = position.play(move);
  if (!after.isCheckmate) {
    l.fail('solution', '${solution.first} does not mate');
  }
  final alts = <List<Move>>[];
  if (l.has('alternativeSolutions')) {
    for (final (i, line) in l.list('alternativeSolutions').indexed) {
      final ucis = [
        for (final (j, v) in line.list('alternativeSolutions[$i]').indexed)
          v.string('alternativeSolutions[$i][$j]'),
      ];
      if (ucis.length != 1) {
        l.fail('alternativeSolutions[$i]', 'needs exactly one UCI');
      }
      final m = Move.fromUci(ucis.first);
      if (!position.isLegal(m) || !position.play(m).isCheckmate) {
        l.fail('alternativeSolutions[$i]', '${ucis.first} does not mate');
      }
      alts.add([m]);
    }
  }
  return MateInOneLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    solutionMoves: [move],
    alternativeSolutions: List.unmodifiable(alts),
  );
}

MateInTwoLevel _mateInTwo(
  JsonFields l, {
  required String id,
  required String gameId,
  required Set<AgeMode> modes,
  required List<String> intro,
  required Position position,
  required TaskVoice voice,
  required StarThresholds stars,
  required String outro,
  required List<String> solution,
}) {
  if (solution.length != 2) {
    l.fail('solution', 'mateInTwo needs exactly two UCI moves');
  }
  final script = [
    for (final (i, v) in l.list('opponentScript').indexed)
      v.string('opponentScript[$i]'),
  ];
  if (script.length != 1) {
    l.fail('opponentScript', 'mateInTwo needs exactly one UCI reply');
  }
  final moves = _parseUciList(solution, 'solution');
  final reply = _parseUciList(script, 'opponentScript').single;
  if (!position.isLegal(moves.first)) {
    l.fail('solution', '${solution.first} is illegal');
  }
  if (!position.forcesMate(moves.first, within: 2)) {
    l.fail('solution', '${solution.first} does not force mate in two');
  }
  final afterFirst = position.play(moves.first);
  if (!afterFirst.isLegal(reply)) {
    l.fail('opponentScript', '${script.single} is illegal');
  }
  final afterReply = afterFirst.play(reply);
  if (!afterReply.isLegal(moves.last) ||
      !afterReply.play(moves.last).isCheckmate) {
    l.fail('solution', '${solution.last} does not mate');
  }
  return MateInTwoLevel(
    id: id,
    gameId: gameId,
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    intro: intro,
    position: position,
    voice: voice,
    stars: stars,
    outro: outro,
    solution: solution,
    finish: _parseVoice(l.obj('finish')),
    solutionMoves: moves,
    reply: reply,
  );
}

List<Move> _parseMoves(List<String> ucis, Position start, String path) {
  final moves = <Move>[];
  var pos = start;
  for (final (i, uci) in ucis.indexed) {
    final move = Move.fromUci(uci);
    if (!pos.isLegal(move)) {
      throw ContentException(
        path,
        '$path[$i] "$uci" is illegal in the authored line',
      );
    }
    moves.add(move);
    pos = pos.playKeepingTurn(move);
  }
  return List.unmodifiable(moves);
}

List<Move> _parseUciList(List<String> ucis, String path) {
  try {
    return List.unmodifiable([for (final u in ucis) Move.fromUci(u)]);
  } on FormatException catch (e) {
    throw ContentException(path, e.message);
  }
}

Position _parsePosition(JsonFields p) {
  final placement = p.string('placement');
  final side = p.has('sideToMove')
      ? (p.string('sideToMove') == 'black' ? 'b' : 'w')
      : 'w';
  final castling = p.has('castling') ? p.string('castling') : '-';
  final ep = p.has('enPassant') ? p.string('enPassant') : '-';
  final fen = '$placement $side $castling $ep 0 1';
  try {
    final probe = Position.fromFen(fen);
    if (!p.has('rules')) return probe;
    final r = p.obj('rules');
    final rules = RuleSet.defaultFor(probe.size).copyWith(
      allowCastling: r.has('castling') ? r.boolean('castling') : null,
      allowEnPassant: r.has('enPassant') ? r.boolean('enPassant') : null,
      allowPawnDoubleStep: r.has('pawnDoubleStep')
          ? r.boolean('pawnDoubleStep')
          : null,
    );
    return Position.fromFen(fen, rules: rules);
  } on FenException catch (e) {
    return p.fail('placement', 'invalid position "$fen": ${e.message}');
  }
}

TaskVoice _parseVoice(JsonFields v) => TaskVoice(
  instruction: v.voiceKey('instruction'),
  hint: v.has('hint') ? v.voiceKey('hint') : null,
  glowHint: v.has('glowHint') ? v.voiceKey('glowHint') : null,
  success: v.has('success') ? v.voiceKey('success') : null,
);
