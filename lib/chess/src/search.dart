part of 'position.dart';

/// A legal move with its search score in centipawns, from the point of view
/// of the side to move.
final class ScoredMove {
  /// Creates a scored move.
  const ScoredMove(this.move, this.score);

  /// The move.
  final Move move;

  /// Centipawns; mates are near ±[MoveSearch.mateScore].
  final int score;

  @override
  String toString() => '${move.uci}: $score';
}

/// Alpha-beta search with quiescence over [Position]s.
///
/// Deterministic: the effort is bounded by [maxNodes], never by time, so the
/// same position gives the same answer on every device.
final class MoveSearch {
  /// Searches up to [depth] half-moves ahead, visiting about [maxNodes]
  /// positions at most. When the budget runs out the deepest finished
  /// iteration is used.
  MoveSearch({required this.depth, this.maxNodes = 60000})
    : assert(depth >= 1, 'depth must be at least 1');

  /// Score of being mated right now; a mate in n half-moves is n closer
  /// to zero.
  static const int mateScore = 100000;

  /// Half-moves to look ahead before captures are resolved.
  final int depth;

  /// Node budget.
  final int maxNodes;

  var _nodes = 0;
  var _drawn = const <String>{};
  var _limited = false;

  /// Every move of [position] whose score is within [margin] of the best,
  /// best first. Empty if there is no legal move.
  ///
  /// [drawn] holds [Position.repetitionKey]s that would end the game as a
  /// draw if they occurred again; moving into one scores 0.
  List<ScoredMove> rank(
    Position position, {
    int margin = 0,
    Set<String> drawn = const {},
  }) {
    _nodes = 0;
    _limited = false;
    _drawn = drawn;
    var codes = position._ordered(position._legalCodes);
    if (codes.isEmpty) return const [];
    var result = <(int, int)>[];
    for (var d = 1; d <= depth; d++) {
      final found = _root(position, codes, d, margin, drawn);
      if (found == null) break;
      result = found;
      // The next iteration tries the best moves first.
      final order = [for (final (code, _) in found) code];
      codes = [...order, ...codes.where((c) => !order.contains(c))];
      // Only the first iteration must finish.
      _limited = true;
    }
    return [
      for (final (code, score) in result)
        ScoredMove(position._moveOf(code), score),
    ];
  }

  List<(int, int)>? _root(
    Position position,
    List<int> codes,
    int depth,
    int margin,
    Set<String> drawn,
  ) {
    const infinity = mateScore * 2;
    var best = -infinity;
    final scored = <(int, int)>[];
    for (final code in codes) {
      final next = position._playCode(code);
      final int score;
      if (drawn.isNotEmpty && drawn.contains(next.repetitionKey)) {
        score = 0;
      } else {
        // Moves below the margin only need an upper bound.
        final alpha = best == -infinity ? -infinity : best - margin - 1;
        score = -_negamax(next, depth - 1, -infinity, -alpha, 1);
      }
      if (_exhausted) return null;
      if (score > best) best = score;
      scored.add((code, score));
    }
    final kept = [
      for (final (i, (code, score)) in scored.indexed)
        if (score >= best - margin) (i, code, score),
    ]..sort((a, b) => b.$3 != a.$3 ? b.$3 - a.$3 : a.$1 - b.$1);
    return [for (final (_, code, score) in kept) (code, score)];
  }

  bool get _exhausted => _limited && _nodes > maxNodes;

  int _negamax(Position p, int depth, int alpha, int beta, int ply) {
    _nodes++;
    if (_exhausted) return 0;
    if (p._legalCodes.isEmpty) return p.isCheck ? ply - mateScore : 0;
    if (p.isInsufficientMaterial || p.isFiftyMoveRule) return 0;
    if (depth == 0) return _quiesce(p, alpha, beta, ply);
    var a = alpha;
    for (final code in p._ordered(p._legalCodes)) {
      final next = p._playCode(code);
      // The reply may repeat too; deeper checks would cost a key per node.
      final score =
          ply == 1 && _drawn.isNotEmpty && _drawn.contains(next.repetitionKey)
          ? 0
          : -_negamax(next, depth - 1, -beta, -a, ply + 1);
      if (score >= beta) return score;
      if (score > a) a = score;
    }
    return a;
  }

  /// Plays out captures so a piece hanging at the horizon is seen.
  int _quiesce(Position p, int alpha, int beta, int ply) {
    final stand = p._evaluate();
    if (stand >= beta) return stand;
    var a = stand > alpha ? stand : alpha;
    final noisy = [
      for (final c in p._legalCodes)
        if (p._board[(c >> 6) & 63] != 0 || (c >> 12) & 7 == _queen) c,
    ];
    for (final code in p._ordered(noisy)) {
      _nodes++;
      if (_exhausted) return 0;
      final next = p._playCode(code);
      final score = next._legalCodes.isEmpty
          ? (next.isCheck ? mateScore - ply - 1 : 0)
          : -_quiesce(next, -beta, -a, ply + 1);
      if (score >= beta) return score;
      if (score > a) a = score;
    }
    return a;
  }
}

/// Centipawn values by piece code (empty, pawn … king).
const List<int> _values = [0, 100, 320, 330, 500, 900, 0];

extension on Position {
  /// [codes] with promotions and good captures first.
  List<int> _ordered(List<int> codes) {
    int gain(int code) {
      final victim = _board[(code >> 6) & 63] & 7;
      final promo = _values[(code >> 12) & 7];
      if (victim == 0) return promo;
      // Most valuable victim, then least valuable attacker.
      return promo + _values[victim] * 10 - _values[_board[code & 63] & 7];
    }

    final keyed = [for (final (i, c) in codes.indexed) (gain(c), i, c)]
      ..sort((a, b) => a.$1 != b.$1 ? b.$1 - a.$1 : a.$2 - b.$2);
    return [for (final (_, _, c) in keyed) c];
  }

  /// Static evaluation for the side to move: material, centre, pawn
  /// advance, king shelter, and driving a lone king to the edge.
  int _evaluate() {
    final files = size.files;
    final ranks = size.ranks;
    var white = 0;
    var black = 0;
    var whiteForce = 0;
    var blackForce = 0;
    for (var sq = 0; sq < _board.length; sq++) {
      final code = _board[sq];
      if (code == 0) continue;
      final type = code & 7;
      final isWhite = code & _blackBit == 0;
      final rank = sq ~/ files;
      final advance = isWhite ? rank : ranks - 1 - rank;
      // 0 at the rim, larger towards the centre.
      final centre = _toRim(sq % files, files) + _toRim(rank, ranks);
      final bonus = switch (type) {
        _pawn => advance * 6 + centre * 3,
        _knight => centre * 8,
        _bishop => centre * 4 + (advance > 0 ? 10 : 0),
        _rook => advance == ranks - 2 ? 20 : 0,
        _queen => centre * 2,
        _ => 0,
      };
      final value = _values[type] + bonus;
      if (isWhite) {
        white += value;
        if (type != _king) whiteForce += _values[type];
      } else {
        black += value;
        if (type != _king) blackForce += _values[type];
      }
    }
    if (_whiteKing >= 0 && _blackKing >= 0) {
      white += _kingTerm(_whiteKing, _blackKing, whiteForce, blackForce, true);
      black += _kingTerm(_blackKing, _whiteKing, blackForce, whiteForce, false);
    }
    return sideToMove == Side.white ? white - black : black - white;
  }

  int _kingTerm(int own, int other, int force, int enemyForce, bool isWhite) {
    final files = size.files;
    final ranks = size.ranks;
    if (enemyForce == 0 && force >= 500) {
      // Mop-up: push the lone king to the rim and bring ours closer.
      final rim = _toRim(other % files, files) + _toRim(other ~/ files, ranks);
      final distance =
          (own % files - other % files).abs() +
          (own ~/ files - other ~/ files).abs();
      return -rim * 20 - distance * 8;
    }
    final centre = _toRim(own % files, files) + _toRim(own ~/ files, ranks);
    if (enemyForce < 1400) return centre * 6;
    final advance = isWhite ? own ~/ files : ranks - 1 - own ~/ files;
    return -centre * 8 - advance * 12;
  }
}

int _toRim(int i, int n) => i < n - 1 - i ? i : n - 1 - i;
