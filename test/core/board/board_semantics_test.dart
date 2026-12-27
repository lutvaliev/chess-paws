import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/piece_set.dart';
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

  group('real chess pieces (D-036)', () {
    String label(String lang, Piece piece) => describeSquare(
      l10n: lookupAppLocalizations(Locale(lang)),
      square: sq('e4'),
      piece: piece,
      selected: false,
      isTarget: false,
      isCapture: false,
      glowing: false,
      inCheck: false,
      lastMove: false,
      movable: false,
      pieces: PieceSet.classic,
    ).label;
    String say(String lang, String fen, String uci) {
      final p = Position.fromFen(fen);
      final move = Move.fromUci(uci);
      return announceMove(
        lookupAppLocalizations(Locale(lang)),
        p.describe(move),
        p.play(move),
        pieces: PieceSet.classic,
      );
    }

    test('squares name the piece and agree with it', () {
      expect(
        [for (final t in PieceType.values) label('en', Piece(Side.white, t))],
        [
          for (final n in ['pawn', 'knight', 'bishop', 'rook', 'queen', 'king'])
            'e4, Sun $n',
        ],
      );
      expect(label('ru', Piece.whiteRook), 'e4, Солнечная ладья');
      expect(label('ru', Piece.blackQueen), 'e4, Лунный ферзь');
      expect(label('az', Piece.blackPawn), 'e4, Ay piyadası');
    });

    test('no animal is named in any language', () {
      const promotes = '1n2k3/P7/8/8/8/8/8/4K3 w - - 0 1';
      expect(
        [
          for (final lang in ['en', 'ru', 'az']) ...[
            say(lang, promotes, 'a7b8q'),
            say(lang, promotes, 'a7a8n'),
            say(lang, '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1', 'e1e2'),
          ],
        ],
        [
          'Pawn becomes queen. Moon king is in check',
          'Pawn becomes knight',
          'Sun king takes rook on e2',
          'Пешка становится ферзём. Лунный король под шахом',
          'Пешка становится конём',
          'Солнечный король берёт ладью на e2',
          'Piyada vəzirə çevrilir. Ay şahı şah altındadır',
          'Piyada ata çevrilir',
          'Günəş şahı e2 xanasında topu götürür',
        ],
      );
    });
  });
}
