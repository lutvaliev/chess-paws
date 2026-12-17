import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/features/map/map_layout.dart';
import 'package:chess_paws/features/map/widgets/forest_painters.dart';
import 'package:chess_paws/features/map/widgets/map_glade.dart';
import 'package:chess_paws/features/map/widgets/map_stone.dart';
import 'package:chess_paws/features/map/widgets/map_uhu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Where Uhu is drawn inside a section, and how he arrives.
final class UhuPlacement {
  const UhuPlacement({
    required this.lessonId,
    required this.child,
  });

  /// The stone he sits next to.
  final String lessonId;

  /// The [MapUhu] widget (built by the screen; it owns his state).
  final Widget child;
}

/// One list item of the map: background, glade and stones of a chapter
/// (map.md §2, §9). Stones and Uhu sit on top of a static painter.
class MapSectionView extends StatelessWidget {
  const MapSectionView({
    required this.section,
    required this.index,
    required this.layout,
    required this.width,
    required this.gladeLabel,
    required this.onStoneTap,
    required this.onGladeTap,
    this.title,
    this.uhu,
    this.kick = 0,
    this.popStarsFor,
    this.waking = false,
    this.onWoke,
    super.key,
  });

  final MapSection section;

  /// Chapter index (tree seed).
  final int index;
  final MapLayout layout;

  /// Full screen width (background fills it; the column is centred).
  final double width;
  final String gladeLabel;
  final String? title;
  final ValueChanged<LessonNode> onStoneTap;
  final VoidCallback onGladeTap;
  final UhuPlacement? uhu;

  /// Idle prompt counter for the current stone.
  final int kick;

  /// Lesson whose stars pop in.
  final String? popStarsFor;
  final bool waking;
  final VoidCallback? onWoke;

  @override
  Widget build(BuildContext context) {
    final m = layout.metrics;
    final column = width.clamp(0.0, MapMetrics.maxColumnWidth);
    final left = (width - column) / 2;
    final frame = SectionFrame(
      columnLeft: left,
      columnWidth: column,
      bottom: section.bottom,
      height: section.height,
    );
    final box = MapStone.boxSize(m.stoneDiameter);
    final gladeCentreY = section.height - m.gladeHeight / 2;
    final children = <Widget>[
      Positioned.fill(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: SectionBackgroundPainter(
                frame: frame,
                pathPoints: layout.pathPoints,
                pathWidth: m.pathWidth,
                gladeHeight: m.gladeHeight,
                seed: index + 1,
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: gladeCentreY - m.emblemSize * 0.6,
        child: Center(
          // Journey order for screen readers: glade, then its stones,
          // bottom to top (map.md §10).
          child: Semantics(
            sortKey: OrdinalSortKey(index * 1000.0),
            child: MapGlade(
              chapter: section.chapter,
              emblemSize: m.emblemSize,
              label: gladeLabel,
              title: title,
              onTap: onGladeTap,
              waking: waking,
              onWoke: onWoke,
            ),
          ),
        ),
      ),
    ];
    for (final (i, stone) in section.stones.indexed) {
      final cx = left + stone.x * column;
      final cy = section.height - stone.y;
      final id = stone.node.lessonId;
      final current = stone.node.status == LessonStatus.current;
      children.add(
        Positioned(
          left: cx - box / 2,
          top: cy - box / 2,
          child: Semantics(
            sortKey: OrdinalSortKey(index * 1000.0 + i + 1),
            child: MapStone(
              key: ValueKey('stone-$id'),
              node: stone.node,
              diameter: m.stoneDiameter,
              starSize: m.starSize,
              onTap: onStoneTap,
              phase: (i * 0.37) % 1,
              kick: current ? kick : 0,
              popStars: popStarsFor == id,
            ),
          ),
        ),
      );
    }
    final placement = uhu;
    if (placement != null) {
      final stone = section.stones
          .where((s) => s.node.lessonId == placement.lessonId)
          .firstOrNull;
      if (stone != null) {
        final ux = left + MapLayout.uhuX(stone.x) * column;
        final stoneBottom = section.height - stone.y + m.stoneDiameter / 2;
        children.add(
          Positioned(
            left: ux - m.uhuSize * 0.6,
            top: stoneBottom - MapUhu.heightFor(m.uhuSize),
            child: Semantics(
              sortKey: OrdinalSortKey(index * 1000.0 + 999),
              child: placement.child,
            ),
          ),
        );
      }
    }
    return SizedBox(
      width: width,
      height: section.height,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }
}
