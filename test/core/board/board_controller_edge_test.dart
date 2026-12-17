// Edge cases a 4-year-old produces: double/triple taps, taps while a
// promotion waits, host changes mid-selection, positions with no moves.
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:flutter_test/flutter_test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  late List<BoardEvent> events;

  BoardController make(
    Position position, {
    InteractiveSides sides = InteractiveSides.both,
    PromotionPolicy policy = PromotionPolicy.ask,
    bool enabled = true,
  }) {
    events = [];
    return BoardController(
      position: position,
      onEvent: events.add,
      interactiveSides: sides,
      promotionPolicy: policy,
      enabled: enabled,
    );
  }

  List<Type> types() => [for (final e in events) e.runtimeType];

  /// A finger tap: touch-down + touch-up on the same square.
  void fingerTap(BoardController c, Square? s) {
    c
      ..pointerDown(s)
      ..pointerUp(s);
  }

  void reconfigure(
    BoardController c,
    Position p, {
    InteractiveSides sides = InteractiveSides.both,
    PromotionPolicy policy = PromotionPolicy.ask,
    bool enabled = true,
  }) => c.configure(
    position: p,
    interactiveSides: sides,
    promotionPolicy: policy,
    enabled: enabled,
  );

  final promo = Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1');

  group('rapid taps', () {
    test('double tap on a piece: select then deselect, no mistake', () {
      final c = make(Position.initial());
      fingerTap(c, sq('e2'));
      fingerTap(c, sq('e2'));
      expect(c.selected, isNull);
      expect(types(), [PieceSelected, SelectionCleared]);
    });

    test('triple tap on a piece ends selected', () {
      final c = make(Position.initial());
      for (var i = 0; i < 3; i++) {
        fingerTap(c, sq('e2'));
      }
      expect(c.selected, sq('e2'));
      expect(types(), [PieceSelected, SelectionCleared, PieceSelected]);
    });

    test('double tap on the target square moves exactly once', () {
      final c = make(Position.initial());
      fingerTap(c, sq('e2'));
      fingerTap(c, sq('e4'));
      // The host has not rebuilt yet: the second tap hits an empty square
      // in the old position and must not produce a second move.
      fingerTap(c, sq('e4'));
      expect(events.whereType<MoveChosen>(), hasLength(1));
      expect(events.whereType<IllegalAttempt>(), isEmpty);
    });

    test('hammering an empty square with nothing selected: ticks only', () {
      final c = make(Position.initial());
      for (var i = 0; i < 10; i++) {
        fingerTap(c, sq('e4'));
      }
      expect(events, everyElement(isA<EmptySquareTouched>()));
      expect(c.selected, isNull);
    });

    test('hammering an opponent piece never selects', () {
      final c = make(Position.initial());
      for (var i = 0; i < 5; i++) {
        fingerTap(c, sq('e7'));
      }
      expect(c.selected, isNull);
      expect(events, everyElement(isA<NotYourTurn>()));
      expect(
        events.cast<NotYourTurn>().every((e) => e.reported),
        isTrue,
      );
    });

    test('repeated illegal taps keep the selection, one event each', () {
      final c = make(Position.initial());
      fingerTap(c, sq('g1'));
      for (var i = 0; i < 4; i++) {
        fingerTap(c, sq('g4'));
      }
      expect(c.selected, sq('g1'));
      expect(events.whereType<IllegalAttempt>(), hasLength(4));
    });

    test('touch-down on another own piece switches; its up is silent', () {
      final c = make(Position.initial());
      fingerTap(c, sq('e2'));
      fingerTap(c, sq('d2'));
      expect(c.selected, sq('d2'));
      expect(types(), [PieceSelected, PieceSelected]);
    });
  });

  group('drag oddities', () {
    test('drag hover over a non-legal square emits nothing', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragHover(sq('g3'))
        ..dragHover(sq('g4'));
      expect(events.whereType<HoverEnteredLegal>(), isEmpty);
      c.dragHover(sq('f3'));
      expect(events.last, isA<HoverEnteredLegal>());
      // Hovering the same square again is not a new event.
      final n = events.length;
      c.dragHover(sq('f3'));
      expect(events, hasLength(n));
    });

    test('hover leaving the board clears the hovered square', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragHover(sq('f3'))
        ..dragHover(null);
      expect(c.hovered, isNull);
      expect(c.dragFrom, sq('g1'));
    });

    test('dragStart for a square that is not selected is ignored', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('b1'));
      expect(c.dragFrom, isNull);
    });

    test('dragEnd / dragHover without a drag do nothing', () {
      make(Position.initial())
        ..dragHover(sq('e4'))
        ..dragEnd(sq('e4'))
        ..dragCancel();
      expect(events, isEmpty);
    });

    test('drop on a square outside a small board returns home', () {
      make(
          Position.fromPieces(
            size: BoardSize(4, 4),
            pieces: {sq('b2'): Piece.whiteKnight},
          ),
        )
        ..pointerDown(sq('b2'))
        ..dragStart(sq('b2'))
        ..dragEnd(sq('h8'));
      expect(events.last, isA<DragReturned>());
      expect(events.whereType<IllegalAttempt>(), isEmpty);
    });

    test('a drag after an illegal drop can still finish the move', () {
      make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragEnd(sq('g4'))
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragEnd(sq('h3'));
      expect(events.whereType<IllegalAttempt>(), hasLength(1));
      expect((events.last as MoveChosen).move.uci, 'g1h3');
    });

    test('board disabled mid-drag: piece returns home, selection cleared', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'));
      reconfigure(c, Position.initial(), enabled: false);
      expect(c.dragFrom, isNull);
      expect(c.selected, isNull);
      expect(types(), [PieceSelected, DragReturned, SelectionCleared]);
      // The late finger-up is harmless.
      c.dragEnd(sq('f3'));
      expect(events.whereType<MoveChosen>(), isEmpty);
    });

    test('interactive side switched off mid-selection clears it', () {
      final c = make(Position.initial())..tap(sq('e2'));
      reconfigure(c, Position.initial(), sides: InteractiveSides.moon);
      expect(c.selected, isNull);
      expect(events.last, isA<SelectionCleared>());
    });

    test('same position re-passed keeps the selection', () {
      final c = make(Position.initial())..tap(sq('e2'));
      reconfigure(c, Position.initial());
      expect(c.selected, sq('e2'));
    });
  });

  group('external position changes', () {
    test('restart while selected clears selection and targets', () {
      final c = make(Position.initial())..tap(sq('e2'));
      final after = Position.initial().play(Move.fromUci('e2e4'));
      reconfigure(c, after);
      expect(c.selected, isNull);
      expect(c.targets, isEmpty);
    });

    test('undo while the chooser is open drops the pending promotion', () {
      final c = make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      expect(c.pendingPromotion, isNotNull);
      reconfigure(c, Position.initial());
      expect(c.pendingPromotion, isNull);
      // A late choice from the chooser is ignored.
      c.choosePromotion(PieceType.queen);
      expect(events.whereType<MoveChosen>(), isEmpty);
    });

    test('board disabled while the chooser is open drops it', () {
      final c = make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      reconfigure(c, promo, enabled: false);
      expect(c.pendingPromotion, isNull);
    });
  });

  group('promotion edge cases', () {
    test('taps and touches are ignored while the chooser waits', () {
      final c = make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      final n = events.length;
      expect(c.pointerDown(sq('a1')), isFalse);
      c
        ..pointerUp(sq('a1'))
        ..tap(sq('a1'))
        ..tap(null);
      expect(events, hasLength(n));
      expect(c.pendingPromotion, isNotNull);
    });

    test('an impossible choice (king) keeps the chooser open', () {
      final c = make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'))
        ..choosePromotion(PieceType.king);
      expect(c.pendingPromotion, isNotNull);
      expect(events.whereType<MoveChosen>(), isEmpty);
      c.choosePromotion(PieceType.bishop);
      expect((events.last as MoveChosen).move.uci, 'a7a8b');
    });

    test('double tap on a chooser portrait plays one move', () {
      make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'))
        ..choosePromotion(PieceType.queen)
        ..choosePromotion(PieceType.queen);
      expect(events.whereType<MoveChosen>(), hasLength(1));
    });

    test('cancel twice emits one cancel; cancel without pending is silent', () {
      final c = make(promo)..cancelPromotion();
      expect(events, isEmpty);
      c
        ..tap(sq('a7'))
        ..tap(sq('a8'))
        ..cancelPromotion()
        ..cancelPromotion();
      expect(events.whereType<PromotionCancelled>(), hasLength(1));
      // After cancelling the bunny can be moved again.
      c
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      expect(c.pendingPromotion, isNotNull);
    });

    test('a fixed impossible piece (king / pawn) falls back to the Fox', () {
      for (final type in [PieceType.king, PieceType.pawn]) {
        make(promo, policy: FixedPromotion(type))
          ..tap(sq('a7'))
          ..tap(sq('a8'));
        expect((events.last as MoveChosen).move.promotion, PieceType.queen);
      }
    });

    test('promotion by drag with ask policy opens the chooser', () {
      final c = make(promo)
        ..pointerDown(sq('a7'))
        ..dragStart(sq('a7'))
        ..dragEnd(sq('a8'));
      expect(events.last, isA<PromotionRequested>());
      expect(c.dragFrom, isNull);
    });

    test('promotion with capture on a single-side board', () {
      final p = Position.fromPieces(
        size: BoardSize(3, 3),
        pieces: {sq('b2'): Piece.whitePawn, sq('c3'): Piece.blackRook},
      );
      final c = make(
        p,
        sides: InteractiveSides.sun,
        policy: PromotionPolicy.autoFox,
      )..tap(sq('b2'));
      expect(c.captureTargets, {sq('c3')});
      c.tap(sq('c3'));
      expect((events.last as MoveChosen).move.uci, 'b2c3q');
    });
  });

  group('castling by touching the rook', () {
    final castle = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');

    test('finger tap king then rook castles short (no rook selection)', () {
      final c = make(castle);
      fingerTap(c, sq('e1'));
      // pointerDown on the rook must not switch selection.
      expect(c.pointerDown(sq('h1')), isFalse);
      expect(c.selected, sq('e1'));
      c.pointerUp(sq('h1'));
      expect((events.last as MoveChosen).move.uci, 'e1g1');
    });

    test('rook first, then king: a normal selection switch', () {
      final c = make(castle);
      fingerTap(c, sq('h1'));
      fingerTap(c, sq('e1'));
      expect(c.selected, sq('e1'));
      expect(events.whereType<MoveChosen>(), isEmpty);
    });

    test('castling through check is not offered via the rook either', () {
      // Black bishop on c4 attacks f1: short castling is illegal.
      final p = Position.fromFen('4k3/8/8/8/2b5/8/8/4K2R w K - 0 1');
      final c = make(p)
        ..tap(sq('e1'))
        ..tap(sq('h1'));
      expect(events.whereType<MoveChosen>(), isEmpty);
      // Touching the own rook switches selection (not a mistake).
      expect(c.selected, sq('h1'));
    });

    test('the opponent rook is not a castling target', () {
      make(castle)
        ..tap(sq('e1'))
        ..tap(sq('h8'));
      expect(events.last, isA<IllegalAttempt>());
    });
  });

  group('positions without moves', () {
    test('empty board: touches tick, nothing selectable', () {
      final c = make(Position.fromPieces(size: BoardSize(3, 3), pieces: {}));
      fingerTap(c, sq('b2'));
      expect(events.single, isA<EmptySquareTouched>());
      expect(c.isMovable(sq('b2')), isFalse);
    });

    test('a blocked piece wiggles and is not selected (U1)', () {
      // Sun bunny blocked by a Moon beaver; single side.
      final p = Position.fromPieces(
        size: BoardSize(3, 3),
        pieces: {sq('b1'): Piece.whitePawn, sq('b2'): Piece.blackRook},
      );
      final c = make(p, sides: InteractiveSides.sun);
      fingerTap(c, sq('b1'));
      expect(c.selected, isNull);
      expect(events.single, isA<PieceHasNoMoves>());
      // A following tap is not a mistake.
      c.tap(sq('a1'));
      expect(events.whereType<IllegalAttempt>(), isEmpty);
    });

    test('stalemate: pieces wiggle, nothing is ever a mistake (U1)', () {
      final p = Position.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1');
      expect(p.legalMoves, isEmpty);
      final c = make(p)..tap(sq('h8'));
      expect(c.selected, isNull);
      expect(events.single, isA<PieceHasNoMoves>());
      c.tap(sq('g8'));
      expect(events.last, isA<EmptySquareTouched>());
      expect(events.whereType<IllegalAttempt>(), isEmpty);
    });
  });
}
