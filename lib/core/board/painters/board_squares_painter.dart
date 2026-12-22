import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_geometry.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/widgets.dart';

/// Squares and the last-move tint. Coordinates are a separate layer
/// ([BoardCoordinatesPainter]) above glows and highlights.
class BoardSquaresPainter extends CustomPainter {
  const BoardSquaresPainter({
    required this.geometry,
    required this.colors,
    this.lastMove,
  });

  final BoardGeometry geometry;
  final ChessPawsColors colors;
  final Move? lastMove;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = colors.lightSquare;
    final dark = Paint()..color = colors.darkSquare;
    for (final square in geometry.size.squares) {
      canvas.drawRect(
        geometry.rectOf(square),
        square.isDark ? dark : light,
      );
    }
    final move = lastMove;
    if (move != null) {
      final tint = Paint()..color = colors.lastMove;
      for (final s in [move.from, move.to]) {
        if (geometry.size.contains(s)) {
          canvas.drawRect(geometry.rectOf(s), tint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(BoardSquaresPainter old) =>
      old.geometry != geometry ||
      old.colors != colors ||
      old.lastMove != lastMove;
}

/// Rank digits and file letters on the board edge (junior). Painted above
/// square overlays (glow, highlight, decorations) so a label is never
/// faded exactly while Uhu talks about it, and below the pieces.
class BoardCoordinatesPainter extends CustomPainter {
  const BoardCoordinatesPainter({
    required this.geometry,
    required this.colors,
    required this.fontSize,
  });

  final BoardGeometry geometry;
  final ChessPawsColors colors;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    // A painter gets no text style from the theme.
    final style = TextStyle(
      fontFamily: 'Nunito',
      color: colors.coordinate,
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      height: 1,
    );
    final pad = geometry.squareSize * 0.06;
    final rows = geometry.size.ranks;
    final columns = geometry.size.files;
    // Rank digits: top-left of the left column.
    for (var row = 0; row < rows; row++) {
      final square = geometry.squareAtCell(0, row)!;
      final rect = geometry.rectOf(square);
      _text(
        canvas,
        '${square.rank + 1}',
        style,
        rect.topLeft + Offset(pad, pad),
      );
    }
    // File letters: bottom-right of the bottom row.
    for (var column = 0; column < columns; column++) {
      final square = geometry.squareAtCell(column, rows - 1)!;
      final rect = geometry.rectOf(square);
      final painter = _layout(square.name[0], style);
      painter
        ..paint(
          canvas,
          rect.bottomRight - Offset(painter.width + pad, painter.height + pad),
        )
        ..dispose();
    }
  }

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  void _text(Canvas canvas, String text, TextStyle style, Offset at) {
    _layout(text, style)
      ..paint(canvas, at)
      ..dispose();
  }

  @override
  bool shouldRepaint(BoardCoordinatesPainter old) =>
      old.geometry != geometry ||
      old.colors != colors ||
      old.fontSize != fontSize;
}

/// Legal-move dots and capture rings with a light rim (§3.1 `moveDot`).
class MoveMarkersPainter extends CustomPainter {
  const MoveMarkersPainter({
    required this.geometry,
    required this.colors,
    required this.targets,
    required this.captures,
    this.scale = 1,
    this.opacity = 1,
  });

  final BoardGeometry geometry;
  final ChessPawsColors colors;
  final Set<Square> targets;
  final Set<Square> captures;
  final double scale;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final s = geometry.squareSize;
    final rim = Paint()
      ..color = colors.lightSquare.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final fill = Paint()
      ..color = colors.moveDot.withValues(
        alpha: colors.moveDot.a * opacity,
      );
    for (final square in targets) {
      final c = geometry.centerOf(square);
      if (captures.contains(square)) {
        final r = s * 0.44 * scale;
        final ring = Paint()
          ..color = fill.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.08;
        canvas
          ..drawCircle(c, r, ring)
          ..drawCircle(c, r + s * 0.04 + 0.75, rim)
          ..drawCircle(c, r - s * 0.04 - 0.75, rim);
      } else {
        final r = s * 0.15 * scale;
        canvas
          ..drawCircle(c, r, fill)
          ..drawCircle(c, r + 0.75, rim);
      }
    }
  }

  @override
  bool shouldRepaint(MoveMarkersPainter old) =>
      old.geometry != geometry ||
      old.colors != colors ||
      old.scale != scale ||
      old.opacity != opacity ||
      !_sameSet(old.targets, targets) ||
      !_sameSet(old.captures, captures);

  static bool _sameSet(Set<Square> a, Set<Square> b) =>
      a.length == b.length && a.containsAll(b);
}
