// Independent, deliberately naive reference move generator for boards other
// than 8×8 (the pub.dev `chess` oracle only knows 8×8). Random positions on
// random board sizes (3–8 × 3–8, square and rectangular, with and without
// kings) are compared against the engine, then random playouts continue the
// comparison move by move.
import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

const _orth = [(0, 1), (0, -1), (1, 0), (-1, 0)];
const _diag = [(1, 1), (1, -1), (-1, 1), (-1, -1)];
const _knightDeltas = [
  (1, 2),
  (2, 1),
  (2, -1),
  (1, -2),
  (-1, -2),
  (-2, -1),
  (-2, 1),
  (-1, 2),
];

class _Ref {
  _Ref(this.size, this.board, this.side, {required this.doubleStep});

  final BoardSize size;
  final Map<Square, Piece> board;
  final Side side;
  final bool doubleStep;

  bool _on(int f, int r) =>
      f >= 0 && r >= 0 && f < size.files && r < size.ranks;

  /// Squares attacked by the piece on [from] (pawns: diagonals only).
  Set<Square> attacks(Square from, Map<Square, Piece> b) {
    final piece = b[from]!;
    final out = <Square>{};
    void jumps(List<(int, int)> deltas) {
      for (final (df, dr) in deltas) {
        final f = from.file + df;
        final r = from.rank + dr;
        if (_on(f, r)) out.add(Square(f, r));
      }
    }

    void slides(List<(int, int)> dirs) {
      for (final (df, dr) in dirs) {
        var f = from.file + df;
        var r = from.rank + dr;
        while (_on(f, r)) {
          final s = Square(f, r);
          out.add(s);
          if (b.containsKey(s)) break;
          f += df;
          r += dr;
        }
      }
    }

    switch (piece.type) {
      case PieceType.pawn:
        final dr = piece.side == Side.white ? 1 : -1;
        jumps([(-1, dr), (1, dr)]);
      case PieceType.knight:
        jumps(_knightDeltas);
      case PieceType.king:
        jumps([..._orth, ..._diag]);
      case PieceType.bishop:
        slides(_diag);
      case PieceType.rook:
        slides(_orth);
      case PieceType.queen:
        slides([..._orth, ..._diag]);
    }
    return out;
  }

  bool attacked(Square target, Side by, Map<Square, Piece> b) {
    for (final e in b.entries) {
      if (e.value.side == by && attacks(e.key, b).contains(target)) {
        return true;
      }
    }
    return false;
  }

  Square? king(Side s, Map<Square, Piece> b) {
    for (final e in b.entries) {
      if (e.value == Piece(s, PieceType.king)) return e.key;
    }
    return null;
  }

  Map<Square, Piece> apply(Move m) {
    final next = Map<Square, Piece>.of(board);
    final piece = next.remove(m.from)!;
    next[m.to] = m.promotion == null ? piece : Piece(piece.side, m.promotion!);
    return next;
  }

  List<Move> pseudo() {
    final out = <Move>[];
    final last = side == Side.white ? size.ranks - 1 : 0;
    for (final e in board.entries) {
      if (e.value.side != side) continue;
      final from = e.key;
      void add(Square to) {
        if (e.value.type == PieceType.pawn && to.rank == last) {
          for (final t in PieceType.promotionTypes) {
            out.add(Move(from, to, promotion: t));
          }
        } else {
          out.add(Move(from, to));
        }
      }

      if (e.value.type == PieceType.pawn) {
        final dr = side == Side.white ? 1 : -1;
        final start = side == Side.white ? 1 : size.ranks - 2;
        final r1 = from.rank + dr;
        if (_on(from.file, r1) && !board.containsKey(Square(from.file, r1))) {
          add(Square(from.file, r1));
          final r2 = r1 + dr;
          if (doubleStep &&
              from.rank == start &&
              _on(from.file, r2) &&
              r2 != last &&
              !board.containsKey(Square(from.file, r2))) {
            out.add(Move(from, Square(from.file, r2)));
          }
        }
        for (final t in attacks(from, board)) {
          final victim = board[t];
          if (victim != null &&
              victim.side != side &&
              victim.type != PieceType.king) {
            add(t);
          }
        }
      } else {
        for (final t in attacks(from, board)) {
          final victim = board[t];
          // Kings are never capturable (engine rule, see Position docs).
          if (victim == null ||
              (victim.side != side && victim.type != PieceType.king)) {
            add(t);
          }
        }
      }
    }
    return out;
  }

  List<Move> legal() => [
    for (final m in pseudo())
      if (_safe(m)) m,
  ];

  bool _safe(Move m) {
    final next = apply(m);
    final k = king(side, next);
    return k == null || !attacked(k, side.opposite, next);
  }

  bool get inCheck {
    final k = king(side, board);
    return k != null && attacked(k, side.opposite, board);
  }

  /// Whether the engine should accept this placement with [side] to move.
  bool get valid {
    var wk = 0;
    var bk = 0;
    for (final e in board.entries) {
      if (e.value.type == PieceType.king) {
        e.value.side == Side.white ? wk++ : bk++;
      }
      if (e.value.type == PieceType.pawn) {
        final last = e.value.side == Side.white ? size.ranks - 1 : 0;
        if (e.key.rank == last) return false;
      }
    }
    if (wk > 1 || bk > 1) return false;
    final waiting = king(side.opposite, board);
    return waiting == null || !attacked(waiting, side, board);
  }
}

Set<String> _set(Iterable<Move> moves) => {for (final m in moves) m.uci};

void main() {
  test('random small/rectangular positions match the reference', () {
    final random = Random(20261217);
    const types = PieceType.values;
    var compared = 0;
    var plies = 0;
    var rejected = 0;
    for (var i = 0; i < 1500; i++) {
      final files = 3 + random.nextInt(6);
      final ranks = 3 + random.nextInt(6);
      if (files == 8 && ranks == 8) continue;
      final size = BoardSize(files, ranks);
      final all = size.squares.toList()..shuffle(random);
      final count = 1 + random.nextInt(min(8, all.length - 1));
      final pieces = <Square, Piece>{};
      // Half the positions get one king per side (if the dice agree).
      final withKings = random.nextBool();
      for (var k = 0; k < count; k++) {
        final side = random.nextBool() ? Side.white : Side.black;
        var type = types[random.nextInt(types.length)];
        if (type == PieceType.king && !withKings) type = PieceType.rook;
        pieces[all[k]] = Piece(side, type);
      }
      final side = random.nextBool() ? Side.white : Side.black;
      final doubleStep = random.nextBool();
      final rules = RuleSet.small.copyWith(allowPawnDoubleStep: doubleStep);
      final ref = _Ref(size, pieces, side, doubleStep: doubleStep);
      Position p;
      try {
        p = Position.fromPieces(
          size: size,
          pieces: pieces,
          sideToMove: side,
          rules: rules,
        );
      } on PositionException {
        rejected++;
        expect(ref.valid, isFalse, reason: 'rejected valid $pieces on $size');
        continue;
      }
      expect(ref.valid, isTrue, reason: 'accepted invalid ${p.toFen()}');

      // Random playout, comparing at every ply.
      var current = p;
      var r = ref;
      for (var ply = 0; ply < 30; ply++) {
        final fen = current.toFen();
        compared++;
        expect(_set(current.legalMoves), _set(r.legal()), reason: fen);
        expect(current.isCheck, r.inCheck, reason: fen);
        // FEN round-trip on every board size.
        expect(Position.fromFen(fen, rules: rules), current, reason: fen);
        // "Where can it go?" for every piece, both sides.
        for (final s in current.pieces.keys) {
          final owner = current.pieceAt(s)!.side;
          final flipped = _Ref(
            size,
            r.board,
            owner,
            doubleStep: doubleStep,
          );
          expect(
            current.reachableSquares(s),
            {
              for (final m in flipped.legal())
                if (m.from == s) m.to,
            },
            reason: '$fen reachable from $s',
          );
        }
        if (current.legalMoves.isEmpty) break;
        final move =
            current.legalMoves[random.nextInt(current.legalMoves.length)];
        current = current.play(move);
        r = _Ref(size, r.apply(move), r.side.opposite, doubleStep: doubleStep);
        plies++;
      }
    }
    // Sanity: the generator really exercised the engine.
    expect(compared, greaterThan(3000));
    expect(plies, greaterThan(2000));
    expect(rejected, greaterThan(10));
  });
}
