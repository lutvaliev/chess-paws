import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// WCAG contrast; a translucent [a] is blended over [b] first.
double contrast(Color a, Color b) {
  final la = Color.alphaBlend(a, b).computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('contrast (rewards.md §7.5)', () {
    for (final MapEntry(key: id, value: c)
        in ChessPawsColors.boardThemes.entries) {
      test(id, () {
        void atLeast(double minimum, double actual, String what) =>
            expect(actual, greaterThanOrEqualTo(minimum), reason: what);

        atLeast(1.95, contrast(c.lightSquare, c.darkSquare), 'squares');
        atLeast(4, contrast(c.sunFur, c.moonFur), 'teams');
        atLeast(1.15, contrast(c.lastMove, c.darkSquare), 'last move');
        atLeast(3, contrast(c.boardFrame, ForestPalette.cream), 'frame');
        for (final (name, square) in [
          ('light', c.lightSquare),
          ('dark', c.darkSquare),
        ]) {
          atLeast(5, contrast(c.pieceOutline, square), 'outline on $name');
          atLeast(2.7, contrast(c.moonFur, square), 'Moon on $name');
          atLeast(1.25, contrast(c.sunFur, square), 'Sun on $name');
          atLeast(4.5, contrast(c.coordinate, square), 'labels on $name');
          atLeast(2.4, contrast(c.moveDot, square), 'move dot on $name');
          if (id != 'meadow') {
            atLeast(
              2.5,
              contrast(c.selectionBorder, square),
              'selection on $name',
            );
          }
        }
        final dot = Color.alphaBlend(c.moveDot, c.darkSquare);
        atLeast(3, contrast(c.lightSquare, dot), 'move dot rim');
      });
    }
  });

  test('every theme in rewards.json has colors; unknown = meadow', () {
    final rewards =
        jsonDecode(File('assets/content/rewards.json').readAsStringSync())
            as Map<String, dynamic>;
    final ids = [
      for (final t in rewards['themes'] as List<dynamic>)
        (t as Map<String, dynamic>)['id'],
    ];
    expect(ChessPawsColors.boardThemes.keys, unorderedEquals(ids));
    expect(ChessPawsColors.boardTheme('meadow'), ChessPawsColors.glade);
    expect(ChessPawsColors.boardTheme('lava'), ChessPawsColors.glade);
    expect(ChessPawsColors.boardTheme(null), ChessPawsColors.glade);
  });

  testWidgets('the theme changes the board and nothing outside', (
    tester,
  ) async {
    usePhoneScreen(tester);
    late ChessPawsColors outside;
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            Builder(
              builder: (context) {
                outside = ChessPawsColors.of(context);
                return const SizedBox();
              },
            ),
            Expanded(
              child: BoardThemeScope(
                themeId: 'winter',
                child: ChessBoard(position: Position.initial()),
              ),
            ),
          ],
        ),
        TestFeedback(),
      ),
    );
    expect(outside, ChessPawsColors.glade);
    expect(
      ChessPawsColors.of(tester.element(find.byKey(const ValueKey('squares')))),
      ChessPawsColors.winter,
    );
  });
}
