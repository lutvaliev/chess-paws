import 'dart:typed_data';

/// Precomputed move tables for one board size. Internal to the chess core.
///
/// Squares are indexed `rank * files + file`.
final class Geometry {
  Geometry._(this.files, this.ranks) {
    final n = files * ranks;
    for (var dir = 0; dir < 8; dir++) {
      rays.add([
        for (var sq = 0; sq < n; sq++)
          _walk(sq, _dirs[dir][0], _dirs[dir][1], sliding: true),
      ]);
    }
    for (var sq = 0; sq < n; sq++) {
      knight.add(_jumps(sq, _knightJumps));
      king.add(_jumps(sq, _dirs));
      whitePawnAttacks.add(
        _jumps(sq, const [
          [-1, 1],
          [1, 1],
        ]),
      );
      blackPawnAttacks.add(
        _jumps(sq, const [
          [-1, -1],
          [1, -1],
        ]),
      );
    }
  }

  /// Returns the (cached) geometry for a board size.
  factory Geometry.of(int files, int ranks) =>
      _cache.putIfAbsent(files * 16 + ranks, () => Geometry._(files, ranks));

  static final Map<int, Geometry> _cache = {};

  /// Directions 0–3 are orthogonal (rook), 4–7 diagonal (bishop).
  static const List<List<int>> _dirs = [
    [0, 1],
    [0, -1],
    [1, 0],
    [-1, 0],
    [1, 1],
    [1, -1],
    [-1, 1],
    [-1, -1],
  ];

  static const List<List<int>> _knightJumps = [
    [1, 2],
    [2, 1],
    [2, -1],
    [1, -2],
    [-1, -2],
    [-2, -1],
    [-2, 1],
    [-1, 2],
  ];

  /// Number of files.
  final int files;

  /// Number of ranks.
  final int ranks;

  /// `rays[dir][sq]`: squares reached sliding from `sq` in direction `dir`,
  /// nearest first.
  final List<List<Uint8List>> rays = [];

  /// Knight targets per square.
  final List<Uint8List> knight = [];

  /// King targets per square.
  final List<Uint8List> king = [];

  /// Squares a white pawn on a square attacks (equivalently: squares from
  /// which a black pawn attacks that square).
  final List<Uint8List> whitePawnAttacks = [];

  /// Squares a black pawn on a square attacks (equivalently: squares from
  /// which a white pawn attacks that square).
  final List<Uint8List> blackPawnAttacks = [];

  Uint8List _walk(int sq, int df, int dr, {required bool sliding}) {
    final out = <int>[];
    var f = sq % files + df;
    var r = sq ~/ files + dr;
    while (f >= 0 && f < files && r >= 0 && r < ranks) {
      out.add(r * files + f);
      if (!sliding) break;
      f += df;
      r += dr;
    }
    return Uint8List.fromList(out);
  }

  Uint8List _jumps(int sq, List<List<int>> deltas) => Uint8List.fromList([
    for (final d in deltas) ..._walk(sq, d[0], d[1], sliding: false),
  ]);
}
