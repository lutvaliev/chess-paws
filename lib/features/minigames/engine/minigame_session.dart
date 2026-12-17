/// Pure-Dart mini-game sessions (docs/content/MINIGAME_SCHEMA.md, D-013).
///
/// No Flutter imports. Screens render [MinigameViewState] and forward
/// board / number events into the matching session.
library;

import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/minigame_models.dart';

/// Phase of a level run.
enum MinigamePhase { intro, playing, reward, softRetry }

/// What the UI should show.
final class MinigameViewState {
  const MinigameViewState({
    required this.phase,
    required this.position,
    required this.hintPoints,
    required this.stars,
    required this.glowSquares,
    required this.decorations,
    required this.foundSquares,
    required this.carrotsLeft,
    required this.carrotsTotal,
    required this.boardEnabled,
    required this.tapMode,
    required this.moveMode,
    required this.countMode,
    required this.movableSquares,
    required this.lastMove,
    required this.childSide,
    this.spokenKey,
    this.countAnswer,
    this.softRetry = false,
    this.opponentThinking = false,
  });

  final MinigamePhase phase;
  final Position position;
  final int hintPoints;
  final int stars;
  final Set<Square> glowSquares;
  final Map<Square, List<DecorationKind>> decorations;
  final Set<Square> foundSquares;
  final int carrotsLeft;
  final int carrotsTotal;
  final bool boardEnabled;
  final bool tapMode;
  final bool moveMode;
  final bool countMode;
  final Set<Square>? movableSquares;
  final Move? lastMove;
  final Side childSide;
  final String? spokenKey;
  final int? countAnswer;
  final bool softRetry;
  final bool opponentThinking;
}

/// Cue for SFX / haptics.
enum MinigameCue { select, move, capture, found, miss, success, star, softReset }

/// Result of applying a child action.
final class MinigameStepResult {
  const MinigameStepResult({
    required this.state,
    this.cue,
    this.won = false,
    this.softLost = false,
  });

  final MinigameViewState state;
  final MinigameCue? cue;
  final bool won;
  final bool softLost;
}

/// Factory for the right session from level data.
MinigameSession openSession(MinigameLevel level, {Random? random}) =>
    switch (level) {
      CollectCarrotsLevel() => CollectCarrotsSession(level),
      HideLionLevel() => HideLionSession(level),
      BunnyBattleLevel() => BunnyBattleSession(level, random: random),
      WhereCanGoLevel() => WhereCanGoSession(level),
      CountThreatsLevel() => CountThreatsSession(level),
      MateInOneLevel() => MateInOneSession(level),
    };

/// Base session API.
abstract class MinigameSession {
  MinigameSession(this.level);

  final MinigameLevel level;

  MinigameViewState get state;
  int get hintPoints;
  int get moveCount;

  /// Stars for the current hint/move bookkeeping.
  int starsFor({required AgeMode mode}) {
    if (mode == AgeMode.toddler) return 3;
    var points = hintPoints;
    final par = switch (level) {
      CollectCarrotsLevel(:final par) || HideLionLevel(:final par) => par,
      _ => null,
    };
    if (par != null && moveCount > par) {
      points = max(points, level.stars.twoMaxHintPoints + 1);
    }
    return level.stars.starsFor(points);
  }

  void startPlaying();
  void showReward(int stars);

  MinigameStepResult onMove(Move move);
  MinigameStepResult onTap(Square square);
  MinigameStepResult onCount(int value);
  MinigameStepResult onIllegal();

  /// Soft-retry after a toddler-friendly "almost" in bunny battle.
  void softReset();

  /// Opponent reply for bunny battle (null if not applicable / not ready).
  Move? pickOpponentMove();
  MinigameStepResult applyOpponentMove(Move move);

  /// Glow squares after the 2nd miss (toddler).
  void enableGlow();
}

mixin _SessionBase on MinigameSession {
  var _phase = MinigamePhase.intro;
  var _hintPoints = 0;
  var _moveCount = 0;
  var _stars = 0;
  var _glow = false;
  Move? _lastMove;
  String? _spoken;

  @override
  int get hintPoints => _hintPoints;

  @override
  int get moveCount => _moveCount;

  void _miss() {
    _hintPoints++;
    if (_hintPoints >= 2) _glow = true;
  }

  @override
  void startPlaying() {
    _phase = MinigamePhase.playing;
    _spoken = level.voice.instruction;
  }

  @override
  void showReward(int stars) {
    _phase = MinigamePhase.reward;
    _stars = stars;
    _spoken = level.outro;
  }

  @override
  void softReset() {
    _phase = MinigamePhase.playing;
    _moveCount = 0;
    _lastMove = null;
    _spoken = level.voice.hint ?? level.voice.instruction;
  }

  @override
  void enableGlow() => _glow = true;

  @override
  MinigameStepResult onMove(Move move) => MinigameStepResult(state: state);

  @override
  MinigameStepResult onTap(Square square) => MinigameStepResult(state: state);

  @override
  MinigameStepResult onCount(int value) => MinigameStepResult(state: state);

  @override
  MinigameStepResult onIllegal() {
    _miss();
    _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
    return MinigameStepResult(state: state, cue: MinigameCue.miss);
  }

  @override
  Move? pickOpponentMove() => null;

  @override
  MinigameStepResult applyOpponentMove(Move move) =>
      MinigameStepResult(state: state);

  MinigameViewState _view({
    required Position position,
    Set<Square> glowSquares = const {},
    Map<Square, List<DecorationKind>> decorations = const {},
    Set<Square> foundSquares = const {},
    int carrotsLeft = 0,
    int carrotsTotal = 0,
    bool boardEnabled = true,
    bool tapMode = false,
    bool moveMode = true,
    bool countMode = false,
    Set<Square>? movableSquares,
    Side childSide = Side.white,
    bool softRetry = false,
    bool opponentThinking = false,
    int? countAnswer,
  }) => MinigameViewState(
    phase: _phase,
    position: position,
    hintPoints: _hintPoints,
    stars: _stars,
    glowSquares: _glow ? glowSquares : const {},
    decorations: decorations,
    foundSquares: foundSquares,
    carrotsLeft: carrotsLeft,
    carrotsTotal: carrotsTotal,
    boardEnabled: boardEnabled && _phase == MinigamePhase.playing,
    tapMode: tapMode,
    moveMode: moveMode,
    countMode: countMode,
    movableSquares: movableSquares,
    lastMove: _lastMove,
    childSide: childSide,
    spokenKey: _spoken,
    countAnswer: countAnswer,
    softRetry: softRetry,
    opponentThinking: opponentThinking,
  );
}

/// Collect all carrots with one-sided moves.
final class CollectCarrotsSession extends MinigameSession with _SessionBase {
  CollectCarrotsSession(CollectCarrotsLevel this.level)
    : _carrots = Set.of(level.carrots),
      _position = level.position,
      _movable = level.movable == null ? null : Set.of(level.movable!),
      super(level);

  @override
  final CollectCarrotsLevel level;
  final Set<Square> _carrots;
  Position _position;
  final Set<Square>? _movable;

  CollectCarrotsLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: _hintSquares(),
    decorations: {
      for (final c in _carrots) c: const [DecorationKind.carrot],
    },
    carrotsLeft: _carrots.length,
    carrotsTotal: _level.carrots.length,
    movableSquares: _movable,
    moveMode: true,
  );

  Set<Square> _hintSquares() {
    if (_carrots.isEmpty) return const {};
    for (final from in _movableFrom()) {
      for (final m in _position.legalMovesFrom(from)) {
        if (_carrots.contains(m.to)) return {m.to};
      }
    }
    return {_carrots.first};
  }

  Iterable<Square> _movableFrom() sync* {
    final allowed = _movable;
    for (final e in _position.pieces.entries) {
      if (e.value.side != _position.sideToMove) continue;
      if (allowed != null && !allowed.contains(e.key)) continue;
      yield e.key;
    }
  }

  bool _accepts(Move move) {
    if (!_level.allowCaptures && _position.pieceAt(move.to) != null) {
      return false;
    }
    final allowed = _movable;
    if (allowed != null && !allowed.contains(move.from)) return false;
    return _position.isLegal(move);
  }

  @override
  MinigameStepResult onMove(Move move) {
    if (!_accepts(move)) {
      _miss();
      _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    final captured = _position.pieceAt(move.to) != null;
    _position = _position.playKeepingTurn(move);
    _lastMove = move;
    _moveCount++;
    final movable = _movable;
    if (movable != null && movable.remove(move.from)) {
      movable.add(move.to);
    }
    final collected = _carrots.remove(move.to);
    final won = _carrots.isEmpty;
    _spoken = won
        ? (level.voice.success ?? 'uhu.common.praise.1')
        : level.voice.instruction;
    return MinigameStepResult(
      state: state,
      cue: won
          ? MinigameCue.success
          : (collected
                ? MinigameCue.found
                : (captured ? MinigameCue.capture : MinigameCue.move)),
      won: won,
    );
  }
}

/// Escape check with the Lion.
final class HideLionSession extends MinigameSession with _SessionBase {
  HideLionSession(HideLionLevel this.level)
    : _position = level.position,
      _king = level.piece,
      super(level);

  @override
  final HideLionLevel level;
  Position _position;
  Square _king;

  HideLionLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: _hintSquares(),
    moveMode: true,
    movableSquares: {_king},
  );

  Set<Square> _hintSquares() {
    if (_level.solutionMoves.isEmpty) return const {};
    final next = _level.solutionMoves[min(_moveCount, _level.solutionMoves.length - 1)];
    return {next.to};
  }

  bool _kingSafe(Position after, Side child) {
    Square? kingSq;
    for (final e in after.pieces.entries) {
      if (e.value.type == PieceType.king && e.value.side == child) {
        kingSq = e.key;
        break;
      }
    }
    if (kingSq == null) return false;
    return !after.isAttacked(kingSq, child.opposite);
  }

  @override
  MinigameStepResult onMove(Move move) {
    if (!_position.isLegal(move)) {
      _miss();
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    final child = level.position.sideToMove;
    final after = _position.play(move);
    if (move.from == _king) _king = move.to;
    _lastMove = move;
    _moveCount++;
    final safe = _kingSafe(after, child);
    // Keep the child's turn for further escapes when multiMove and still
    // unsafe; otherwise park on the post-move position (opponent to move).
    _position = safe || !_level.multiMove
        ? after
        : after.withSideToMove(child);
    if (safe) {
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    _spoken = level.voice.instruction;
    return MinigameStepResult(state: state, cue: MinigameCue.move);
  }
}

/// Pawn race vs a sleepy opponent.
final class BunnyBattleSession extends MinigameSession with _SessionBase {
  BunnyBattleSession(BunnyBattleLevel this.level, {Random? random})
    : _position = level.position,
      _random = random ?? Random(),
      _child = level.childSide,
      super(level);

  @override
  final BunnyBattleLevel level;
  Position _position;
  final Random _random;
  final Side _child;
  var _thinking = false;

  @override
  void softReset() {
    _position = level.position;
    _thinking = false;
    super.softReset();
  }

  @override
  MinigameViewState get state => _view(
    position: _position,
    moveMode: true,
    childSide: _child,
    opponentThinking: _thinking,
    boardEnabled: !_thinking,
  );

  bool _hasPromoted(Side side, Position before, Position after) {
    for (final e in after.pieces.entries) {
      if (e.value.side != side) continue;
      if (e.value.type == PieceType.pawn) continue;
      final was = before.pieceAt(e.key);
      // Promoted piece appears on the last rank; treat any non-pawn of that
      // side that wasn't a non-pawn before as promotion (pawns-only boards).
      if (was == null || was.type == PieceType.pawn) {
        if (e.value.type != PieceType.pawn) return true;
      }
    }
    // Also: a pawn that left the board on promotion square.
    final beforePawns = before.pieces.entries
        .where((e) => e.value.side == side && e.value.type == PieceType.pawn)
        .length;
    final afterPawns = after.pieces.entries
        .where((e) => e.value.side == side && e.value.type == PieceType.pawn)
        .length;
    final afterOthers = after.pieces.entries
        .where((e) => e.value.side == side && e.value.type != PieceType.pawn)
        .length;
    final beforeOthers = before.pieces.entries
        .where((e) => e.value.side == side && e.value.type != PieceType.pawn)
        .length;
    return afterPawns < beforePawns && afterOthers > beforeOthers;
  }

  @override
  MinigameStepResult onMove(Move move) {
    if (_position.sideToMove != _child || !_position.isLegal(move)) {
      _miss();
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    final before = _position;
    // Auto-promote to queen/fox for the child.
    final promo = move.promotion ??
        (_needsPromo(move) ? PieceType.queen : null);
    final played = Move(move.from, move.to, promotion: promo);
    if (!_position.isLegal(played)) {
      _miss();
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    _position = _position.play(played);
    _lastMove = played;
    _moveCount++;
    if (_hasPromoted(_child, before, _position)) {
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      _thinking = false;
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    _thinking = true;
    _spoken = level.voice.instruction;
    return MinigameStepResult(state: state, cue: MinigameCue.move);
  }

  bool _needsPromo(Move move) {
    final piece = _position.pieceAt(move.from);
    if (piece?.type != PieceType.pawn) return false;
    final lastRank = piece!.side == Side.white
        ? _position.size.ranks - 1
        : 0;
    return move.to.rank == lastRank && move.promotion == null;
  }

  @override
  Move? pickOpponentMove() {
    if (_position.sideToMove == _child) return null;
    final moves = _position.legalMoves;
    if (moves.isEmpty) return null;
    // Prefer quiet forward pushes.
    final pushes = [
      for (final m in moves)
        if (_position.pieceAt(m.to) == null && m.promotion == null) m,
    ];
    final pool = pushes.isNotEmpty ? pushes : moves;
    final pick = pool[_random.nextInt(pool.length)];
    if (_needsPromo(pick) ||
        (_position.pieceAt(pick.from)?.type == PieceType.pawn &&
            (pick.to.rank == 0 ||
                pick.to.rank == _position.size.ranks - 1))) {
      return Move(pick.from, pick.to, promotion: PieceType.queen);
    }
    return pick;
  }

  @override
  MinigameStepResult applyOpponentMove(Move move) {
    final before = _position;
    _position = _position.play(move);
    _lastMove = move;
    _thinking = false;
    if (_hasPromoted(_child.opposite, before, _position)) {
      _phase = MinigamePhase.softRetry;
      _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
      return MinigameStepResult(
        state: state.copySoftRetry(),
        cue: MinigameCue.softReset,
        softLost: true,
      );
    }
    return MinigameStepResult(state: state, cue: MinigameCue.move);
  }
}

extension on MinigameViewState {
  MinigameViewState copySoftRetry() => MinigameViewState(
    phase: MinigamePhase.softRetry,
    position: position,
    hintPoints: hintPoints,
    stars: stars,
    glowSquares: glowSquares,
    decorations: decorations,
    foundSquares: foundSquares,
    carrotsLeft: carrotsLeft,
    carrotsTotal: carrotsTotal,
    boardEnabled: false,
    tapMode: tapMode,
    moveMode: moveMode,
    countMode: countMode,
    movableSquares: movableSquares,
    lastMove: lastMove,
    childSide: childSide,
    spokenKey: spokenKey,
    countAnswer: countAnswer,
    softRetry: true,
    opponentThinking: false,
  );
}

/// Tap every reachable square.
final class WhereCanGoSession extends MinigameSession with _SessionBase {
  WhereCanGoSession(WhereCanGoLevel this.level)
    : _targets = _reachable(level),
      super(level);

  @override
  final WhereCanGoLevel level;
  final List<Square> _targets;
  final Set<Square> _found = {};

  static List<Square> _reachable(WhereCanGoLevel level) {
    final reach = level.position.reachableSquares(level.piece).toList()
      ..sort(
        (a, b) => a.rank != b.rank ? b.rank - a.rank : a.file - b.file,
      );
    return List.unmodifiable(reach);
  }

  WhereCanGoLevel get _level => level;

  Set<Square> _hintSquares() {
    for (final t in _targets) {
      if (!_found.contains(t)) return {t};
    }
    return const {};
  }

  @override
  MinigameViewState get state => _view(
    position: level.position,
    glowSquares: _hintSquares(),
    foundSquares: Set.unmodifiable(_found),
    decorations: {
      for (final s in _found) s: const [DecorationKind.pawprint],
      _level.piece: const [DecorationKind.highlight],
    },
    tapMode: true,
    moveMode: false,
    movableSquares: {_level.piece},
  );

  @override
  MinigameStepResult onTap(Square square) {
    if (square == _level.piece) {
      return MinigameStepResult(state: state, cue: MinigameCue.select);
    }
    if (_found.contains(square)) {
      return MinigameStepResult(state: state, cue: MinigameCue.select);
    }
    if (!_targets.contains(square)) {
      _miss();
      _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    _found.add(square);
    final won = _found.length == _targets.length;
    if (won) {
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    _spoken = level.voice.instruction;
    return MinigameStepResult(state: state, cue: MinigameCue.found);
  }
}

/// Count attackers of a square (junior).
final class CountThreatsSession extends MinigameSession with _SessionBase {
  CountThreatsSession(CountThreatsLevel this.level) : super(level);

  @override
  final CountThreatsLevel level;

  CountThreatsLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: level.position,
    glowSquares: {_level.target},
    decorations: {
      _level.target: const [DecorationKind.highlight],
      for (final s in level.position.attackersOf(_level.target, _level.by))
        s: const [DecorationKind.flag],
    },
    tapMode: false,
    moveMode: false,
    countMode: true,
    boardEnabled: false,
    countAnswer: _level.answer,
  );

  @override
  MinigameStepResult onCount(int value) {
    if (value == _level.answer) {
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    _miss();
    _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
    return MinigameStepResult(state: state, cue: MinigameCue.miss);
  }
}

/// Mate in one move (junior).
final class MateInOneSession extends MinigameSession with _SessionBase {
  MateInOneSession(MateInOneLevel this.level)
    : _position = level.position,
      super(level);

  @override
  final MateInOneLevel level;
  Position _position;

  MateInOneLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: {
      if (_glow && _level.solutionMoves.isNotEmpty) _level.solutionMoves.first.to,
    },
    moveMode: true,
  );

  @override
  MinigameStepResult onMove(Move move) {
    if (!_position.isLegal(move)) {
      _miss();
      return MinigameStepResult(state: state, cue: MinigameCue.miss);
    }
    final after = _position.play(move);
    _lastMove = move;
    _moveCount++;
    if (after.isCheckmate) {
      _position = after;
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    // Bounce: illegal for the goal — count as miss, restore.
    _miss();
    _spoken = level.voice.hint ?? 'uhu.common.try_again.1';
    return MinigameStepResult(state: state, cue: MinigameCue.miss);
  }
}
