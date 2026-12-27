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
  final bool softRetry;
  final bool opponentThinking;
}

/// Cue for SFX / haptics.
enum MinigameCue {
  select,
  move,
  capture,
  found,
  miss,
  success,
  star,
  softReset,
}

/// Result of applying a child action.
final class MinigameStepResult {
  const MinigameStepResult({
    required this.state,
    this.cue,
    this.won = false,
    this.softLost = false,
    this.newTask = false,
  });

  final MinigameViewState state;
  final MinigameCue? cue;
  final bool won;
  final bool softLost;

  /// The next step has its own instruction, which Uhu says now.
  final bool newTask;
}

/// Factory for the right session from level data.
///
/// Glow after repeated misses is a toddler aid only (D-018), so it is on
/// only when [mode] is [AgeMode.toddler]. [MateInTwoSession] has its own
/// hint for 6–10 (D-035).
MinigameSession openSession(
  MinigameLevel level, {
  AgeMode mode = AgeMode.junior,
  Random? random,
}) {
  final session = switch (level) {
    CollectCarrotsLevel() => CollectCarrotsSession(level),
    HideLionLevel() => HideLionSession(level),
    BunnyBattleLevel() => BunnyBattleSession(level, random: random),
    WhereCanGoLevel() => WhereCanGoSession(level),
    CountThreatsLevel() => CountThreatsSession(level),
    MateInOneLevel() => MateInOneSession(level),
    MateInTwoLevel() => MateInTwoSession(level),
  };
  return session..glowAfterMisses = mode == AgeMode.toddler;
}

/// Base session API.
abstract class MinigameSession {
  MinigameLevel get level;

  /// Light the next step after two misses.
  bool glowAfterMisses = true;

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
    if (par != null && moveCount > par) points++;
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

  /// Opponent reply for two-sided games (null if not applicable / not ready).
  Move? pickOpponentMove();
  MinigameStepResult applyOpponentMove(Move move);

  /// Glow squares after the 2nd miss (toddler).
  void enableGlow();
}

mixin _SessionBase on MinigameSession {
  MinigamePhase _phase = MinigamePhase.intro;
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
    if (_hintPoints >= 2 && glowAfterMisses) _glow = true;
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
    _spoken = level.voice.instruction;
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
  MinigameStepResult onIllegal() => _missed();

  MinigameStepResult _missed() {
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
    Side? childSide,
    bool softRetry = false,
    bool opponentThinking = false,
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
    childSide: childSide ?? level.position.sideToMove,
    spokenKey: _spoken,
    softRetry: softRetry,
    opponentThinking: opponentThinking,
  );
}

/// Collect all carrots with one-sided moves.
final class CollectCarrotsSession extends MinigameSession with _SessionBase {
  CollectCarrotsSession(this.level)
    : _carrots = Set.of(level.carrots),
      _position = level.position,
      _movable = level.movable == null ? null : Set.of(level.movable!);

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
    if (!_accepts(move)) return _missed();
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
  HideLionSession(this.level) : _position = level.position, _king = level.piece;

  @override
  final HideLionLevel level;
  Position _position;
  Square _king;

  HideLionLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: _hintSquares(),
    movableSquares: {_king},
  );

  Set<Square> _hintSquares() {
    if (_level.solutionMoves.isEmpty) return const {};
    final next =
        _level.solutionMoves[min(_moveCount, _level.solutionMoves.length - 1)];
    return {next.to};
  }

  /// Any legal move leaves the Lion unattacked, so the first legal move
  /// is the escape.
  @override
  MinigameStepResult onMove(Move move) {
    if (!_position.isLegal(move)) return _missed();
    _position = _position.play(move);
    if (move.from == _king) _king = move.to;
    _lastMove = move;
    _moveCount++;
    _spoken = level.voice.success ?? 'uhu.common.praise.1';
    return MinigameStepResult(
      state: state,
      cue: MinigameCue.success,
      won: true,
    );
  }
}

/// Pawn race vs a sleepy opponent.
final class BunnyBattleSession extends MinigameSession with _SessionBase {
  BunnyBattleSession(this.level, {Random? random})
    : _position = level.position,
      _random = random ?? Random(),
      _child = level.childSide;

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
    childSide: _child,
    opponentThinking: _thinking,
    boardEnabled: !_thinking,
  );

  @override
  MinigameStepResult onMove(Move move) {
    if (_phase != MinigamePhase.playing || _position.sideToMove != _child) {
      return MinigameStepResult(state: state);
    }
    // Auto-promote to queen/fox for the child.
    final promo =
        move.promotion ?? (_needsPromo(move) ? PieceType.queen : null);
    final played = Move(move.from, move.to, promotion: promo);
    if (!_position.isLegal(played)) return _missed();
    _position = _position.play(played);
    _lastMove = played;
    _moveCount++;
    // A stuck opponent can no longer race, so that counts as a win too.
    if (played.promotion != null || _position.legalMoves.isEmpty) {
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
    final lastRank = piece!.side == Side.white ? _position.size.ranks - 1 : 0;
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
            (pick.to.rank == 0 || pick.to.rank == _position.size.ranks - 1))) {
      return Move(pick.from, pick.to, promotion: PieceType.queen);
    }
    return pick;
  }

  @override
  MinigameStepResult applyOpponentMove(Move move) {
    _position = _position.play(move);
    _lastMove = move;
    _thinking = false;
    if (move.promotion != null || _position.legalMoves.isEmpty) {
      _phase = MinigamePhase.softRetry;
      _spoken = 'uhu.minigame.common.almost';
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
    softRetry: true,
  );
}

/// Tap every reachable square.
final class WhereCanGoSession extends MinigameSession with _SessionBase {
  WhereCanGoSession(this.level) : _targets = _reachable(level);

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
    if (!_targets.contains(square)) return _missed();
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
  CountThreatsSession(this.level);

  @override
  final CountThreatsLevel level;

  CountThreatsLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: level.position,
    glowSquares: {_level.target},
    decorations: {
      _level.target: const [DecorationKind.highlight],
    },
    moveMode: false,
    countMode: true,
    boardEnabled: false,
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
    return _missed();
  }
}

/// Mate in one move (junior).
final class MateInOneSession extends MinigameSession with _SessionBase {
  MateInOneSession(this.level) : _position = level.position;

  @override
  final MateInOneLevel level;
  Position _position;

  MateInOneLevel get _level => level;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: {
      if (_glow && _level.solutionMoves.isNotEmpty)
        _level.solutionMoves.first.to,
    },
  );

  @override
  MinigameStepResult onMove(Move move) {
    if (!_position.isLegal(move)) return _missed();
    final after = _position.play(move);
    _moveCount++;
    if (after.isCheckmate) {
      _position = after;
      _lastMove = move;
      _spoken = level.voice.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    // Not mate: the move bounces back and counts as a miss.
    return _missed();
  }
}

/// Mate in two moves (junior). The first move stays only if mate follows
/// whatever Moon replies, so the child can never end up in a lost puzzle and
/// nothing has to be reset.
final class MateInTwoSession extends MinigameSession with _SessionBase {
  MateInTwoSession(this.level) : _position = level.position;

  /// Misses in one step before the animal to move lights up. Two moves are
  /// hard to see: unlike elsewhere in 6–10 there is a visible hint, but it
  /// shows who moves, never where to (D-035).
  static const missesBeforeGlow = 2;

  @override
  final MateInTwoLevel level;
  Position _position;
  var _stepMisses = 0;
  var _thinking = false;

  /// The first move is done.
  var _finishing = false;

  @override
  MinigameViewState get state => _view(
    position: _position,
    glowSquares: _helper(),
    childSide: level.position.sideToMove,
    boardEnabled: !_thinking,
    opponentThinking: _thinking,
  );

  Set<Square> _helper() {
    if (!_glow || _thinking || _phase != MinigamePhase.playing) return const {};
    // Until a first move is accepted the position is the level's own, so the
    // authored answer holds and no slow search is needed on every read.
    if (!_finishing) return {level.solutionMoves.first.from};
    final mates = _position.matingMoves(within: 1);
    return mates.isEmpty ? const {} : {mates.first.from};
  }

  @override
  MinigameStepResult onMove(Move move) {
    if (_phase != MinigamePhase.playing || _thinking) {
      return MinigameStepResult(state: state);
    }
    if (!_position.isLegal(move) ||
        !_position.forcesMate(move, within: _finishing ? 1 : 2)) {
      return _missed();
    }
    final captured = _position.pieceAt(move.to) != null;
    _position = _position.play(move);
    _lastMove = move;
    _moveCount++;
    _glow = false;
    _stepMisses = 0;
    if (_position.isCheckmate) {
      _spoken = level.finish.success ?? 'uhu.common.praise.1';
      return MinigameStepResult(
        state: state,
        cue: MinigameCue.success,
        won: true,
      );
    }
    _thinking = true;
    return MinigameStepResult(
      state: state,
      cue: captured ? MinigameCue.capture : MinigameCue.move,
    );
  }

  @override
  MinigameStepResult onIllegal() =>
      _thinking ? MinigameStepResult(state: state) : _missed();

  @override
  MinigameStepResult _missed() {
    _hintPoints++;
    if (++_stepMisses >= missesBeforeGlow) _glow = true;
    _spoken =
        (_finishing ? level.finish : level.voice).hint ??
        'uhu.common.try_again.1';
    return MinigameStepResult(state: state, cue: MinigameCue.miss);
  }

  /// The authored reply; after another good first move, any legal one.
  @override
  Move? pickOpponentMove() {
    if (!_thinking) return null;
    return _position.isLegal(level.reply)
        ? level.reply
        : _position.legalMoves.first;
  }

  @override
  MinigameStepResult applyOpponentMove(Move move) {
    final captured = _position.pieceAt(move.to) != null;
    _position = _position.play(move);
    _lastMove = move;
    _thinking = false;
    _finishing = true;
    _spoken = level.finish.instruction;
    return MinigameStepResult(
      state: state,
      cue: captured ? MinigameCue.capture : MinigameCue.move,
      newTask: true,
    );
  }

  @override
  void softReset() {
    _position = level.position;
    _stepMisses = 0;
    _glow = false;
    _thinking = false;
    _finishing = false;
    super.softReset();
  }
}
