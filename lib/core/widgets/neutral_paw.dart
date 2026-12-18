import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/widgets.dart';

/// Stands in for a picture the app does not know (newer content than art).
class NeutralPaw extends StatelessWidget {
  const NeutralPaw({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const _PawPainter(),
  );
}

class _PawPainter extends CustomPainter {
  const _PawPainter();

  @override
  void paint(Canvas canvas, Size size) =>
      paintPawprint(canvas, size, ForestPalette.neutralPaw);

  @override
  bool shouldRepaint(_PawPainter oldDelegate) => false;
}
