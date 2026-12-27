/// Strict parsing of lesson content (docs/content/LESSON_SCHEMA.md v1).
///
/// Every problem throws a [ContentException] naming the file and the JSON
/// path (`tasks[2].targets[0]`), so a broken file is reported clearly and
/// skipped by the loader instead of crashing the app. Unknown fields are
/// ignored (additive v1 changes, §1).
library;

import 'dart:convert';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/play/forest_opponent.dart';

/// Highest content `schemaVersion` this build understands.
const int contentSchemaVersion = 1;

/// A content file is invalid.
final class ContentException implements Exception {
  const ContentException(this.source, this.message);

  /// File name, e.g. `bunny_t2.json`.
  final String source;
  final String message;

  @override
  String toString() => '$source: $message';
}

/// Parses `chapters.json`.
ChapterCatalog parseChapters(String json, {String source = 'chapters.json'}) {
  final root = _Obj.root(json, source)..schemaVersion();
  final list = root.list('chapters');
  if (list.isEmpty) root.fail('chapters', 'must not be empty');
  final chapters = <Chapter>[];
  final ids = <String>{};
  final orders = <int>{};
  for (final (i, item) in list.indexed) {
    final c = item.obj('chapters[$i]');
    final id = c.id('id');
    if (!ids.add(id)) c.fail('id', 'duplicate chapter id "$id"');
    final order = c.integer('order', min: 1);
    if (!orders.add(order)) c.fail('order', 'duplicate order $order');
    final modes = c.ageModes('ageModes');
    final lessonsObj = c.obj('lessons');
    final lessons = <AgeMode, List<String>>{};
    for (final mode in modes) {
      final ids = lessonsObj
          .list(mode.name)
          .indexed
          .map(
            (e) => e.$2.string('lessons.${mode.name}[${e.$1}]'),
          );
      final unique = ids.toList();
      if (unique.isEmpty) lessonsObj.fail(mode.name, 'must not be empty');
      if (unique.toSet().length != unique.length) {
        lessonsObj.fail(mode.name, 'duplicate lesson id');
      }
      lessons[mode] = List.unmodifiable(unique);
    }
    chapters.add(
      Chapter(
        id: id,
        order: order,
        ageModes: modes,
        titleVoiceKey: c.voiceKey('titleVoiceKey'),
        icon: c.string('icon'),
        tier: c.enumValue('tier', ContentTier.values),
        unlock: c.enumValue('unlock', UnlockRule.values),
        lessons: Map.unmodifiable(lessons),
      ),
    );
  }
  return ChapterCatalog(chapters);
}

/// Parses one lesson file.
Lesson parseLesson(String json, {required String source}) {
  final l = _Obj.root(json, source)..schemaVersion();
  final id = l.id('id');
  final modes = l.ageModes('ageModes');
  final toddler = modes.contains(AgeMode.toddler);
  final intro = [
    for (final (i, v) in l.list('intro').indexed) v.voiceKey('intro[$i]'),
  ];
  if (intro.isEmpty || intro.length > 3) l.fail('intro', 'needs 1–3 lines');
  if (l.has('type') && l.string('type') != 'tasks') {
    if (l.string('type') != 'game') {
      l.fail('type', 'must be "tasks" or "game"');
    }
    return _parseGameLesson(l, id, modes, intro);
  }
  final taskList = l.list('tasks');
  if (taskList.length < 3 || taskList.length > 5) {
    l.fail('tasks', 'needs 3–5 tasks, found ${taskList.length}');
  }
  final tasks = <LessonTask>[];
  final taskIds = <String>{};
  for (final (i, v) in taskList.indexed) {
    final task = _parseTask(v.obj('tasks[$i]'));
    if (!taskIds.add(task.id)) l.fail('tasks[$i].id', 'duplicate "${task.id}"');
    final size = task.position.size;
    if (toddler && (size.files > 5 || size.ranks > 5)) {
      l.fail('tasks[$i].position', 'toddler boards are at most 5×5');
    }
    tasks.add(task);
  }
  final stars = l.obj('reward').obj('stars');
  final three = stars.integer('threeMaxHintPoints', min: 0);
  final two = stars.integer('twoMaxHintPoints', min: 0);
  if (two < three) {
    stars.fail('twoMaxHintPoints', 'must be ≥ threeMaxHintPoints');
  }
  return Lesson(
    id: id,
    chapterId: l.id('chapterId'),
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    estimatedMinutes: l.integer('estimatedMinutes', min: 1, max: 3),
    intro: List.unmodifiable(intro),
    tasks: List.unmodifiable(tasks),
    stars: StarThresholds(threeMaxHintPoints: three, twoMaxHintPoints: two),
    outro: l.voiceKey('outro'),
  );
}

/// A `"type": "game"` lesson (LESSON_SCHEMA §4.1).
Lesson _parseGameLesson(
  _Obj l,
  String id,
  Set<AgeMode> modes,
  List<String> intro,
) {
  // Toddlers have mini-games instead of whole games (PROJECT_BRIEF §3.3).
  if (modes.contains(AgeMode.toddler)) {
    l.fail('ageModes', 'game lessons are junior only');
  }
  for (final key in const ['tasks', 'reward']) {
    if (l.has(key)) l.fail(key, 'not allowed in a game lesson');
  }
  final game = l.obj('game');
  final opponent = game.string('opponent');
  if (ForestOpponent.byId(opponent) == null) {
    game.fail('opponent', 'unknown opponent "$opponent"');
  }
  return Lesson(
    id: id,
    chapterId: l.id('chapterId'),
    ageModes: modes,
    titleVoiceKey: l.voiceKey('titleVoiceKey'),
    estimatedMinutes: l.integer('estimatedMinutes', min: 1, max: 15),
    intro: List.unmodifiable(intro),
    tasks: const [],
    stars: const StarThresholds(threeMaxHintPoints: 0, twoMaxHintPoints: 0),
    outro: l.voiceKey('outro'),
    game: LessonGame(
      opponent: opponent,
      pieces: game.has('pieces')
          ? game.enumValue('pieces', PieceSet.values)
          : null,
    ),
  );
}

LessonTask _parseTask(_Obj t) {
  final id = t.id('id');
  final type = t.enumValue('type', TaskType.values);
  final position = _parsePosition(t.obj('position'));
  final size = position.size;
  Square square(_Val v, String path) => v.square(path, size);
  List<Square> squares(String key, {bool required = true}) {
    if (!required && !t.has(key)) return const [];
    return [
      for (final (i, v) in t.list(key).indexed) square(v, '$key[$i]'),
    ];
  }

  final board = t.has('board')
      ? _parseBoardOptions(t.obj('board'), size)
      : const BoardOptions();
  final decorations = <DecorationSpec>[];
  if (t.has('decorations')) {
    for (final (i, v) in t.list('decorations').indexed) {
      final d = v.obj('decorations[$i]');
      final kindId = d.string('kind');
      final kind = DecorationKind.tryParse(kindId);
      if (kind == null || !DecorationKind.authorable.contains(kind)) {
        d.fail('kind', 'unknown or engine-only decoration "$kindId"');
      }
      decorations.add(
        DecorationSpec(kind, [
          for (final (j, s) in d.list('squares').indexed)
            s.square('squares[$j]', size),
        ]),
      );
    }
  }
  final voice = t.has('voice')
      ? _parseVoice(t.obj('voice'))
      : (type == TaskType.watch
            ? null
            : t.fail('voice', 'required for $type tasks'));
  final solution = [
    for (final (i, v) in t.list('solution').indexed) v.string('solution[$i]'),
  ];

  List<Move> moves(List<String> ucis, String path) => [
    for (final (i, u) in ucis.indexed)
      Move.tryParseUci(u) ?? t.fail('$path[$i]', '"$u" is not a UCI move'),
  ];
  List<List<Move>> alternatives() {
    if (!t.has('alternativeSolutions')) return const [];
    return [
      for (final (i, line) in t.list('alternativeSolutions').indexed)
        moves([
          for (final (j, v) in line.list('alternativeSolutions[$i]').indexed)
            v.string('alternativeSolutions[$i][$j]'),
        ], 'alternativeSolutions[$i]'),
    ];
  }

  int par(int fallback) => t.has('par') ? t.integer('par', min: 1) : fallback;

  switch (type) {
    case TaskType.watch:
      final steps = <WatchStep>[];
      final list = t.list('steps');
      if (list.isEmpty || list.length > 5) t.fail('steps', 'needs 1–5 steps');
      for (final (i, v) in list.indexed) {
        final s = v.obj('steps[$i]');
        final uci = s.has('move') ? s.string('move') : null;
        steps.add(
          WatchStep(
            voice: s.voiceKey('voice'),
            move: uci == null
                ? null
                : Move.tryParseUci(uci) ??
                      s.fail('move', '"$uci" is not a UCI move'),
            highlight: s.has('highlight')
                ? [
                    for (final (j, h) in s.list('highlight').indexed)
                      h.square('highlight[$j]', size),
                  ]
                : const [],
            pieces: s.has('pieces')
                ? s.enumValue('pieces', PieceSet.values)
                : null,
          ),
        );
      }
      moves(solution, 'solution');
      return WatchTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        steps: steps,
      );
    case TaskType.tapSquares:
      final targets = squares('targets');
      if (targets.isEmpty) t.fail('targets', 'must not be empty');
      final neutral = squares('neutral', required: false).toSet();
      if (targets.any(neutral.contains)) {
        t.fail('neutral', 'must not overlap targets');
      }
      for (final (i, s) in solution.indexed) {
        Square.tryParse(s) ?? t.fail('solution[$i]', '"$s" is not a square');
      }
      return TapSquaresTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        targets: targets,
        mode: t.enumValue('mode', TargetMode.values),
        neutral: neutral,
      );
    case TaskType.whereCanGo:
      final piece = square(t.field('piece'), 'piece');
      if (position.pieceAt(piece) == null) t.fail('piece', 'no piece there');
      // An empty answer could never be found: the task would hang.
      if (position.reachableSquares(piece).isEmpty) {
        t.fail('piece', 'the piece has no square to go to');
      }
      return WhereCanGoTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        piece: piece,
      );
    case TaskType.reachSquare:
      final piece = square(t.field('piece'), 'piece');
      final target = square(t.field('target'), 'target');
      if (position.pieceAt(piece)?.side != position.sideToMove) {
        t.fail('piece', 'must be a piece of the side to move');
      }
      if (position.pieceAt(target) != null) t.fail('target', 'must be empty');
      final line = moves(solution, 'solution');
      return ReachSquareTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        solutionMoves: line,
        alternativeSolutions: alternatives(),
        piece: piece,
        target: target,
        targetDecoration: t.has('targetDecoration')
            ? t.enumValue('targetDecoration', TargetDecoration.values)
            : TargetDecoration.flag,
        acceptPolicy: t.enumValue('acceptPolicy', AcceptPolicy.values),
        par: par(line.length),
      );
    case TaskType.collectCarrots:
      final carrots = squares('carrots').toSet();
      if (carrots.isEmpty) t.fail('carrots', 'must not be empty');
      for (final c in carrots) {
        if (position.pieceAt(c) != null) {
          t.fail('carrots', 'carrot on an occupied square ${c.name}');
        }
      }
      final line = moves(solution, 'solution');
      return CollectCarrotsTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        solutionMoves: line,
        alternativeSolutions: alternatives(),
        carrots: carrots,
        allowCaptures: !t.has('allowCaptures') || t.boolean('allowCaptures'),
        acceptPolicy: t.enumValue('acceptPolicy', AcceptPolicy.values),
        par: par(line.length),
      );
    case TaskType.capture:
      final targets = squares('targets').toSet();
      if (targets.isEmpty) t.fail('targets', 'must not be empty');
      for (final s in targets) {
        final p = position.pieceAt(s);
        if (p == null || p.side == position.sideToMove) {
          t.fail('targets', '${s.name} is not a piece of the other side');
        }
      }
      return CaptureTask(
        id: id,
        position: position,
        board: board,
        decorations: decorations,
        voice: voice,
        solution: solution,
        solutionMoves: moves(solution, 'solution'),
        alternativeSolutions: alternatives(),
        targets: targets,
        mode: t.enumValue('mode', TargetMode.values),
      );
  }
}

/// Builds a task position (LESSON_SCHEMA §5.1).
Position _parsePosition(_Obj p) {
  final placement = p.string('placement');
  final side = p.has('sideToMove')
      ? (p.enumValue('sideToMove', Side.values) == Side.white ? 'w' : 'b')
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

BoardOptions _parseBoardOptions(_Obj b, BoardSize size) => BoardOptions(
  showCoordinates: b.has('showCoordinates')
      ? b.enumValue('showCoordinates', CoordinatesOption.values)
      : CoordinatesOption.auto,
  orientation: b.has('orientation')
      ? b.enumValue('orientation', TaskOrientation.values)
      : TaskOrientation.sunAtBottom,
  movable: b.has('movable')
      ? {
          for (final (i, v) in b.list('movable').indexed)
            v.square('movable[$i]', size),
        }
      : null,
  promotion: b.has('promotion')
      ? b.enumValue('promotion', PromotionOption.values)
      : PromotionOption.auto,
  pieces: b.has('pieces')
      ? b.enumValue('pieces', PieceSet.values)
      : PieceSet.animals,
);

TaskVoice _parseVoice(_Obj v) => TaskVoice(
  instruction: v.voiceKey('instruction'),
  hint: v.has('hint') ? v.voiceKey('hint') : null,
  glowHint: v.has('glowHint') ? v.voiceKey('glowHint') : null,
  success: v.has('success') ? v.voiceKey('success') : null,
);

// ---------------------------------------------------------------------------
// Typed JSON access with paths in error messages.

final _idPattern = RegExp(r'^[a-z][a-z0-9_]*$');

class _Val {
  const _Val(this.value, this.path, this.source);

  final Object? value;
  final String path;
  final String source;

  Never fail(String rel, String message) => throw ContentException(
    source,
    '${rel.isEmpty ? path : (path.isEmpty ? rel : '$path.$rel')}: $message',
  );

  String _join(String rel) =>
      rel.isEmpty ? path : (path.isEmpty ? rel : '$path.$rel');

  _Obj obj(String rel) {
    final v = value;
    if (v is! Map<String, Object?>) fail('', 'must be an object');
    return _Obj(v, _join(rel), source);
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
