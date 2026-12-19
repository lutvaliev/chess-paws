import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:flutter/material.dart';

/// The animal a chapter is about, by chapter id (map.md §4: emblem;
/// lesson.md §4: hero). `null` = the board itself (mini checker).
PieceType? chapterAnimal(String chapterId) => switch (chapterId) {
  'bunny' => PieceType.pawn,
  'beaver' => PieceType.rook,
  'elephant' => PieceType.bishop,
  'pony' => PieceType.knight,
  'fox' => PieceType.queen,
  'lion' => PieceType.king,
  _ => null,
};

/// The symbol of a chapter about a topic rather than an animal, drawn like
/// the board decoration of the same kind. `null` = an animal or the board.
DecorationKind? chapterSymbol(String chapterId) => switch (chapterId) {
  'values' => DecorationKind.carrot,
  _ => null,
};

/// The chapter emblem / lesson hero: the chapter's animal (Sun team) on a
/// light stone disc, or a mini 3×3 checker in a wooden frame. Asleep: slow
/// breathing (none with reduced motion) and three drawn "z" strokes.
class ChapterEmblem extends StatefulWidget {
  const ChapterEmblem({
    required this.chapterId,
    required this.size,
    this.asleep = false,
    super.key,
  });

  final String chapterId;
  final double size;
  final bool asleep;

  @override
  State<ChapterEmblem> createState() => _ChapterEmblemState();
}

class _ChapterEmblemState extends State<ChapterEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ChapterEmblem old) {
    super.didUpdateWidget(old);
    if (old.asleep != widget.asleep) _sync();
  }

  void _sync() {
    if (widget.asleep && idleLoopsEnabled(context)) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true).ignore();
    } else {
      _breath
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    final animal = chapterAnimal(widget.chapterId);
    final symbol = chapterSymbol(widget.chapterId);
    final s = widget.size;
    final figure = switch ((animal, symbol)) {
      (final PieceType animal, _) => CustomPaint(
        painter: AnimalPiecePainter(
          piece: Piece(Side.white, animal),
          colors: colors,
        ),
      ),
      (_, final DecorationKind symbol) => CustomPaint(
        painter: DecorationPainter(
          [symbol],
          pawColor: BoardDecoration.defaultPawColor,
        ),
      ),
      _ => CustomPaint(painter: _CheckerPainter(colors)),
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: s,
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _DiscPainter())),
            Positioned(
              left: s * 0.14,
              right: s * 0.14,
              top: s * 0.06,
              bottom: s * 0.22,
              child: AnimatedBuilder(
                animation: _breath,
                builder: (context, child) => Transform.scale(
                  scale: 1 + 0.03 * _breath.value,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
                child: figure,
              ),
            ),
            if (widget.asleep)
              Positioned(
                right: 0,
                top: 0,
                width: s * 0.3,
                height: s * 0.4,
                child: const CustomPaint(painter: ZzzPainter()),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.68,
      size.width * 0.84,
      size.height * 0.26,
    );
    canvas
      ..drawOval(
        rect.shift(Offset(0, size.height * 0.03)),
        Paint()..color = const Color(0x26000000),
      )
      ..drawOval(rect, Paint()..color = ForestPalette.stone)
      ..drawOval(
        rect,
        Paint()
          ..color = ForestPalette.stoneOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) => false;
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter(this.colors);

  final ChessPawsColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.86;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final frame = Rect.fromLTWH(origin.dx, origin.dy, side, side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        frame.inflate(side * 0.05),
        const Radius.circular(6),
      ),
      Paint()..color = colors.boardFrame,
    );
    final cell = side / 3;
    for (var r = 0; r < 3; r++) {
      for (var f = 0; f < 3; f++) {
        canvas.drawRect(
          Rect.fromLTWH(origin.dx + f * cell, origin.dy + r * cell, cell, cell),
          Paint()
            ..color = (r + f).isEven ? colors.lightSquare : colors.darkSquare,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

/// Three small zigzag "z" strokes (sleeping), drawn lines, not a glyph.
class ZzzPainter extends CustomPainter {
  const ZzzPainter({this.color = const Color(0xB3243E30)});

  /// By default `ink` at 70 %.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, size.width * 0.06)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 3; i++) {
      final z = size.width * (0.22 + 0.08 * i);
      final o = Offset(
        size.width * (0.1 + 0.25 * i),
        size.height * (0.7 - 0.3 * i),
      );
      final path = Path()
        ..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + z, o.dy)
        ..lineTo(o.dx, o.dy + z)
        ..lineTo(o.dx + z, o.dy + z);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(ZzzPainter oldDelegate) => oldDelegate.color != color;
}
