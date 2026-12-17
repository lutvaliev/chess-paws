/// Strict parsing of mini-game content (docs/content/MINIGAME_SCHEMA.md v1).
library;

import 'dart:convert';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart'
    show ContentException, contentSchemaVersion;
import 'package:chess_paws/data/content/minigame_models.dart';

export 'package:chess_paws/data/content/content_parser.dart'
    show ContentException, contentSchemaVersion;

final _idPattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// Parses `minigames.json`.
MinigameCatalog parseMinigameCatalog(
  String json, {
  String source = 'minigames.json',
}) {
  final root = _Obj.root(json, source)..schemaVersion();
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
  final l = _Obj.root(json, source)..schemaVersion();
  final id = l.id('id');
  final gameId = l.id('gameId');
  final type = l.enumValue('type', MinigameType.values);
  final modes = l.ageModes('ageModes');
  if (modes.length != 1) {
    l.fail('ageModes', 'v1 levels list exactly one age mode');
  }
  final toddler = modes.contains(AgeMode.toddler);
  if (toddler &&
      (type == MinigameType.countThreats || type == MinigameType.mateInOne)) {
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
    for (final (i, v) in l.list('solution').indexed)
      v.string('solution[$i]'),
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
  };
}

CollectCarrotsLevel _collect(
  _Obj l, {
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
  final allowCaptures = l.has('allowCaptures')
      ? l.boolean('allowCaptures')
      : true;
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
  _Obj l, {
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
  final multiMove = l.has('multiMove') && l.boolean('multiMove');
  final moves = _parseMoves(solution, position, 'solution');
  if (!multiMove && moves.length != 1) {
    l.fail('solution', 'single-move hideLion needs exactly one UCI');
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
    multiMove: multiMove,
  );
}

BunnyBattleLevel _bunny(
  _Obj l, {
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
      ? (l.string('childSide') == 'black' ? Side.black : Side.white)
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
  _Obj l, {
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
  if (authored.length != expected.length ||
      !authored.containsAll(expected)) {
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
  _Obj l, {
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
  final by = l.string('by') == 'black' ? Side.black : Side.white;
  final answer = l.integer('answer', min: 0, max: 16);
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
  _Obj l, {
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

Position _parsePosition(_Obj p) {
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

TaskVoice _parseVoice(_Obj v) => TaskVoice(
  instruction: v.voiceKey('instruction'),
  hint: v.has('hint') ? v.voiceKey('hint') : null,
  glowHint: v.has('glowHint') ? v.voiceKey('glowHint') : null,
  success: v.has('success') ? v.voiceKey('success') : null,
);

// --- Minimal JSON helpers (mirrors content_parser.dart) -------------------

class _Val {
  const _Val(this.value, this.path, this.source);

  final Object? value;
  final String path;
  final String source;

  Never fail(String rel, String message) {
    final p = rel.isEmpty ? path : (path.isEmpty ? rel : '$path.$rel');
    throw ContentException(source, '$p: $message');
  }

  String _join(String key) => path.isEmpty ? key : '$path.$key';

  _Obj obj(String rel) {
    final v = value;
    if (v is! Map<String, Object?>) fail('', 'must be an object');
    return _Obj(v, path, source);
  }

  String string(String rel) {
    final v = value;
    if (v is! String || v.isEmpty) fail('', 'must be a non-empty string');
    return v;
  }

  List<_Val> list(String rel) {
    final v = value;
    if (v is! List<Object?>) fail('', 'must be an array');
    return [for (final (i, e) in v.indexed) _Val(e, '$path[$i]', source)];
  }

  String voiceKey(String rel) {
    final s = string(rel);
    if (!s.startsWith('uhu.')) fail('', 'voice key "$s" must start with uhu.');
    return s;
  }

  Square square(String rel, BoardSize size) {
    final v = value;
    final s = v is String ? Square.tryParse(v) : null;
    if (s == null) fail('', '"$v" is not a square');
    if (!size.contains(s)) fail('', '${s.name} is off the $size board');
    return s;
  }
}

class _Obj extends _Val {
  const _Obj(Map<String, Object?> super.value, super.path, super.source);

  factory _Obj.root(String json, String source) {
    final Object? doc;
    try {
      doc = jsonDecode(json);
    } on FormatException catch (e) {
      throw ContentException(source, 'invalid JSON: ${e.message}');
    }
    if (doc is! Map<String, Object?>) {
      throw ContentException(source, 'top level must be an object');
    }
    return _Obj(doc, '', source);
  }

  Map<String, Object?> get map => value! as Map<String, Object?>;

  bool has(String key) => map[key] != null;

  _Val field(String key) {
    if (!map.containsKey(key) || map[key] == null) {
      fail(key, 'is required');
    }
    return _Val(map[key], _join(key), source);
  }

  @override
  _Obj obj(String key) => field(key).obj('');

  @override
  String string(String key) => field(key).string('');

  @override
  List<_Val> list(String key) => field(key).list('');

  @override
  String voiceKey(String key) => field(key).voiceKey('');

  String id(String key) {
    final s = string(key);
    if (!_idPattern.hasMatch(s)) fail(key, '"$s" must be snake_case');
    return s;
  }

  int integer(String key, {int? min, int? max}) {
    final v = map[key];
    if (v is! int) fail(key, 'must be an integer');
    if ((min != null && v < min) || (max != null && v > max)) {
      fail(key, '$v is out of range ${min ?? ''}–${max ?? ''}');
    }
    return v;
  }

  bool boolean(String key) {
    final v = map[key];
    if (v is! bool) fail(key, 'must be true or false');
    return v;
  }

  T enumValue<T extends Enum>(String key, List<T> values) {
    final s = string(key);
    for (final v in values) {
      if (v.name == s) return v;
    }
    return fail(key, '"$s" is not one of ${values.map((v) => v.name)}');
  }

  Set<AgeMode> ageModes(String key) {
    final modes = {
      for (final (i, v) in list(key).indexed)
        () {
          final s = v.string('$key[$i]');
          for (final m in AgeMode.values) {
            if (m.name == s) return m;
          }
          return v.fail('', '"$s" is not an age mode');
        }(),
    };
    if (modes.isEmpty) fail(key, 'must not be empty');
    return Set.unmodifiable(modes);
  }

  void schemaVersion() {
    final v = map['schemaVersion'];
    if (v is! int || v < 1) fail('schemaVersion', 'must be a positive integer');
    if (v > contentSchemaVersion) {
      fail('schemaVersion', 'version $v is newer than this app understands');
    }
  }
}
