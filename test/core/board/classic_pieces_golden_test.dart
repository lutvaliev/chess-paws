import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// Contact sheet of the real chess pieces next to their animals (D-036).
void main() {
  testWidgets('classic pieces, both teams, every board', (tester) async {
    usePhoneScreen(tester, size: const Size(560, 860));
    Widget row(ChessPawsColors colors, Side side, PieceSet pieces, int shift) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final size in const [56.0, 34.0])
              for (final (i, type) in PieceType.values.indexed)
                ColoredBox(
                  color: (i + shift).isEven
                      ? colors.lightSquare
                      : colors.darkSquare,
                  child: AnimalPiece(
                    piece: Piece(side, type),
                    size: size,
                    pieces: pieces,
                  ),
                ),
          ],
        );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('sheet'),
          child: ColoredBox(
            color: Colors.white,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Large, as on a tablet: every joint shows.
                for (final side in Side.values)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final type in PieceType.values)
                        AnimalPiece(
                          piece: Piece(side, type),
                          size: 92,
                          pieces: PieceSet.classic,
                        ),
                    ],
                  ),
                for (final side in Side.values)
                  row(ChessPawsColors.glade, side, PieceSet.animals, 0),
                for (final colors in ChessPawsColors.boardThemes.values)
                  for (final (i, side) in Side.values.indexed)
                    row(colors, side, PieceSet.classic, i),
                for (final (i, side) in Side.values.indexed)
                  row(ChessPawsColors.glade, side, PieceSet.classic, i + 1),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byKey(const ValueKey('sheet')),
      matchesGoldenFile('goldens/classic_pieces.png'),
    );
  });
}
