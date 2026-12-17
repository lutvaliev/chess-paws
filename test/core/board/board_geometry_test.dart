import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_geometry.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  group('BoardSizing.squareSize', () {
    test('8×8 on a 375 pt phone: 367 / 8 floored', () {
      expect(
        BoardSizing.squareSize(const Size(367, 600), BoardSize.standard),
        45,
      );
    });

    test('5×5 on a phone: ≥ 64 pt for toddlers', () {
      final s = BoardSizing.squareSize(const Size(367, 600), BoardSize(5, 5));
      expect(s, 73);
      expect(s, greaterThanOrEqualTo(64));
    });

    test('3×3 is capped at 112 pt', () {
      expect(
        BoardSizing.squareSize(const Size(800, 1000), BoardSize(3, 3)),
        112,
      );
    });

    test('height limits tall boards; board side ≤ 720', () {
      expect(
        BoardSizing.squareSize(const Size(400, 240), BoardSize(3, 8)),
        30,
      );
      expect(
        BoardSizing.squareSize(const Size(2000, 2000), BoardSize.standard),
        90,
      );
    });

    test('never negative', () {
      expect(BoardSizing.squareSize(Size.zero, BoardSize(3, 3)), 0);
    });
  });

  group('BoardGeometry', () {
    const sun = BoardGeometry(
      size: BoardSize.standard,
      squareSize: 40,
      orientation: BoardOrientation.sunAtBottom,
    );
    const moon = BoardGeometry(
      size: BoardSize.standard,
      squareSize: 40,
      orientation: BoardOrientation.moonAtBottom,
    );

    test('a1 is bottom-left with Sun at the bottom', () {
      expect(sun.topLeftOf(sq('a1')), const Offset(0, 280));
      expect(sun.topLeftOf(sq('h8')), const Offset(280, 0));
      expect(sun.boardSize, const Size(320, 320));
    });

    test('flipped: a1 is top-right', () {
      expect(moon.topLeftOf(sq('a1')), const Offset(280, 0));
      expect(moon.squareAt(const Offset(5, 5)), sq('h1'));
    });

    test('squareAt round-trips centres and rejects off-board points', () {
      for (final g in [sun, moon]) {
        for (final s in BoardSize.standard.squares) {
          expect(g.squareAt(g.centerOf(s)), s);
        }
        expect(g.squareAt(const Offset(-1, 10)), isNull);
        expect(g.squareAt(const Offset(10, 320)), isNull);
      }
    });

    test('rectangular boards', () {
      final g = BoardGeometry(
        size: BoardSize(4, 6),
        squareSize: 50,
        orientation: BoardOrientation.sunAtBottom,
      );
      expect(g.boardSize, const Size(200, 300));
      expect(g.squareAt(const Offset(199, 299)), sq('d1'));
      expect(g.squareAt(const Offset(201, 10)), isNull);
    });

    test('display order: top row first, left to right, follows flip', () {
      expect(sun.squaresInDisplayOrder.first, sq('a8'));
      expect(sun.squaresInDisplayOrder.last, sq('h1'));
      expect(moon.squaresInDisplayOrder.first, sq('h1'));
      expect(moon.squaresInDisplayOrder.last, sq('a8'));
    });

    test('pickup slop: an empty square near a piece picks the piece', () {
      // Finger 4 pt right of b1's edge, on empty c1.
      final point = sun.rectOf(sq('c1')).centerLeft + const Offset(4, 0);
      Square? pick({required bool pickable}) => sun.pickupSquareAt(
        point,
        isEmpty: (s) => s == sq('c1'),
        isPickable: (s) => pickable && s == sq('b1'),
      );
      expect(pick(pickable: true), sq('b1'));
      expect(pick(pickable: false), sq('c1'));
      // Beyond the slop it stays on the empty square.
      final far = sun.rectOf(sq('c1')).center;
      expect(
        sun.pickupSquareAt(
          far,
          isEmpty: (s) => true,
          isPickable: (s) => s == sq('b1'),
        ),
        sq('c1'),
      );
    });
  });
}
