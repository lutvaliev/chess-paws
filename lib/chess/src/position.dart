// All classes here are deeply immutable (final fields only); the lint cannot
// see that without package:meta, which lib/chess does not depend on.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'dart:typed_data';

import 'package:chess_paws/chess/src/exceptions.dart';
import 'package:chess_paws/chess/src/geometry.dart';
import 'package:chess_paws/chess/src/move.dart';
import 'package:chess_paws/chess/src/rules.dart';
import 'package:chess_paws/chess/src/types.dart';

part 'fen.dart';
part 'mate.dart';
part 'perft.dart';
part 'search.dart';

// Piece codes in the internal board: type 1..6 (+8 for black), 0 = empty.
const int _pawn = 1;
const int _knight = 2;
const int _bishop = 3;
const int _rook = 4;
const int _queen = 5;
const int _king = 6;
const int _blackBit = 8;

// Internal move code: from | to << 6 | promoType << 12 | flag << 15.
const int _flagNone = 0;
const int _flagDouble = 1;
const int _flagEnPassant = 2;
const int _flagCastle = 3;

int _encode(int from, int to, [int promo = 0, int flag = _flagNone]) =>
    from | (to << 6) | (promo << 12) | (flag << 15);

int _codeOf(Piece piece) =>
    (piece.type.index + 1) | (piece.side == Side.black ? _blackBit : 0);

Piece _pieceOf(int code) => Piece(
  code & _blackBit != 0 ? Side.black : Side.white,
  PieceType.values[(code & 7) - 1],
);

/// An immutable chess position on a board of any supported size.
///
/// All operations that change the position ([play], [withSideToMove]) return
/// a new instance, so positions can be shared freely (undo, search, isolates).
///
/// Kings are optional (D-004): a side without a king is never in check and
/// all its pseudo-legal moves are legal. A side may have at most one king.
/// A king is never capturable: moves onto a king's square are never
/// generated (this matters only for sandbox positions, see
/// [withSideToMove] / [playKeepingTurn]).
///
/// Squares off the board: methods taking a [Square] throw [ArgumentError]
/// ([pieceAt], [legalMovesFrom], [movesForPieceAt], [reachableSquares],
/// [attackersOf], [isAttacked], [attacksFrom]); move queries return
/// `false` ([isLegal], [needsPromotionChoice]); [play], [playKeepingTurn]
/// and [describe] throw [IllegalMoveException].
//
// Stage 5: the AI search will add an int-coded move API (generate codes,
// make/unmake on a scratch board) and incremental Zobrist keys here.
final class Position {
  Position._({
    required this.size,
    required this.rules,
    required Uint8List board,
    required this.sideToMove,
    required int castling,
    required int epSquare,
    required this.halfmoveClock,
    required this.fullmoveNumber,
    required int whiteKing,
    required int blackKing,
    required Geometry geometry,
  }) : _board = board,
       _castling = castling,
       _ep = epSquare,
       _whiteKing = whiteKing,
       _blackKing = blackKing,
       _geo = geometry;

  /// The standard starting position.
  factory Position.initial() => Position.fromFen(standardFen);

  /// Parses a FEN string (see the library documentation for the format,
  /// including small boards). Throws [FenException] on any error.
  ///
  /// [rules] defaults to [RuleSet.defaultFor] the parsed board size. If the
  /// rules disable castling or en passant, those FEN fields are accepted but
  /// dropped.
  factory Position.fromFen(String fen, {RuleSet? rules}) =>
      _parseFen(fen, rules);

  /// Builds a position from a map of pieces, e.g. for mini-games.
  ///
  /// No castling rights and no en-passant square. Throws
  /// [PositionException] if a square is off the board or the position is
  /// invalid.
  factory Position.fromPieces({
    required BoardSize size,
    required Map<Square, Piece> pieces,
    Side sideToMove = Side.white,
    RuleSet? rules,
    int halfmoveClock = 0,
    int fullmoveNumber = 1,
  }) {
    final board = Uint8List(size.squareCount);
    for (final entry in pieces.entries) {
      if (!size.contains(entry.key)) {
        throw PositionException('${entry.key} is not on a $size board');
      }
      board[entry.key.rank * size.files + entry.key.file] = _codeOf(
        entry.value,
      );
    }
    if (halfmoveClock < 0 ||
        fullmoveNumber < 1 ||
        halfmoveClock > maxClockValue ||
        fullmoveNumber > maxClockValue) {
      throw const PositionException('Invalid move counters');
    }
    return Position._validated(
      size: size,
      rules: rules ?? RuleSet.defaultFor(size),
      board: board,
      sideToMove: sideToMove,
      castling: 0,
      epSquare: -1,
      halfmoveClock: halfmoveClock,
      fullmoveNumber: fullmoveNumber,
      fail: PositionException.new,
    );
  }

  factory Position._validated({
    required BoardSize size,
    required RuleSet rules,
    required Uint8List board,
    required Side sideToMove,
    required int castling,
    required int epSquare,
    required int halfmoveClock,
    required int fullmoveNumber,
    required PositionException Function(String) fail,
  }) {
    var whiteKing = -1;
    var blackKing = -1;
    for (var sq = 0; sq < board.length; sq++) {
      final code = board[sq];
      if (code == 0) continue;
      final rank = sq ~/ size.files;
      final black = code & _blackBit != 0;
      switch (code & 7) {
        case _king:
          if (black) {
            if (blackKing >= 0) throw fail('Black has more than one king');
            blackKing = sq;
          } else {
            if (whiteKing >= 0) throw fail('White has more than one king');
            whiteKing = sq;
          }
        case _pawn:
          final lastRank = black ? 0 : size.ranks - 1;
          final firstRank = black ? size.ranks - 1 : 0;
          if (rank == lastRank || (size.isStandard && rank == firstRank)) {
            throw fail('Pawn on an impossible rank');
          }
      }
    }
    final position = Position._(
      geometry: Geometry.of(size.files, size.ranks),
      size: size,
      rules: rules,
      board: board,
      sideToMove: sideToMove,
      castling: castling,
      epSquare: epSquare,
      halfmoveClock: halfmoveClock,
      fullmoveNumber: fullmoveNumber,
      whiteKing: whiteKing,
      blackKing: blackKing,
    );
    final waiting = sideToMove.opposite;
    final waitingKing = position._kingIndex(waiting);
    if (waitingKing >= 0 &&
        position._isAttacked(board, waitingKing, sideToMove)) {
      throw fail('The side not to move is in check');
    }
    return position;
  }

  /// Largest accepted halfmove clock / fullmove number. Values reached by
  /// playing moves saturate here, so positions always round-trip via FEN.
  static const int maxClockValue = 1000000;

  /// FEN of the standard starting position.
  static const String standardFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  /// Board dimensions.
  final BoardSize size;

  /// Optional rules in effect.
  final RuleSet rules;

  /// Side whose turn it is.
  final Side sideToMove;

  /// Half-moves since the last capture or pawn move (fifty-move rule).
  final int halfmoveClock;

  /// Full-move number, starting at 1, incremented after Black moves.
  final int fullmoveNumber;

  final Uint8List _board;
  final int _castling;
  final int _ep;
  final int _whiteKing;
  final int _blackKing;
  final Geometry _geo;

  // ---------------------------------------------------------------------
  // Construction helpers
  // ---------------------------------------------------------------------

  // ---------------------------------------------------------------------
  // Squares and pieces
  // ---------------------------------------------------------------------

  int _index(Square square) {
    if (!size.contains(square)) {
      throw ArgumentError.value(square, 'square', 'not on a $size board');
    }
    return square.rank * size.files + square.file;
  }

  Square _square(int index) => Square(index % size.files, index ~/ size.files);

  int _kingIndex(Side side) => side == Side.white ? _whiteKing : _blackKing;

  /// The piece on [square], or `null` if it is empty.
  /// Throws [ArgumentError] if [square] is not on the board.
  Piece? pieceAt(Square square) {
    final code = _board[_index(square)];
    return code == 0 ? null : _pieceOf(code);
  }

  /// All pieces on the board.
  Map<Square, Piece> get pieces => {
    for (var i = 0; i < _board.length; i++)
      if (_board[i] != 0) _square(i): _pieceOf(_board[i]),
  };

  /// The square of [side]'s king, or `null` if it has none.
  Square? kingOf(Side side) {
    final index = _kingIndex(side);
    return index < 0 ? null : _square(index);
  }

  /// Whether [side] has a king (check rules apply only then).
  bool hasKing(Side side) => _kingIndex(side) >= 0;

  /// Remaining castling rights.
  CastlingRights get castlingRights => CastlingRights(
    whiteKingSide: _castling & 1 != 0,
    whiteQueenSide: _castling & 2 != 0,
    blackKingSide: _castling & 4 != 0,
    blackQueenSide: _castling & 8 != 0,
  );

  /// En-passant target square (set after any double step on 8×8 with en
  /// passant enabled), or `null`.
  Square? get enPassantSquare => _ep < 0 ? null : _square(_ep);

  // ---------------------------------------------------------------------
  // Attacks
  // ---------------------------------------------------------------------

  bool _isAttacked(Uint8List board, int sq, Side by) {
    final g = _geo;
    final bits = by == Side.black ? _blackBit : 0;
    final knight = _knight | bits;
    for (final t in g.knight[sq]) {
      if (board[t] == knight) return true;
    }
    final king = _king | bits;
    for (final t in g.king[sq]) {
      if (board[t] == king) return true;
    }
    final pawn = _pawn | bits;
    final pawnSources = by == Side.white
        ? g.blackPawnAttacks[sq]
        : g.whitePawnAttacks[sq];
    for (final t in pawnSources) {
      if (board[t] == pawn) return true;
    }
    final queen = _queen | bits;
    final rook = _rook | bits;
    final bishop = _bishop | bits;
    for (var dir = 0; dir < 8; dir++) {
      final slider = dir < 4 ? rook : bishop;
      for (final t in g.rays[dir][sq]) {
        final p = board[t];
        if (p == 0) continue;
        if (p == slider || p == queen) return true;
        break;
      }
    }
    return false;
  }

  /// Squares of [by]'s pieces that attack [square], sorted a1, b1, ..., a2.
  /// Useful for "how many threats" mini-games.
  ///
  /// Pure geometry: ignores whose turn it is and pins, and does not x-ray
  /// (a queen behind a rook on the same line is not counted).
  List<Square> attackersOf(Square square, Side by) {
    final sq = _index(square);
    final result = <int>[];
    final g = _geo;
    final bits = by == Side.black ? _blackBit : 0;
    void scan(List<int> from, int code) {
      for (final t in from) {
        if (_board[t] == code) result.add(t);
      }
    }

    scan(g.knight[sq], _knight | bits);
    scan(g.king[sq], _king | bits);
    scan(
      by == Side.white ? g.blackPawnAttacks[sq] : g.whitePawnAttacks[sq],
      _pawn | bits,
    );
    for (var dir = 0; dir < 8; dir++) {
      final slider = (dir < 4 ? _rook : _bishop) | bits;
      for (final t in g.rays[dir][sq]) {
        final p = _board[t];
        if (p == 0) continue;
        if (p == slider || p == (_queen | bits)) result.add(t);
        break;
      }
    }
    result.sort();
    return [for (final i in result) _square(i)];
  }

  /// Whether any of [by]'s pieces attacks [square].
  bool isAttacked(Square square, Side by) =>
      _isAttacked(_board, _index(square), by);

  /// Squares attacked by the piece on [square] (pawns: diagonals only),
  /// including squares occupied by either side. Empty if no piece.
  ///
  /// Pure geometry: ignores pins and does not x-ray through pieces.
  Set<Square> attacksFrom(Square square) {
    final sq = _index(square);
    final code = _board[sq];
    final g = _geo;
    final out = <int>[];
    switch (code & 7) {
      case _pawn:
        out.addAll(
          code & _blackBit == 0
              ? g.whitePawnAttacks[sq]
              : g.blackPawnAttacks[sq],
        );
      case _knight:
        out.addAll(g.knight[sq]);
      case _king:
        out.addAll(g.king[sq]);
      case _bishop:
      case _rook:
      case _queen:
        final type = code & 7;
        for (var dir = 0; dir < 8; dir++) {
          if (dir < 4 && type == _bishop) continue;
          if (dir >= 4 && type == _rook) continue;
          for (final t in g.rays[dir][sq]) {
            out.add(t);
            if (_board[t] != 0) break;
          }
        }
    }
    return {for (final i in out) _square(i)};
  }

  // ---------------------------------------------------------------------
  // Move generation
  // ---------------------------------------------------------------------

  late final List<int> _legalCodes = _generateLegal();

  void _addPawnMoves(List<int> out, int from, int to, int lastRank, int flag) {
    if (to ~/ size.files == lastRank) {
      for (final promo in const [_queen, _rook, _bishop, _knight]) {
        out.add(_encode(from, to, promo));
      }
    } else {
      out.add(_encode(from, to, 0, flag));
    }
  }

  void _generatePseudo(List<int> out) {
    final board = _board;
    final g = _geo;
    final files = size.files;
    final white = sideToMove == Side.white;
    final us = white ? 0 : _blackBit;
    final dir = white ? files : -files;
    final lastRank = white ? size.ranks - 1 : 0;
    final startRank = white ? 1 : size.ranks - 2;
    final doubleStep = rules.allowPawnDoubleStep && size.ranks >= 5;

    for (var sq = 0; sq < board.length; sq++) {
      final code = board[sq];
      if (code == 0 || code & _blackBit != us) continue;
      switch (code & 7) {
        case _pawn:
          final one = sq + dir;
          if (board[one] == 0) {
            _addPawnMoves(out, sq, one, lastRank, _flagNone);
            final two = one + dir;
            if (doubleStep && sq ~/ files == startRank && board[two] == 0) {
              out.add(_encode(sq, two, 0, _flagDouble));
            }
          }
          for (final t
              in white ? g.whitePawnAttacks[sq] : g.blackPawnAttacks[sq]) {
            final target = board[t];
            if (target != 0) {
              if (target & _blackBit != us && target & 7 != _king) {
                _addPawnMoves(out, sq, t, lastRank, _flagNone);
              }
            } else if (t == _ep) {
              out.add(_encode(sq, t, 0, _flagEnPassant));
            }
          }
        case _knight:
          _addJumps(out, sq, g.knight[sq], us);
        case _king:
          _addJumps(out, sq, g.king[sq], us);
          if (_castling != 0) _addCastling(out, sq);
        case _bishop:
          _addSlides(out, sq, 4, 8, us);
        case _rook:
          _addSlides(out, sq, 0, 4, us);
        case _queen:
          _addSlides(out, sq, 0, 8, us);
      }
    }
  }

  void _addJumps(List<int> out, int from, List<int> targets, int us) {
    for (final t in targets) {
      final p = _board[t];
      if (p == 0 || (p & _blackBit != us && p & 7 != _king)) {
        out.add(_encode(from, t));
      }
    }
  }

  void _addSlides(List<int> out, int from, int dirStart, int dirEnd, int us) {
    for (var dir = dirStart; dir < dirEnd; dir++) {
      for (final t in _geo.rays[dir][from]) {
        final p = _board[t];
        if (p == 0) {
          out.add(_encode(from, t));
        } else {
          if (p & _blackBit != us && p & 7 != _king) {
            out.add(_encode(from, t));
          }
          break;
        }
      }
    }
  }

  void _addCastling(List<int> out, int kingSq) {
    // Rights are only ever set on 8×8 with the king on e1/e8 and the
    // matching rook in its corner, so only emptiness and attacks remain.
    final white = sideToMove == Side.white;
    final base = white ? 0 : 56;
    if (kingSq != base + 4) return;
    final them = sideToMove.opposite;
    final kingSide = white ? 1 : 4;
    final queenSide = white ? 2 : 8;
    final b = _board;
    bool safe(int sq) => !_isAttacked(b, sq, them);
    if (_castling & kingSide != 0 &&
        b[base + 5] == 0 &&
        b[base + 6] == 0 &&
        safe(base + 4) &&
        safe(base + 5) &&
        safe(base + 6)) {
      out.add(_encode(base + 4, base + 6, 0, _flagCastle));
    }
    if (_castling & queenSide != 0 &&
        b[base + 3] == 0 &&
        b[base + 2] == 0 &&
        b[base + 1] == 0 &&
        safe(base + 4) &&
        safe(base + 3) &&
        safe(base + 2)) {
      out.add(_encode(base + 4, base + 2, 0, _flagCastle));
    }
  }

  List<int> _generateLegal() {
    final pseudo = <int>[];
    _generatePseudo(pseudo);
    final ownKing = _kingIndex(sideToMove);
    if (ownKing < 0) return pseudo;
    final them = sideToMove.opposite;
    final scratch = Uint8List.fromList(_board);
    final pawnDir = sideToMove == Side.white ? size.files : -size.files;
    final legal = <int>[];
    for (final m in pseudo) {
      final flag = m >> 15;
      if (flag == _flagCastle) {
        legal.add(m); // Safety already verified during generation.
        continue;
      }
      final from = m & 63;
      final to = (m >> 6) & 63;
      final moved = scratch[from];
      final captured = scratch[to];
      scratch[to] = moved;
      scratch[from] = 0;
      var victimSq = -1;
      var victim = 0;
      if (flag == _flagEnPassant) {
        victimSq = to - pawnDir;
        victim = scratch[victimSq];
        scratch[victimSq] = 0;
      }
      final kingSq = moved & 7 == _king ? to : ownKing;
      if (!_isAttacked(scratch, kingSq, them)) legal.add(m);
      scratch[from] = moved;
      scratch[to] = captured;
      if (victimSq >= 0) scratch[victimSq] = victim;
    }
    return legal;
  }

  Move _moveOf(int code) {
    final promo = (code >> 12) & 7;
    return Move(
      _square(code & 63),
      _square((code >> 6) & 63),
      promotion: promo == 0 ? null : PieceType.values[promo - 1],
    );
  }

  int? _codeFor(Move move) {
    if (!size.contains(move.from) || !size.contains(move.to)) return null;
    final from = _index(move.from);
    final to = _index(move.to);
    final promo = move.promotion == null ? 0 : move.promotion!.index + 1;
    for (final code in _legalCodes) {
      if (code & 63 == from &&
          (code >> 6) & 63 == to &&
          (code >> 12) & 7 == promo) {
        return code;
      }
    }
    return null;
  }

  /// All legal moves for the side to move.
  late final List<Move> legalMoves = List.unmodifiable(
    _legalCodes.map(_moveOf),
  );

  /// Legal moves of the piece on [from] (empty if it is not the side to
  /// move's piece).
  List<Move> legalMovesFrom(Square from) {
    final index = _index(from);
    return [
      for (final code in _legalCodes)
        if (code & 63 == index) _moveOf(code),
    ];
  }

  /// Whether [move] is legal here (`false` for squares off the board).
  bool isLegal(Move move) => _codeFor(move) != null;

  /// Whether moving from [from] to [to] is a legal pawn promotion, i.e. the
  /// UI must ask which piece to promote to. `false` if there is no such
  /// legal move or a square is off the board.
  bool needsPromotionChoice(Square from, Square to) {
    if (!size.contains(from) || !size.contains(to)) return false;
    final f = _index(from);
    final t = _index(to);
    return _legalCodes.any(
      (c) => c & 63 == f && (c >> 6) & 63 == t && (c >> 12) & 7 != 0,
    );
  }

  /// Moves of the piece on [square] as if it were its owner's turn
  /// ("where can it go?"). Empty if the square is empty. Never includes a
  /// move onto a king's square.
  List<Move> movesForPieceAt(Square square) {
    final piece = pieceAt(square);
    if (piece == null) return const [];
    return withSideToMove(piece.side).legalMovesFrom(square);
  }

  /// Destination squares of [movesForPieceAt] (promotions collapsed).
  /// Never contains a square occupied by a king.
  Set<Square> reachableSquares(Square square) => {
    for (final move in movesForPieceAt(square)) move.to,
  };

  /// A copy with [side] to move. The en-passant square is cleared if the
  /// side changes. Intended for mini-games and analysis; the result is not
  /// validated (the side now not to move may be in check), so such sandbox
  /// positions may be rejected when their [toFen] output is parsed again.
  Position withSideToMove(Side side) {
    if (side == sideToMove) return this;
    return Position._(
      geometry: _geo,
      size: size,
      rules: rules,
      board: _board,
      sideToMove: side,
      castling: _castling,
      epSquare: -1,
      halfmoveClock: halfmoveClock,
      fullmoveNumber: fullmoveNumber,
      whiteKing: _whiteKing,
      blackKing: _blackKing,
    );
  }

  // ---------------------------------------------------------------------
  // Playing moves
  // ---------------------------------------------------------------------

  int _requireCode(Move move) {
    final code = _codeFor(move);
    if (code == null) throw IllegalMoveException(move.uci, toFen());
    return code;
  }

  /// Plays a legal [move] and returns the resulting position.
  /// Throws [IllegalMoveException] if the move is not legal.
  Position play(Move move) => _playCode(_requireCode(move));

  /// Parses and plays a UCI move. Throws [IllegalMoveException] if the
  /// string is malformed or the move illegal.
  Position playUci(String uci) {
    final move = Move.tryParseUci(uci);
    if (move == null) throw IllegalMoveException(uci, toFen());
    return play(move);
  }

  /// One-sided play for lessons and mini-games: plays a legal [move] (same
  /// legality as [play]) but the same side stays to move. The halfmove
  /// clock is updated as usual, the fullmove number increases by one per
  /// move, castling rights are updated and no en-passant square is set.
  ///
  /// The opponent is never asked to move, so it may be left in check; kings
  /// can still never be captured. Throws [IllegalMoveException].
  Position playKeepingTurn(Move move) =>
      _playCode(_requireCode(move), keepTurn: true);

  /// Metadata about a legal [move] for the board UI (animations, sounds).
  /// Throws [IllegalMoveException] if the move is not legal.
  MoveInfo describe(Move move) {
    final code = _requireCode(move);
    final from = code & 63;
    final to = (code >> 6) & 63;
    final flag = code >> 15;
    final mover = sideToMove;
    var capturedSq = to;
    if (flag == _flagEnPassant) {
      capturedSq = mover == Side.white ? to - size.files : to + size.files;
    }
    final captured = _board[capturedSq];
    final castle = flag == _flagCastle;
    final after = _playCode(code);
    final enemyKing = after._kingIndex(mover.opposite);
    return MoveInfo(
      move: move,
      piece: _pieceOf(_board[from]),
      capturedPiece: captured == 0 ? null : _pieceOf(captured),
      capturedSquare: captured == 0 ? null : _square(capturedSq),
      isEnPassant: flag == _flagEnPassant,
      isCastling: castle,
      rookFrom: castle ? _square(to > from ? from + 3 : from - 4) : null,
      rookTo: castle ? _square(to > from ? from + 1 : from - 1) : null,
      givesCheck:
          enemyKing >= 0 && after._isAttacked(after._board, enemyKing, mover),
    );
  }

  static int _castleMask(int sq) => switch (sq) {
    0 => ~2,
    4 => ~3,
    7 => ~1,
    56 => ~8,
    60 => ~12,
    63 => ~4,
    _ => ~0,
  };

  Position _playCode(int code, {bool keepTurn = false}) {
    final board = Uint8List.fromList(_board);
    final from = code & 63;
    final to = (code >> 6) & 63;
    final promo = (code >> 12) & 7;
    final flag = code >> 15;
    final white = sideToMove == Side.white;
    final moved = board[from];
    var captured = board[to];
    board[to] = promo != 0 ? promo | (moved & _blackBit) : moved;
    board[from] = 0;
    if (flag == _flagEnPassant) {
      final victim = white ? to - size.files : to + size.files;
      captured = board[victim];
      board[victim] = 0;
    } else if (flag == _flagCastle) {
      final rookFrom = to > from ? from + 3 : from - 4;
      final rookTo = to > from ? from + 1 : from - 1;
      board[rookTo] = board[rookFrom];
      board[rookFrom] = 0;
    }
    var castling = _castling;
    if (castling != 0) castling &= _castleMask(from) & _castleMask(to);
    var whiteKing = _whiteKing;
    var blackKing = _blackKing;
    if (moved & 7 == _king) {
      if (white) {
        whiteKing = to;
      } else {
        blackKing = to;
      }
    }
    // Kings are never captured (such moves are not generated), so the king
    // squares only change when a king moves.
    final halfmove = moved & 7 == _pawn || captured != 0
        ? 0
        : halfmoveClock + 1;
    final fullmove = keepTurn || !white ? fullmoveNumber + 1 : fullmoveNumber;
    return Position._(
      geometry: _geo,
      size: size,
      rules: rules,
      board: board,
      sideToMove: keepTurn ? sideToMove : sideToMove.opposite,
      castling: castling,
      epSquare:
          !keepTurn &&
              flag == _flagDouble &&
              size.isStandard &&
              rules.allowEnPassant
          ? (from + to) ~/ 2
          : -1,
      halfmoveClock: halfmove > maxClockValue ? maxClockValue : halfmove,
      fullmoveNumber: fullmove > maxClockValue ? maxClockValue : fullmove,
      whiteKing: whiteKing,
      blackKing: blackKing,
    );
  }

  // ---------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------

  /// Whether the side to move is in check (always `false` without a king).
  late final bool isCheck = () {
    final king = _kingIndex(sideToMove);
    return king >= 0 && _isAttacked(_board, king, sideToMove.opposite);
  }();

  /// Whether the side to move is checkmated.
  bool get isCheckmate => isCheck && _legalCodes.isEmpty;

  /// Whether the side to move has no legal move and is not in check.
  /// Also true for a side without a king that cannot move.
  bool get isStalemate => !isCheck && _legalCodes.isEmpty;

  /// Whether the fifty-move rule applies (100 half-moves without a capture
  /// or pawn move).
  bool get isFiftyMoveRule => halfmoveClock >= 100;

  /// Whether neither side can possibly checkmate.
  ///
  /// Only defined when both sides have a king (otherwise `false`).
  /// On 8×8: no pawns/rooks/queens, and either at most one minor piece in
  /// total or only bishops all on squares of one colour. On small boards:
  /// only the two kings remain.
  bool get isInsufficientMaterial {
    if (_whiteKing < 0 || _blackKing < 0) return false;
    var knights = 0;
    var darkBishops = 0;
    var lightBishops = 0;
    for (var sq = 0; sq < _board.length; sq++) {
      switch (_board[sq] & 7) {
        case 0:
        case _king:
          break;
        case _knight:
          knights++;
        case _bishop:
          if ((sq % size.files + sq ~/ size.files).isEven) {
            darkBishops++;
          } else {
            lightBishops++;
          }
        default:
          return false;
      }
    }
    final minors = knights + darkBishops + lightBishops;
    if (!size.isStandard) return minors == 0;
    if (minors <= 1) return true;
    return knights == 0 && (darkBishops == 0 || lightBishops == 0);
  }

  // ---------------------------------------------------------------------
  // Identity
  // ---------------------------------------------------------------------

  bool get _hasLegalEnPassant =>
      _ep >= 0 && _legalCodes.any((c) => c >> 15 == _flagEnPassant);

  /// Key for repetition detection: placement, side to move, castling rights
  /// and the en-passant square only if an en-passant capture is actually
  /// legal (FIDE rule). Clocks are ignored.
  late final String repetitionKey =
      '${_placementFen()} ${sideToMove == Side.white ? 'w' : 'b'} '
      '${castlingRights.fen} ${_hasLegalEnPassant ? _square(_ep).name : '-'}';

  /// Serializes this position to FEN (see the library documentation).
  ///
  /// Positions reached through [withSideToMove] or [playKeepingTurn] may be
  /// invalid as FEN (e.g. the side not to move is in check) and then do not
  /// round-trip through [Position.fromFen].
  String toFen() => _toFen(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Position ||
        other.size != size ||
        other.rules != rules ||
        other.sideToMove != sideToMove ||
        other._castling != _castling ||
        other._ep != _ep ||
        other.halfmoveClock != halfmoveClock ||
        other.fullmoveNumber != fullmoveNumber) {
      return false;
    }
    for (var i = 0; i < _board.length; i++) {
      if (other._board[i] != _board[i]) return false;
    }
    return true;
  }

  @override
  late final int hashCode = Object.hash(
    size,
    rules,
    sideToMove,
    _castling,
    _ep,
    halfmoveClock,
    fullmoveNumber,
    Object.hashAll(_board),
  );

  @override
  String toString() => 'Position(${toFen()})';
}
