import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:flutter/widgets.dart';

/// Placeholder art for board decorations (D-012), drawn in code and
/// registered in `assets/manifest.yaml` as `deco.<kind>` (`kind: painted`)
/// so final art can replace it.
///
/// Several kinds on one square are stacked in a fixed order (highlight
/// below, then pawprint, flag, carrot). Purely visual: it never takes
/// touches and adds no semantics (the board adds decoration names to the
/// square's label via `ChessBoard.decorationLabels`).
class BoardDecoration extends StatelessWidget {
  const BoardDecoration({
    required this.kinds,
    this.pawColor = defaultPawColor,
    super.key,
  });

  /// Single-kind convenience constructor.
  BoardDecoration.single(
    DecorationKind kind, {
    Color pawColor = defaultPawColor,
    Key? key,
  }) : this(kinds: [kind], pawColor: pawColor, key: key);

  final List<DecorationKind> kinds;

  /// Fill of the pawprint stamp (team-neutral by default; `whereCanGo`
  /// uses the piece's team color, docs/ux/lesson.md §5.5).
  final Color pawColor;

  /// Team-neutral stamp color (docs/ux/lesson.md §5.1).
  static const defaultPawColor = Color(0xFFC9A86A);

  @override
  Widget build(BuildContext context) {
    final ordered = [
      for (final k in const [
        DecorationKind.highlight,
        DecorationKind.pawprint,
        DecorationKind.flag,
        DecorationKind.carrot,
      ])
        if (kinds.contains(k)) k,
    ];
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: DecorationPainter(ordered, pawColor: pawColor),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Paints [kinds] into one square-sized box.
class DecorationPainter extends CustomPainter {
  const DecorationPainter(this.kinds, {required this.pawColor});

  final List<DecorationKind> kinds;
  final Color pawColor;

  static const _outline = Color(0xFF3A2E2A);

  @override
  void paint(Canvas canvas, Size size) {
    for (final kind in kinds) {
      switch (kind) {
        case DecorationKind.highlight:
          _highlight(canvas, size);
        case DecorationKind.pawprint:
          paintPawprint(canvas, size, pawColor);
        case DecorationKind.flag:
          _flag(canvas, size);
        case DecorationKind.carrot:
          _carrot(canvas, size);
      }
    }
  }

  void _highlight(Canvas canvas, Size size) {
    // Soft, static tint: no pulse and no sparkles, so it never looks like
    // the hint glow.
    final rect = (Offset.zero & size).deflate(size.shortestSide * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide * 0.12)),
      Paint()..color = const Color(0x8CBFE3FF),
    );
  }

  void _flag(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.03).clamp(1.5, 4)
      ..strokeJoin = StrokeJoin.round;
    final pole = Rect.fromLTWH(s * 0.38, s * 0.22, s * 0.06, s * 0.5);
    canvas
      ..drawRect(pole, Paint()..color = const Color(0xFF8A5A35))
      ..drawRect(pole, stroke);
    final pennant = Path()
      ..moveTo(pole.right, pole.top)
      ..lineTo(pole.right + s * 0.3, pole.top + s * 0.1)
      ..lineTo(pole.right, pole.top + s * 0.2)
      ..close();
    canvas
      ..drawPath(pennant, Paint()..color = const Color(0xFFFF7A59))
      ..drawPath(pennant, stroke)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(pole.center.dx, pole.bottom),
          width: s * 0.24,
          height: s * 0.07,
        ),
        Paint()..color = const Color(0x26000000),
      );
  }

  void _carrot(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.03).clamp(1.5, 4)
      ..strokeJoin = StrokeJoin.round;
    final leaf = Paint()..color = const Color(0xFF5E9C4A);
    for (final dx in const [-0.07, 0.0, 0.07]) {
      final r = Rect.fromCenter(
        center: c + Offset(s * dx, -s * 0.2),
        width: s * 0.08,
        height: s * 0.18,
      );
      canvas
        ..drawOval(r, leaf)
        ..drawOval(r, stroke);
    }
    final body = Path()
      ..moveTo(c.dx - s * 0.13, c.dy - s * 0.12)
      ..quadraticBezierTo(
        c.dx,
        c.dy - s * 0.17,
        c.dx + s * 0.13,
        c.dy - s * 0.12,
      )
      ..lineTo(c.dx, c.dy + s * 0.26)
      ..close();
    canvas
      ..drawPath(body, Paint()..color = const Color(0xFFF2913A))
      ..drawPath(body, stroke);
    final line = Paint()
      ..color = const Color(0xFFD9762A)
      ..strokeWidth = (s * 0.02).clamp(1, 3)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = c.dy - s * 0.05 + i * s * 0.08;
      final half = s * (0.08 - i * 0.022);
      canvas.drawLine(
        Offset(c.dx - half, y),
        Offset(c.dx + half * 0.2, y),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(DecorationPainter old) =>
      old.pawColor != pawColor || !_sameKinds(old.kinds, kinds);

  static bool _sameKinds(List<DecorationKind> a, List<DecorationKind> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A paw print (4 toe ovals + pad) filling 60 % of the square.
void paintPawprint(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide * 0.6;
  final c = size.center(Offset.zero);
  final fill = Paint()..color = color;
  final edge = Paint()
    ..color = const Color(0xFF3A2E2A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = (s * 0.04).clamp(1, 3);
  final pad = Rect.fromCenter(
    center: c + Offset(0, s * 0.16),
    width: s * 0.5,
    height: s * 0.4,
  );
  canvas
    ..drawOval(pad, fill)
    ..drawOval(pad, edge);
  const toes = [(-0.33, -0.08), (-0.12, -0.3), (0.12, -0.3), (0.33, -0.08)];
  for (final (dx, dy) in toes) {
    final r = Rect.fromCenter(
      center: c + Offset(s * dx, s * dy),
      width: s * 0.18,
      height: s * 0.24,
    );
    canvas
      ..drawOval(r, fill)
      ..drawOval(r, edge);
  }
}
