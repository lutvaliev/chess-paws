import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/piece_set.dart';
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

/// The placeholder picture of a chapter about a topic rather than an
/// animal. `null` = an animal or the board.
CustomPainter? chapterSymbol(String chapterId) => switch (chapterId) {
  'values' => const DecorationPainter(
    [DecorationKind.carrot],
    pawColor: BoardDecoration.defaultPawColor,
  ),
  'check' => const _ShieldPainter(),
  'checkmate' => const _CrownPainter(),
  'special' => const _HousePainter(),
  'draw' => const _TwoPawsPainter(),
  'start' => const _SetupPainter(),
  'classic' => const AnimalPiecePainter(
    piece: Piece.whiteKnight,
    colors: ChessPawsColors.glade,
    pieces: PieceSet.classic,
  ),
  _ => null,
};

/// How far down [chapterSymbol] moves, as a part of the emblem's size, so it
/// stands on the stone: the pictures end at different heights of their box.
double _symbolDrop(String chapterId) => switch (chapterId) {
  'values' => 0.17,
  'checkmate' => 0.10,
  'draw' => 0.09,
  'check' || 'special' => 0.07,
  _ => 0,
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
    final drop = _symbolDrop(widget.chapterId);
    final figure = switch ((animal, symbol)) {
      (final PieceType animal, _) => CustomPaint(
        painter: AnimalPiecePainter(
          piece: Piece(Side.white, animal),
          colors: colors,
        ),
      ),
      (_, final CustomPainter symbol) => CustomPaint(painter: symbol),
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
              top: s * (0.06 + drop),
              bottom: s * (0.22 - drop),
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

/// A wooden shield with a golden paw: the team protects its Lion (chapter
/// `check`).
class _ShieldPainter extends CustomPainter {
  const _ShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide * 0.8;
    final left = (size.width - w) / 2;
    final top = (size.height - w) / 2;
    final shield = Path()
      ..moveTo(left + w * 0.5, top)
      ..quadraticBezierTo(
        left + w * 0.78,
        top + w * 0.1,
        left + w,
        top + w * 0.1,
      )
      ..quadraticBezierTo(left + w, top + w * 0.7, left + w * 0.5, top + w)
      ..quadraticBezierTo(left, top + w * 0.7, left, top + w * 0.1)
      ..quadraticBezierTo(left + w * 0.22, top + w * 0.1, left + w * 0.5, top)
      ..close();
    canvas
      ..drawPath(shield, Paint()..color = ForestPalette.trunk)
      ..drawPath(
        shield,
        Paint()
          ..color = ForestPalette.stoneOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, w * 0.05),
      );
    final gold = Paint()..color = ForestPalette.gold;
    final c = Offset(left + w * 0.5, top + w * 0.55);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: w * 0.3, height: w * 0.26),
      gold,
    );
    for (final dx in [-0.17, -0.06, 0.06, 0.17]) {
      final dy = dx.abs() > 0.1 ? -0.2 : -0.27;
      canvas.drawCircle(c + Offset(w * dx, w * dy), w * 0.065, gold);
    }
  }

  @override
  bool shouldRepaint(_ShieldPainter oldDelegate) => false;
}

/// A golden crown: checkmate wins the game (chapter `checkmate`).
class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide * 0.86;
    final left = (size.width - w) / 2;
    final top = (size.height - w * 0.8) / 2;
    Offset at(double x, double y) => Offset(left + w * x, top + w * y);
    final crown = Path()
      ..addPolygon([
        at(0.08, 0.72),
        at(0, 0.18),
        at(0.28, 0.44),
        at(0.5, 0.06),
        at(0.72, 0.44),
        at(1, 0.18),
        at(0.92, 0.72),
      ], true);
    final outline = Paint()
      ..color = ForestPalette.starOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.04)
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(crown, Paint()..color = ForestPalette.starFill)
      ..drawPath(crown, outline);
    final band = RRect.fromRectAndRadius(
      Rect.fromPoints(at(0.06, 0.66), at(0.94, 0.8)),
      Radius.circular(w * 0.03),
    );
    canvas
      ..drawRRect(band, Paint()..color = ForestPalette.gold)
      ..drawRRect(band, outline);
    for (final (x, y) in [(0.0, 0.18), (0.5, 0.06), (1.0, 0.18)]) {
      canvas.drawCircle(
        at(x, y),
        w * 0.06,
        Paint()..color = ForestPalette.flowerPink,
      );
    }
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => false;
}

/// The Beaver's log house, where the Lion hides when castling (chapter
/// `special`).
class _HousePainter extends CustomPainter {
  const _HousePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide * 0.86;
    final left = (size.width - w) / 2;
    final top = (size.height - w * 0.9) / 2;
    Offset at(double x, double y) => Offset(left + w * x, top + w * y);
    final outline = Paint()
      ..color = ForestPalette.stoneOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.04)
      ..strokeJoin = StrokeJoin.round;
    final walls = Rect.fromPoints(at(0.14, 0.42), at(0.86, 0.9));
    canvas
      ..drawRect(walls, Paint()..color = ForestPalette.stumpTop)
      ..drawRect(walls, outline);
    final log = Paint()
      ..color = ForestPalette.pathScuff
      ..strokeWidth = math.max(1, w * 0.025);
    for (final y in [0.54, 0.66, 0.78]) {
      canvas.drawLine(at(0.14, y), at(0.86, y), log);
    }
    final roof = Path()
      ..addPolygon([at(0.02, 0.46), at(0.5, 0.06), at(0.98, 0.46)], true);
    canvas
      ..drawPath(roof, Paint()..color = ForestPalette.trunk)
      ..drawPath(roof, outline);
    final door = RRect.fromRectAndCorners(
      Rect.fromPoints(at(0.4, 0.6), at(0.6, 0.9)),
      topLeft: Radius.circular(w * 0.1),
      topRight: Radius.circular(w * 0.1),
    );
    canvas.drawRRect(door, Paint()..color = ForestPalette.ink);
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}

/// A Sun paw and a Moon paw side by side: a friendly draw (chapter `draw`).
class _TwoPawsPainter extends CustomPainter {
  const _TwoPawsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide * 1.3;
    final outline = Paint()
      ..color = ForestPalette.stoneOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, w * 0.025);
    void paw(Offset c, Color color, double tilt) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(tilt);
      final fill = Paint()..color = color;
      final pad = Rect.fromCenter(
        center: Offset(0, w * 0.08),
        width: w * 0.28,
        height: w * 0.24,
      );
      canvas
        ..drawOval(pad, fill)
        ..drawOval(pad, outline);
      for (final (dx, dy) in [
        (-0.13, -0.08),
        (-0.05, -0.15),
        (0.05, -0.15),
        (0.13, -0.08),
      ]) {
        final toe = Offset(w * dx, w * dy);
        canvas
          ..drawCircle(toe, w * 0.05, fill)
          ..drawCircle(toe, w * 0.05, outline);
      }
      canvas.restore();
    }

    paw(Offset(size.width * 0.28, size.height * 0.6), ForestPalette.gold, -0.3);
    paw(
      Offset(size.width * 0.72, size.height * 0.45),
      ForestPalette.flowerLilac,
      0.3,
    );
  }

  @override
  bool shouldRepaint(_TwoPawsPainter oldDelegate) => false;
}

/// A small board set up for a game: a Sun row at the bottom and a Moon row at
/// the top (chapter `start`).
class _SetupPainter extends CustomPainter {
  const _SetupPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 4;
    final side = size.shortestSide * 0.86;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final cell = side / cells;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (origin & Size.square(side)).inflate(side * 0.05),
        const Radius.circular(6),
      ),
      Paint()..color = ForestPalette.trunk,
    );
    final outline = Paint()
      ..color = ForestPalette.stoneOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, cell * 0.08);
    for (var r = 0; r < cells; r++) {
      for (var f = 0; f < cells; f++) {
        final square = Rect.fromLTWH(
          origin.dx + f * cell,
          origin.dy + r * cell,
          cell,
          cell,
        );
        canvas.drawRect(
          square,
          Paint()
            ..color = (r + f).isEven
                ? ForestPalette.pathLight
                : ForestPalette.pathDeep,
        );
        final team = switch (r) {
          0 => ForestPalette.flowerLilac,
          3 => ForestPalette.gold,
          _ => null,
        };
        if (team != null) {
          canvas
            ..drawCircle(square.center, cell * 0.32, Paint()..color = team)
            ..drawCircle(square.center, cell * 0.32, outline);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SetupPainter oldDelegate) => false;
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
