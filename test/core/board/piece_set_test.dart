// Real chess pieces on the shared board (D-036): every place that draws a
// piece follows the scope.
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  Iterable<AnimalPiecePainter> painters(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.painter)
      .whereType<AnimalPiecePainter>();
  Set<PieceSet> shown(WidgetTester tester) => {
    for (final p in painters(tester)) p.pieces,
  };

  final promotion = ChessBoard(
    position: Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
  );
  Widget app(PieceSet? pieces, [Widget? board]) => testApp(
    pieces == null
        ? promotion
        : PieceSetScope(pieces: pieces, child: board ?? promotion),
    TestFeedback(),
  );

  testWidgets('without a scope the board shows animals', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(app(null));
    expect(shown(tester), {PieceSet.animals});
    expect(find.bySemanticsLabel('a7, Sun Bunny'), findsOneWidget);
  });

  testWidgets('board, promotion chooser and names follow the scope', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(app(PieceSet.classic));
    expect(shown(tester), {PieceSet.classic});
    expect(find.bySemanticsLabel('a7, Sun pawn'), findsOneWidget);
    for (final square in ['a7', 'a8']) {
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('sem-$square'))),
      );
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
    expect(find.bySemanticsLabel('Rook'), findsOneWidget);
    expect(
      find.bySemanticsLabel('What should the pawn become?'),
      findsOneWidget,
    );
    expect(painters(tester), hasLength(7));
    expect(shown(tester), {PieceSet.classic});
  });

  testWidgets('the drag layer and a taken piece follow the scope', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final before = Position.fromFen('7k/8/8/8/8/r7/8/R6K w - - 0 1');
    final move = Move.fromUci('a1a3');
    await tester.pumpWidget(
      app(PieceSet.classic, ChessBoard(position: before)),
    );
    final a1 = tester.getCenter(find.byKey(const ValueKey('sem-a1')));
    final drag = await tester.startGesture(a1);
    await drag.moveBy(const Offset(0, -30));
    await drag.moveBy(const Offset(0, -10));
    await tester.pump();
    expect(find.byKey(const ValueKey('drag-layer')), findsOneWidget);
    expect(shown(tester), {PieceSet.classic});
    await drag.cancel();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      app(
        PieceSet.classic,
        ChessBoard(position: before.play(move), lastMove: move),
      ),
    );
    await tester.pump(const Duration(milliseconds: 230));
    await tester.pump(const Duration(milliseconds: 50));
    expect(shown(tester), {PieceSet.classic});
    await tester.pumpAndSettle();
  });

  testWidgets('a new set fades in over the old one', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(app(PieceSet.animals));
    await tester.pumpWidget(app(PieceSet.classic));
    await tester.pump(const Duration(milliseconds: 200));
    expect(shown(tester), PieceSet.values.toSet());
    await tester.pumpAndSettle();
    expect(shown(tester), {PieceSet.classic});
  });

  test('another set repaints; classic pieces wear no costume', () {
    AnimalPiecePainter painter(PieceSet pieces) => AnimalPiecePainter(
      piece: Piece.whiteKing,
      colors: ChessPawsColors.glade,
      pieces: pieces,
    );
    expect(
      painter(PieceSet.classic).shouldRepaint(painter(PieceSet.animals)),
      isTrue,
    );
    expect(
      painter(PieceSet.classic).shouldRepaint(painter(PieceSet.classic)),
      isFalse,
    );
  });
}
