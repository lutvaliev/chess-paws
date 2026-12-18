import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/features/map/debug_menu.dart';
import 'package:chess_paws/features/map/widgets/map_actions.dart';
import 'package:chess_paws/features/map/widgets/map_glade.dart';
import 'package:chess_paws/features/map/widgets/map_stone.dart';
import 'package:chess_paws/features/map/widgets/map_uhu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

/// No button of the map covers anything a child looks at or taps
/// (docs/ux/rewards.md §2.1).
void main() {
  final sign = find.byKey(const ValueKey('glade-sign-text'));
  final viewport = find.byKey(const ValueKey('map-viewport'));
  final shelf = find.byKey(const ValueKey('map-shelf'));

  Iterable<Rect> rects(WidgetTester tester, Finder finder) => [
    for (final e in finder.evaluate())
      tester.getRect(find.byElementPredicate((x) => x == e)),
  ];

  /// What is drawn of stones, Uhu, glades and signs is clear of the shelf
  /// and of every button.
  void expectClear(WidgetTester tester) {
    final view = tester.getRect(viewport);
    final covers = [
      tester.getRect(shelf),
      for (final f in [
        find.byType(MapButton),
        find.byType(ContinueButton),
        find.byType(IconButton),
        find.byType(DebugMenuButton),
      ])
        ...rects(tester, f),
    ];
    expect(covers.length, greaterThanOrEqualTo(8));
    for (final f in [
      find.byType(MapStone),
      find.byType(MapUhu),
      find.byType(MapGlade),
      sign,
    ]) {
      for (final whole in rects(tester, f)) {
        // The map is clipped to its viewport.
        if (!whole.overlaps(view)) continue;
        final seen = whole.intersect(view);
        for (final cover in covers) {
          expect(seen.overlaps(cover), isFalse, reason: '$f $seen / $cover');
        }
      }
    }
  }

  for (final mode in AgeMode.values) {
    for (final size in const [Size(320, 568), Size(375, 667), Size(430, 932)]) {
      for (final place in ['first', 'middle', 'last']) {
        testWidgets('$place lesson, ${mode.name}, $size', (tester) async {
          // Lesson ids in journey order.
          final ids = [
            for (final c in (await tester.runAsync(
              () => ContentRepository(rootBundle).load(),
            ))!.chapters.chaptersFor(mode))
              ...c.lessonsFor(mode),
          ];
          final i = switch (place) {
            'first' => 0,
            'middle' => ids.length ~/ 2,
            _ => ids.length - 1,
          };
          final app = AppHarness(tester);
          await app.boot(
            mode: mode,
            size: size,
            locale: const Locale('ru'),
            done: {for (final id in ids.take(i)) id: 3},
          );
          await app.advance(1);
          expect(tester.takeException(), isNull);

          final view = tester.getRect(viewport);
          expect(view.bottom, tester.getRect(shelf).top);
          expect(tester.getRect(shelf).bottom, size.height);
          expectClear(tester);

          // The current stone with room for its stars, and Uhu: whole.
          final stone = tester.getRect(
            find.byKey(ValueKey('stone-${ids[i]}')),
          );
          final uhu = tester.getRect(find.byType(MapUhu));
          final group = Rect.fromLTRB(
            stone.left,
            stone.top - 24,
            stone.right,
            stone.bottom,
          ).expandToInclude(uhu);
          expect(view.expandToInclude(group), view, reason: '$group');

          // Any scroll position, down to the first glade and its sign.
          for (var k = 0; k < 4; k++) {
            await tester.drag(
              find.byKey(const ValueKey('map-list')),
              Offset(0, k.isEven ? 130 : -410),
              warnIfMissed: false,
            );
            await app.advance(0.6);
            expectClear(tester);
          }
          for (var k = 0; k < 12; k++) {
            await tester.fling(
              find.byKey(const ValueKey('map-list')),
              const Offset(0, -300),
              2000,
              warnIfMissed: false,
            );
            await app.advance(0.6);
          }
          await app.advance(2);
          expectClear(tester);
          final glades = rects(tester, find.byType(MapGlade)).toList()
            ..sort((a, b) => a.top.compareTo(b.top));
          expect(view.expandToInclude(glades.last), view);
          if (mode == AgeMode.junior) {
            final signs = rects(tester, sign).toList()
              ..sort((a, b) => a.top.compareTo(b.top));
            expect(view.expandToInclude(signs.last), view);
          }
        });
      }
    }
  }

  testWidgets('the shelf includes the bottom safe area', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    addTearDown(tester.view.resetPadding);
    final app = AppHarness(tester);
    await app.boot(size: const Size(430, 932));
    expect(tester.getRect(shelf).bottom, 932);
    for (final rect in rects(tester, find.byType(MapButton))) {
      expect(rect.bottom, lessThanOrEqualTo(932 - 34));
    }
    expectClear(tester);
  });
}
