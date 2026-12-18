import 'package:chess_paws/core/widgets/forest/uhu_art.dart';
import 'package:flutter/material.dart';

/// Still picture of Uhu the owl until the Rive character exists (painted in
/// code, see `uhu_art.dart`).
class UhuPlaceholder extends StatelessWidget {
  const UhuPlaceholder({this.size = 160, this.dozing = false, super.key});

  final double size;

  /// Eyes half closed (idle help is over, map.md §6 / lesson.md §6).
  final bool dozing;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: UhuPainter(dozing: dozing),
        ),
      ),
    );
  }
}
