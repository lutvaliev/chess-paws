import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// Contact sheets of the Stage 6 art (docs/ux/rewards.md §7), without text.
void main() {
  Future<void> pumpSheet(WidgetTester tester, Size size, Widget sheet) async {
    usePhoneScreen(tester, size: size);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('sheet'),
          child: ColoredBox(color: ForestPalette.cream, child: sheet),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  }

  Future<void> expectSheet(String name) => expectLater(
    find.byKey(const ValueKey('sheet')),
    matchesGoldenFile('goldens/$name.png'),
  );

  /// 6 animals (columns) × 5 costumes (rows) on the squares of one theme.
  Widget board(ChessPawsColors colors, double square, {required int shift}) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (row, costume) in Costume.values.indexed)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (column, animal) in ForestAnimal.values.indexed)
                  ColoredBox(
                    color: (row + column + shift).isEven
                        ? colors.lightSquare
                        : colors.darkSquare,
                    child: AnimalPiece(
                      piece: animal.piece,
                      size: square,
                      costume: costume,
                    ),
                  ),
              ],
            ),
        ],
      );

  testWidgets('costumes at 40 pt, every animal on both square colors', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      const Size(510, 630),
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final colors in ChessPawsColors.boardThemes.values)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                board(colors, 40, shift: 0),
                board(colors, 40, shift: 1),
              ],
            ),
        ],
      ),
    );
    await expectSheet('costumes_40');
  });

  testWidgets('costumes at 88 pt', (tester) async {
    await pumpSheet(
      tester,
      const Size(548, 1360),
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final colors in ChessPawsColors.boardThemes.values)
            board(colors, 88, shift: 0),
        ],
      ),
    );
    await expectSheet('costumes_88');
  });

  testWidgets('stickers, tiles and glyphs in all states', (tester) async {
    final rewards =
        jsonDecode(File('assets/content/rewards.json').readAsStringSync())
            as Map<String, dynamic>;
    final art = [
      for (final s in rewards['stickers'] as List<dynamic>)
        (s as Map<String, dynamic>)['art'] as Map<String, dynamic>,
    ];
    Widget row(List<Widget> children) => Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
    // 11 stickers of 88 pt fit a line; each sticker state grows by one line
    // as chapters bring their stickers.
    final linesPerState = ((art.length + 1) / 11).ceil();
    await pumpSheet(
      tester,
      Size(1064, 1380 + 3 * 96.0 * (linesPerState - 3)),
      Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final state in StickerState.values)
              row([
                for (final a in art)
                  Sticker(
                    kind: a['kind'] as String,
                    id: a['id'] as String,
                    size: 88,
                    state: state,
                  ),
                Sticker(kind: 'leaf', id: 'unknown', size: 88, state: state),
              ]),
            for (final state in RewardTileState.values)
              row([
                for (final id in [null, for (final c in Costume.values) c.id])
                  CostumeTileArt(costumeId: id, size: 88, state: state),
                for (final id in ChessPawsColors.boardThemes.keys)
                  ThemeTileArt(themeId: id, size: 88, state: state),
              ]),
            row([
              const QuestLeaf(size: 88),
              const NewStar(),
              const NewStar(size: 48),
              const CheckDisc(),
              for (final fill in const [
                ForestPalette.playGreen,
                ForestPalette.gold,
                ForestPalette.sage,
              ])
                ColoredBox(
                  color: fill,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        AlbumGlyph(),
                        WardrobeGlyph(),
                        AlbumGlyph(width: 80),
                        WardrobeGlyph(size: 72),
                      ],
                    ),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );
    await expectSheet('stickers');
  });
}
