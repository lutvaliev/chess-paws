part of 'position.dart';

Position _parseFen(String fen, RuleSet? rules) {
  Never fail(String message) => throw FenException(message, fen);

  final fields = fen.trim().split(RegExp(r'\s+'));
  if (fields.length != 4 && fields.length != 6) {
    fail('Expected 4 or 6 space-separated fields, got ${fields.length}');
  }

  // Piece placement: rows from the highest rank down to rank 1.
  final rows = fields[0].split('/');
  if (rows.length < BoardSize.min || rows.length > BoardSize.max) {
    fail('Board must have ${BoardSize.min}-${BoardSize.max} ranks');
  }
  int? files;
  final cells = <List<int>>[];
  for (final row in rows) {
    final cellsOfRow = <int>[];
    var previousWasDigit = false;
    for (final char in row.split('')) {
      final digit = int.tryParse(char);
      if (digit != null) {
        if (digit < 1 || digit > BoardSize.max || previousWasDigit) {
          fail('Invalid empty-square count in "$row"');
        }
        cellsOfRow.addAll(List.filled(digit, 0));
        previousWasDigit = true;
      } else {
        final piece = Piece.fromFenChar(char);
        if (piece == null) fail('Invalid piece letter "$char"');
        cellsOfRow.add(_codeOf(piece));
        previousWasDigit = false;
      }
    }
    if (cellsOfRow.length < BoardSize.min ||
        cellsOfRow.length > BoardSize.max) {
      fail('Row "$row" must be ${BoardSize.min}-${BoardSize.max} squares wide');
    }
    files ??= cellsOfRow.length;
    if (cellsOfRow.length != files) fail('Rows have different widths');
    cells.add(cellsOfRow);
  }
  final size = BoardSize(files!, rows.length);
  final board = Uint8List(size.squareCount);
  for (var i = 0; i < cells.length; i++) {
    final rank = size.ranks - 1 - i;
    board.setRange(rank * files, (rank + 1) * files, cells[i]);
  }

  // Side to move.
  final Side side;
  switch (fields[1]) {
    case 'w':
      side = Side.white;
    case 'b':
      side = Side.black;
    default:
      fail('Side to move must be "w" or "b"');
  }

  final ruleSet = rules ?? RuleSet.defaultFor(size);

  // Castling rights.
  var castling = 0;
  if (fields[2] != '-') {
    if (!size.isStandard) fail('Castling is only possible on 8x8');
    for (final char in fields[2].split('')) {
      final (bit, king, rook, rookSq) = switch (char) {
        'K' => (1, _king, _rook, 7),
        'Q' => (2, _king, _rook, 0),
        'k' => (4, _king | _blackBit, _rook | _blackBit, 63),
        'q' => (8, _king | _blackBit, _rook | _blackBit, 56),
        _ => fail('Invalid castling field "${fields[2]}"'),
      };
      if (castling & bit != 0) fail('Duplicate castling right "$char"');
      final kingSq = bit < 4 ? 4 : 60;
      if (board[kingSq] != king || board[rookSq] != rook) {
        fail('Castling right "$char" without king and rook in place');
      }
      castling |= bit;
    }
  }
  if (!ruleSet.allowCastling) castling = 0;

  // En passant.
  var ep = -1;
  if (fields[3] != '-') {
    if (!size.isStandard) fail('En passant is only possible on 8x8');
    final square = Square.tryParse(fields[3]);
    if (square == null) fail('Invalid en-passant square "${fields[3]}"');
    final white = side == Side.white;
    final expectedRank = white ? 5 : 2;
    final index = square.rank * 8 + square.file;
    final pawnSq = white ? index - 8 : index + 8;
    final originSq = white ? index + 8 : index - 8;
    final pawn = _pawn | (white ? _blackBit : 0);
    if (square.rank != expectedRank ||
        board[index] != 0 ||
        board[originSq] != 0 ||
        board[pawnSq] != pawn) {
      fail('En-passant square ${fields[3]} is inconsistent');
    }
    if (ruleSet.allowEnPassant) ep = index;
  }

  // Clocks.
  var halfmove = 0;
  var fullmove = 1;
  if (fields.length == 6) {
    int? clock(String field) {
      if (!RegExp(r'^[0-9]{1,7}$').hasMatch(field)) return null;
      final value = int.parse(field);
      return value > Position.maxClockValue ? null : value;
    }

    final h = clock(fields[4]);
    final f = clock(fields[5]);
    if (h == null) fail('Invalid halfmove clock "${fields[4]}"');
    if (f == null || f < 1) fail('Invalid fullmove number "${fields[5]}"');
    halfmove = h;
    fullmove = f;
  }

  return Position._validated(
    size: size,
    rules: ruleSet,
    board: board,
    sideToMove: side,
    castling: castling,
    epSquare: ep,
    halfmoveClock: halfmove,
    fullmoveNumber: fullmove,
    fail: (message) => FenException(message, fen),
  );
}

extension on Position {
  String _placementFen() {
    final buffer = StringBuffer();
    for (var rank = size.ranks - 1; rank >= 0; rank--) {
      var empty = 0;
      for (var file = 0; file < size.files; file++) {
        final code = _board[rank * size.files + file];
        if (code == 0) {
          empty++;
          continue;
        }
        if (empty > 0) buffer.write(empty);
        empty = 0;
        buffer.write(_pieceOf(code).fenChar);
      }
      if (empty > 0) buffer.write(empty);
      if (rank > 0) buffer.write('/');
    }
    return buffer.toString();
  }
}

String _toFen(Position p) =>
    '${p._placementFen()} ${p.sideToMove == Side.white ? 'w' : 'b'} '
    '${p.castlingRights.fen} ${p.enPassantSquare?.name ?? '-'} '
    '${p.halfmoveClock} ${p.fullmoveNumber}';
