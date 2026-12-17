import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  SquareSemantics describe({
    Piece? piece,
    bool selected = false,
    bool isTarget = false,
    bool isCapture = false,
    bool movable = false,
    bool inCheck = false,
  }) => describeSquare(
    l10n: en,
    square: sq('e4'),
    piece: piece,
    selected: selected,
    isTarget: isTarget,
    isCapture: isCapture,
    glowing: false,
    inCheck: inCheck,
    lastMove: false,
    movable: movable,
  );

  test('labels always include the coordinate', () {
    expect(describe().label, 'e4, empty');
    expect(describe(piece: Piece.blackKnight).label, 'e4, Moon Pony');
    expect(
      describe(piece: Piece.whiteBishop).label,
      'e4, Sun Little elephant',
    );
  });

  test('hints and actions', () {
    expect(describe(piece: Piece.whitePawn, movable: true).tapHint, 'Select');
    final target = describe(isTarget: true);
    expect(target.hint, 'can move here');
    expect(target.tapHint, 'Move here');
    expect(
      describe(piece: Piece.blackPawn, isTarget: true, isCapture: true).hint,
      'can capture',
    );
    expect(
      describe(piece: Piece.whiteKing, selected: true, inCheck: true).hint,
      'selected, in check',
    );
  });

  test('announcements', () {
    final p = Position.initial();
    final move = Move.fromUci('g1f3');
    expect(
      announceMove(en, p.describe(move), p.play(move)),
      'Sun Pony to f3',
    );
    final mate = Position.fromFen(
      'rnbqkbnr/ppppp2p/5p2/6p1/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 3',
    );
    final qh5 = Move.fromUci('d1h5');
    expect(
      announceMove(en, mate.describe(qh5), mate.play(qh5)),
      'Sun Fox to h5. Moon Lion is in check',
    );
  });
}
