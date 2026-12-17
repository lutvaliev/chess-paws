import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:flutter/widgets.dart';

/// Layout rules of the board (docs/ux/board.md §4).
abstract final class BoardSizing {
  /// Largest square, so tiny boards on tablets do not look like toys.
  static const double maxSquare = 112;

  /// Largest board side.
  static const double maxBoardSide = 720;

  /// Shortest screen side from which a device counts as a tablet.
  static const double tabletShortestSide = 600;

  static double horizontalMargin({required bool tablet}) => tablet ? 24 : 4;

  static double frameWidth({required bool tablet}) => tablet ? 6 : 2;

  /// `floor(min(width / files, height / ranks))`, capped at [maxSquare] and
  /// so that neither side exceeds [maxBoardSide]. Never negative.
  static double squareSize(Size available, BoardSize size) {
    final longest = math.max(size.files, size.ranks);
    final fit = math.min(
      available.width / size.files,
      available.height / size.ranks,
    );
    final capped = math.min(
      fit,
      math.min(maxSquare, maxBoardSide / longest),
    );
    return math.max(0, capped.floorToDouble());
  }
}

/// Maps squares to pixels and back for one board size and orientation.
///
/// Board-local coordinates: (0, 0) is the top-left corner of the top-left
/// square. Squares are contiguous (no dead zone).
@immutable
class BoardGeometry {
  const BoardGeometry({
    required this.size,
    required this.squareSize,
    required this.orientation,
  });

  final BoardSize size;
  final double squareSize;
  final BoardOrientation orientation;

  bool get _flipped => orientation == BoardOrientation.moonAtBottom;

  /// Pixel size of the whole board.
  Size get boardSize => Size(size.files * squareSize, size.ranks * squareSize);

  /// Display column (0 = left) of [square].
  int columnOf(Square square) =>
      _flipped ? size.files - 1 - square.file : square.file;

  /// Display row (0 = top) of [square].
  int rowOf(Square square) =>
      _flipped ? square.rank : size.ranks - 1 - square.rank;

  /// Square at display [column], [row]; `null` if off the board.
  Square? squareAtCell(int column, int row) {
    if (column < 0 || row < 0 || column >= size.files || row >= size.ranks) {
      return null;
    }
    final file = _flipped ? size.files - 1 - column : column;
    final rank = _flipped ? row : size.ranks - 1 - row;
    final square = Square.tryCreate(file, rank);
    return square != null && size.contains(square) ? square : null;
  }

  Offset topLeftOf(Square square) =>
      Offset(columnOf(square) * squareSize, rowOf(square) * squareSize);

  Rect rectOf(Square square) =>
      topLeftOf(square) & Size(squareSize, squareSize);

  Offset centerOf(Square square) => rectOf(square).center;

  /// The square under [point], or `null` if it is off the board.
  Square? squareAt(Offset point) {
    if (squareSize <= 0) return null;
    if (point.dx < 0 || point.dy < 0) return null;
    final column = (point.dx / squareSize).floor();
    final row = (point.dy / squareSize).floor();
    return squareAtCell(column, row);
  }

  /// Square used to pick up a piece at [point] (§4 junior compensation 3):
  /// the square under the finger, or — if that square is empty — a
  /// neighbouring square holding a pickable piece whose edge is within
  /// [slop] of the finger.
  Square? pickupSquareAt(
    Offset point, {
    required bool Function(Square square) isEmpty,
    required bool Function(Square square) isPickable,
    double slop = 6,
  }) {
    final hit = squareAt(point);
    if (hit == null || !isEmpty(hit)) return hit;
    Square? best;
    var bestDistance = double.infinity;
    final column = columnOf(hit);
    final row = rowOf(hit);
    for (var dc = -1; dc <= 1; dc++) {
      for (var dr = -1; dr <= 1; dr++) {
        if (dc == 0 && dr == 0) continue;
        final neighbour = squareAtCell(column + dc, row + dr);
        if (neighbour == null || !isPickable(neighbour)) continue;
        final distance = _distanceToRect(point, rectOf(neighbour));
        if (distance <= slop && distance < bestDistance) {
          best = neighbour;
          bestDistance = distance;
        }
      }
    }
    return best ?? hit;
  }

  /// Squares in display order: top row to bottom row, left to right
  /// (semantics traversal, §9).
  Iterable<Square> get squaresInDisplayOrder sync* {
    for (var row = 0; row < size.ranks; row++) {
      for (var column = 0; column < size.files; column++) {
        yield squareAtCell(column, row)!;
      }
    }
  }

  static double _distanceToRect(Offset p, Rect r) {
    final dx = math.max(0, math.max(r.left - p.dx, p.dx - r.right));
    final dy = math.max(0, math.max(r.top - p.dy, p.dy - r.bottom));
    return math.sqrt(dx * dx + dy * dy);
  }

  @override
  bool operator ==(Object other) =>
      other is BoardGeometry &&
      other.size == size &&
      other.squareSize == squareSize &&
      other.orientation == orientation;

  @override
  int get hashCode => Object.hash(size, squareSize, orientation);
}
