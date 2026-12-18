import 'dart:ui' show Offset;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';

/// Sizes of the forest map per age mode (docs/ux/map.md §3), in pt.
final class MapMetrics {
  const MapMetrics._({
    required this.stoneDiameter,
    required this.stoneSpacing,
    required this.gladeHeight,
    required this.emblemSize,
    required this.uhuSize,
    required this.starSize,
    required this.pathWidth,
    required this.showSigns,
  });

  factory MapMetrics.forMode(AgeMode mode) =>
      mode == AgeMode.toddler ? toddler : junior;

  static const toddler = MapMetrics._(
    stoneDiameter: 96,
    stoneSpacing: 150,
    gladeHeight: 260,
    emblemSize: 128,
    uhuSize: 88,
    starSize: 22,
    pathWidth: 44,
    showSigns: false,
  );

  static const junior = MapMetrics._(
    stoneDiameter: 72,
    stoneSpacing: 120,
    gladeHeight: 240,
    emblemSize: 112,
    uhuSize: 72,
    starSize: 18,
    pathWidth: 36,
    showSigns: true,
  );

  final double stoneDiameter;
  final double stoneSpacing;
  final double gladeHeight;
  final double emblemSize;
  final double uhuSize;
  final double starSize;
  final double pathWidth;

  /// Junior only: a wooden sign with the chapter name.
  final bool showSigns;

  /// Extra tap area around a stone on every side.
  static const double stoneSlop = 8;

  /// Room above a section's last stone, so the next section does not cover
  /// the tips of its stars.
  static const double starHeadroom = 12;

  /// Max width of the map content column.
  static const double maxColumnWidth = 600;

  /// Height of the top cap (treetops + rainbow).
  static const double topCapHeight = 220;

  /// Stone x positions as fractions of the column width (repeating).
  static const List<double> stoneColumns = [0.5, 0.72, 0.5, 0.28];

  /// Where the current stone sits in the viewport (fraction from the top).
  static const double currentStoneViewportFraction = 0.55;
}

/// A stone placed on the map.
final class StoneSlot {
  const StoneSlot({required this.node, required this.x, required this.y});

  final LessonNode node;

  /// Fraction of the column width.
  final double x;

  /// Centre, in pt from the bottom of its section.
  final double y;
}

/// One list item: a glade and the stones of its chapter.
final class MapSection {
  const MapSection({
    required this.chapter,
    required this.bottom,
    required this.height,
    required this.stones,
  });

  final ChapterNode chapter;

  /// Distance of the section's bottom edge from the map's bottom, in pt.
  final double bottom;
  final double height;
  final List<StoneSlot> stones;
}

/// The whole map laid out bottom-up (chapter 1 at the bottom). Section
/// heights come from data, so scrolling to any stone needs no layout of
/// off-screen items (map.md §9).
final class MapLayout {
  const MapLayout._({
    required this.metrics,
    required this.sections,
    required this.pathPoints,
  });

  factory MapLayout.build(LessonMap map, MapMetrics metrics) {
    final sections = <MapSection>[];
    final points = <Offset>[];
    var bottom = 0.0;
    var k = 0;
    for (final chapter in map.chapters) {
      final stones = <StoneSlot>[];
      points.add(Offset(0.5, bottom + metrics.gladeHeight / 2));
      for (final (i, node) in chapter.lessons.indexed) {
        final x = MapMetrics.stoneColumns[k++ % MapMetrics.stoneColumns.length];
        final y = metrics.gladeHeight + (i + 0.5) * metrics.stoneSpacing;
        stones.add(StoneSlot(node: node, x: x, y: y));
        points.add(Offset(x, bottom + y));
      }
      final height =
          metrics.gladeHeight +
          chapter.lessons.length * metrics.stoneSpacing +
          MapMetrics.starHeadroom;
      sections.add(
        MapSection(
          chapter: chapter,
          bottom: bottom,
          height: height,
          stones: List.unmodifiable(stones),
        ),
      );
      bottom += height;
    }
    // The path ends in the top cap.
    points.add(Offset(0.5, bottom + MapMetrics.topCapHeight * 0.6));
    return MapLayout._(
      metrics: metrics,
      sections: List.unmodifiable(sections),
      pathPoints: List.unmodifiable(points),
    );
  }

  final MapMetrics metrics;
  final List<MapSection> sections;

  /// Path control points: x = column fraction, y = pt from the map bottom.
  final List<Offset> pathPoints;

  /// Height of all sections (without the top cap).
  double get sectionsHeight =>
      sections.isEmpty ? 0 : sections.last.bottom + sections.last.height;

  /// Height including the top cap.
  double get totalHeight => sectionsHeight + MapMetrics.topCapHeight;

  /// The section holding [lessonId], or `null`.
  MapSection? sectionOf(String lessonId) {
    for (final s in sections) {
      if (s.stones.any((t) => t.node.lessonId == lessonId)) return s;
    }
    return null;
  }

  /// The stone of [lessonId], or `null`.
  StoneSlot? stoneOf(String lessonId) {
    for (final s in sections) {
      for (final t in s.stones) {
        if (t.node.lessonId == lessonId) return t;
      }
    }
    return null;
  }

  /// Centre of [lessonId]'s stone in pt from the map bottom, or `null`.
  double? stoneY(String lessonId) {
    final section = sectionOf(lessonId);
    final stone = stoneOf(lessonId);
    if (section == null || stone == null) return null;
    return section.bottom + stone.y;
  }

  /// Scroll offset (reversed list: 0 = bottom) that puts [lessonId] at
  /// [MapMetrics.currentStoneViewportFraction] of the viewport height.
  double scrollOffsetFor(
    String? lessonId, {
    required double viewport,
    required double bottomPadding,
    required double maxExtent,
  }) {
    final y = lessonId == null ? sectionsHeight : stoneY(lessonId);
    if (y == null) return 0;
    final fromBottom = viewport * (1 - MapMetrics.currentStoneViewportFraction);
    final offset = y + bottomPadding - fromBottom;
    return offset.clamp(0, maxExtent < 0 ? 0 : maxExtent);
  }

  /// Uhu's x (column fraction) next to a stone at [stoneX] (map.md §3).
  static double uhuX(double stoneX) =>
      stoneX < 0.4 ? stoneX + 0.30 : stoneX - 0.30;
}
