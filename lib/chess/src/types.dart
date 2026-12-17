// All classes here are deeply immutable (final fields only); the lint cannot
// see that without package:meta, which lib/chess does not depend on.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Basic value types of the chess core: sides, pieces, board sizes, squares.
library;

/// One of the two players. The UI maps these to its own team names.
enum Side {
  /// Moves first; pawns move towards higher ranks.
  white,

  /// Moves second; pawns move towards lower ranks.
  black
  ;

  /// The other side.
  Side get opposite => this == white ? black : white;
}

/// The six standard piece kinds.
enum PieceType {
  /// Pawn (`p`).
  pawn('p'),

  /// Knight (`n`).
  knight('n'),

  /// Bishop (`b`).
  bishop('b'),

  /// Rook (`r`).
  rook('r'),

  /// Queen (`q`).
  queen('q'),

  /// King (`k`).
  king('k')
  ;

  const PieceType(this.letter);

  /// Lower-case letter used by FEN and UCI (`p n b r q k`).
  final String letter;

  /// Piece types a pawn may promote to.
  static const List<PieceType> promotionTypes = [knight, bishop, rook, queen];

  /// Parses an ASCII FEN/UCI letter (`pnbrqk`, either case); returns `null`
  /// for anything else.
  static PieceType? fromLetter(String letter) {
    for (final type in values) {
      if (type.letter == letter || type.letter.toUpperCase() == letter) {
        return type;
      }
    }
    return null;
  }
}

/// A piece: a [type] owned by a [side].
final class Piece {
  /// Creates a piece.
  const Piece(this.side, this.type);

  /// Parses an ASCII FEN piece letter (`P` white pawn, `n` black knight,
  /// ...). Returns `null` for anything else.
  static Piece? fromFenChar(String char) {
    final type = PieceType.fromLetter(char);
    if (type == null) return null;
    final side = char == type.letter ? Side.black : Side.white;
    return Piece(side, type);
  }

  /// Owner of the piece.
  final Side side;

  /// Kind of the piece.
  final PieceType type;

  /// FEN letter: upper case for white, lower case for black.
  String get fenChar =>
      side == Side.white ? type.letter.toUpperCase() : type.letter;

  @override
  bool operator ==(Object other) =>
      other is Piece && other.side == side && other.type == type;

  @override
  int get hashCode => side.index * 8 + type.index;

  @override
  String toString() => 'Piece($fenChar)';

  /// White pawn.
  static const whitePawn = Piece(Side.white, PieceType.pawn);

  /// White knight.
  static const whiteKnight = Piece(Side.white, PieceType.knight);

  /// White bishop.
  static const whiteBishop = Piece(Side.white, PieceType.bishop);

  /// White rook.
  static const whiteRook = Piece(Side.white, PieceType.rook);

  /// White queen.
  static const whiteQueen = Piece(Side.white, PieceType.queen);

  /// White king.
  static const whiteKing = Piece(Side.white, PieceType.king);

  /// Black pawn.
  static const blackPawn = Piece(Side.black, PieceType.pawn);

  /// Black knight.
  static const blackKnight = Piece(Side.black, PieceType.knight);

  /// Black bishop.
  static const blackBishop = Piece(Side.black, PieceType.bishop);

  /// Black rook.
  static const blackRook = Piece(Side.black, PieceType.rook);

  /// Black queen.
  static const blackQueen = Piece(Side.black, PieceType.queen);

  /// Black king.
  static const blackKing = Piece(Side.black, PieceType.king);
}

/// Dimensions of a rectangular board: [files] columns × [ranks] rows,
/// each between [min] and [max] inclusive.
final class BoardSize {
  /// Creates a board size; throws [ArgumentError] if a dimension is out of
  /// the supported range 3–8.
  BoardSize(this.files, this.ranks) {
    if (files < min || files > max) {
      throw ArgumentError.value(files, 'files', 'must be $min..$max');
    }
    if (ranks < min || ranks > max) {
      throw ArgumentError.value(ranks, 'ranks', 'must be $min..$max');
    }
  }

  const BoardSize._(this.files, this.ranks);

  /// Smallest supported dimension.
  static const int min = 3;

  /// Largest supported dimension.
  static const int max = 8;

  /// The standard 8×8 board.
  static const BoardSize standard = BoardSize._(8, 8);

  /// Number of files (columns, `a`, `b`, ...).
  final int files;

  /// Number of ranks (rows, `1`, `2`, ...).
  final int ranks;

  /// Number of squares.
  int get squareCount => files * ranks;

  /// Whether this is the standard 8×8 board (castling/en passant possible).
  bool get isStandard => files == 8 && ranks == 8;

  /// Whether [square] lies on this board.
  bool contains(Square square) =>
      square.file >= 0 &&
      square.rank >= 0 &&
      square.file < files &&
      square.rank < ranks;

  /// All squares, a1, b1, ... rank by rank.
  Iterable<Square> get squares sync* {
    for (var r = 0; r < ranks; r++) {
      for (var f = 0; f < files; f++) {
        yield Square(f, r);
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      other is BoardSize && other.files == files && other.ranks == ranks;

  @override
  int get hashCode => files * 16 + ranks;

  @override
  String toString() => '${files}x$ranks';
}

/// A square identified by zero-based [file] (0 = `a`) and [rank] (0 = `1`).
///
/// Squares are independent of the board size; use [BoardSize.contains] to
/// check that a square is on a given board.
final class Square implements Comparable<Square> {
  /// Creates a square; both coordinates must be in 0..7.
  const Square(this.file, this.rank)
    : assert(file >= 0 && file < 8, 'file out of range'),
      assert(rank >= 0 && rank < 8, 'rank out of range');

  /// Parses an algebraic name such as `e4`; throws [FormatException].
  factory Square.parse(String name) {
    final square = tryParse(name);
    if (square == null) {
      throw FormatException('Invalid square name', name);
    }
    return square;
  }

  /// Creates a square, or returns `null` if a coordinate is outside 0..7.
  /// Use this when converting UI coordinates; combine with
  /// [BoardSize.contains] for the actual board.
  static Square? tryCreate(int file, int rank) =>
      file < 0 || file > 7 || rank < 0 || rank > 7 ? null : Square(file, rank);

  /// Parses an algebraic name such as `e4`; returns `null` if invalid.
  static Square? tryParse(String name) {
    if (name.length != 2) return null;
    final file = name.codeUnitAt(0) - 0x61; // 'a'
    final rank = name.codeUnitAt(1) - 0x31; // '1'
    if (file < 0 || file > 7 || rank < 0 || rank > 7) return null;
    return Square(file, rank);
  }

  /// Zero-based file (0 = `a`).
  final int file;

  /// Zero-based rank (0 = `1`).
  final int rank;

  /// Algebraic name, e.g. `e4`.
  String get name =>
      '${String.fromCharCode(0x61 + file)}${String.fromCharCode(0x31 + rank)}';

  /// Whether this is a dark square (a1 is dark).
  bool get isDark => (file + rank).isEven;

  @override
  bool operator ==(Object other) =>
      other is Square && other.file == file && other.rank == rank;

  @override
  int get hashCode => rank * 8 + file;

  /// Orders squares a1, b1, ..., a2, ... (rank-major).
  @override
  int compareTo(Square other) => hashCode - other.hashCode;

  @override
  String toString() => name;
}
