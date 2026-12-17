import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.parse(name);

void main() {
  late TestFeedback feedback;

  setUp(() => feedback = TestFeedback());

  Future<void> pumpBoard(WidgetTester tester, Widget board) async {
    usePhoneScreen(tester, size: const Size(380, 420));
    await tester.pumpWidget(
      testApp(Center(child: RepaintBoundary(child: board)), feedback),
    );
  }

  testWidgets('initial 8×8 board', (tester) async {
    await pumpBoard(tester, ChessBoard(position: Position.initial()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ChessBoard),
      matchesGoldenFile('goldens/board_initial_8x8.png'),
    );
  });

  testWidgets('5×5 beaver selected, with a glow hint', (tester) async {
    await pumpBoard(
      tester,
      ChessBoard(
        position: Position.fromPieces(
          size: BoardSize(5, 5),
          pieces: {sq('c3'): Piece.whiteRook},
        ),
        ageMode: AgeMode.toddler,
        interactiveSides: InteractiveSides.sun,
        glowSquares: {sq('e3')},
      ),
    );
    await tester.pump();
    // Squares are hit-tested by the board's own Listener; the semantics
    // overlay only locates the square.
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('sem-c3'))));
    // The glow loops forever: freeze at a fixed time instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(ChessBoard),
      matchesGoldenFile('goldens/board_5x5_beaver_highlights.png'),
    );
  });

  testWidgets('coordinates stay above glow and highlights (V1)', (
    tester,
  ) async {
    // Rank 3 highlighted like board_j2 ("this is path 3"), a glow on c1
    // under the file letter "c", and a rook on a1 above its labels.
    await pumpBoard(
      tester,
      ChessBoard(
        position: Position.fromPieces(
          size: BoardSize(8, 8),
          pieces: {sq('a1'): Piece.whiteRook, sq('e8'): Piece.blackKing},
        ),
        showCoordinates: true,
        glowSquares: {sq('c1')},
        decorations: {
          for (final f in 'abcdefgh'.split(''))
            sq('${f}3'): BoardDecoration.single(DecorationKind.highlight),
        },
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(ChessBoard),
      matchesGoldenFile('goldens/board_coordinates_over_overlays.png'),
    );
  });

  testWidgets('king in check with last move', (tester) async {
    final before = Position.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 0 1');
    const move = Move(Square(0, 0), Square(0, 7));
    await pumpBoard(
      tester,
      ChessBoard(position: before.play(move), lastMove: move),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ChessBoard),
      matchesGoldenFile('goldens/board_check.png'),
    );
  });

  testWidgets('all 12 animals at 40 pt on both square colors', (
    tester,
  ) async {
    await pumpBoard(
      tester,
      SizedBox(
        width: 8 * 40 + 12,
        child: ChessBoard(
          position: Position.fromFen(
            '3k4/8/rnbq4/RNBQ4/bpn5/PBP4K/8/8 w - - 0 1',
          ),
          interactiveSides: InteractiveSides.none,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ChessBoard),
      matchesGoldenFile('goldens/pieces_small.png'),
    );
  });
}
