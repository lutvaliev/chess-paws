import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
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

  group('tap-tap', () {
    test('tapping an own piece selects it and lists legal targets', () {
      final c = make(Position.initial())..tap(sq('g1'));
      expect(c.selected, sq('g1'));
      expect(c.targets, {sq('f3'), sq('h3')});
      expect(events.single, isA<PieceSelected>());
    });

    test('tapping the selected piece again deselects', () {
      final c = make(Position.initial())
        ..tap(sq('e2'))
        ..tap(sq('e2'));
      expect(c.selected, isNull);
      expect(types(), [PieceSelected, SelectionCleared]);
    });

    test('tapping off the board deselects; with nothing selected, nothing', () {
      final c = make(Position.initial())..tap(null);
      expect(events, isEmpty);
      c
        ..tap(sq('e2'))
        ..tap(null);
      expect(c.selected, isNull);
      expect(types(), [PieceSelected, SelectionCleared]);
    });

    test('tapping a legal square emits the move and clears selection', () {
      final c = make(Position.initial())
        ..tap(sq('e2'))
        ..tap(sq('e4'));
      expect(c.selected, isNull);
      final move = events.last as MoveChosen;
      expect(move.move, Move(sq('e2'), sq('e4')));
      expect(move.viaDrag, isFalse);
    });

    test('tapping another own piece switches selection without error', () {
      final c = make(Position.initial())
        ..tap(sq('e2'))
        ..tap(sq('d2'));
      expect(c.selected, sq('d2'));
      expect(types(), [PieceSelected, PieceSelected]);
    });

    test('a non-legal square is a gentle miss; selection stays', () {
      final c = make(Position.initial())
        ..tap(sq('e2'))
        ..tap(sq('e5'));
      expect(c.selected, sq('e2'));
      final miss = events.last as IllegalAttempt;
      expect((miss.from, miss.to, miss.viaDrag), (sq('e2'), sq('e5'), false));
      expect(events.whereType<IllegalAttempt>(), hasLength(1));
    });

    test('a non-capturable opponent piece while selected is a miss', () {
      final c = make(Position.initial())
        ..tap(sq('e2'))
        ..tap(sq('e7'));
      expect(c.selected, sq('e2'));
      expect(events.last, isA<IllegalAttempt>());
    });

    test('capture targets include captures and en passant', () {
      final position = Position.fromFen(
        'rnbqkbnr/ppp1p1pp/8/3pPp2/8/8/PPPP1PPP/RNBQKBNR w KQkq f6 0 3',
      );
      final c = make(position)..tap(sq('e5'));
      expect(c.targets, {sq('e6'), sq('f6')});
      expect(c.captureTargets, {sq('f6')});
    });

    test('an empty square with nothing selected gives a touch event', () {
      make(Position.initial()).tap(sq('e4'));
      expect(events.single, isA<EmptySquareTouched>());
    });
  });

  group('pieces that may not move now', () {
    test('touching the opponent wiggles and never selects', () {
      final c = make(Position.initial())..tap(sq('e7'));
      expect(c.selected, isNull);
      final e = events.single as NotYourTurn;
      expect((e.square, e.reported), (sq('e7'), true));
    });

    test('a non-interactive side is not movable even on its turn', () {
      final c = make(Position.initial(), sides: InteractiveSides.moon)
        ..tap(sq('e2'));
      expect(c.selected, isNull);
      expect(events.single, isA<NotYourTurn>());
    });

    test('disabled board: wiggle without reporting, no selection', () {
      final c = make(Position.initial(), enabled: false)
        ..tap(sq('e2'))
        ..tap(sq('e4'));
      expect(c.selected, isNull);
      expect((events.first as NotYourTurn).reported, isFalse);
      expect(events.last, isA<EmptySquareTouched>());
    });
  });

  group('pointer and drag', () {
    test('touch-down selects at once; touch-up does not deselect', () {
      final c = make(Position.initial());
      expect(c.pointerDown(sq('e2')), isTrue);
      expect(c.selected, sq('e2'));
      c.pointerUp(sq('e2'));
      expect(c.selected, sq('e2'));
      expect(types(), [PieceSelected]);
    });

    test('touch-down + up on the selected piece deselects (a tap)', () {
      final c = make(Position.initial())..tap(sq('e2'));
      expect(c.pointerDown(sq('e2')), isTrue);
      c.pointerUp(sq('e2'));
      expect(c.selected, isNull);
    });

    test('drag to a legal square moves (via drag)', () {
      final c = make(Position.initial());
      expect(c.pointerDown(sq('g1')), isTrue);
      c
        ..dragStart(sq('g1'))
        ..dragHover(sq('f3'));
      expect(c.hovered, sq('f3'));
      expect(events.last, isA<HoverEnteredLegal>());
      c.dragEnd(sq('f3'));
      final move = events.last as MoveChosen;
      expect(move.move, Move(sq('g1'), sq('f3')));
      expect(move.viaDrag, isTrue);
      expect(c.dragFrom, isNull);
    });

    test('drop on an illegal square: one illegal event, selection stays', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragHover(sq('g3'))
        ..dragEnd(sq('g3'));
      expect(events.whereType<IllegalAttempt>(), hasLength(1));
      expect(events.whereType<HoverEnteredLegal>(), isEmpty);
      expect(c.selected, sq('g1'));
    });

    test('drop off the board returns home and is not a mistake', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragEnd(null);
      expect(events.last, isA<DragReturned>());
      expect(events.whereType<IllegalAttempt>(), isEmpty);
      expect(c.dragFrom, isNull);
    });

    test('drop on the origin keeps the piece selected', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragEnd(sq('g1'));
      expect(c.selected, sq('g1'));
      expect(types(), [PieceSelected]);
    });

    test('cancel returns home without a mistake', () {
      make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragCancel();
      expect(types(), [PieceSelected, DragReturned]);
    });

    test('an opponent piece cannot be picked up', () {
      final c = make(Position.initial());
      expect(c.pointerDown(sq('e7')), isFalse);
      c.dragStart(sq('e7'));
      expect(c.dragFrom, isNull);
    });

    test('a new position cancels a running drag', () {
      final c = make(Position.initial())
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..configure(
          position: Position.initial().playUci('e2e4'),
          interactiveSides: InteractiveSides.both,
          promotionPolicy: PromotionPolicy.ask,
          enabled: true,
        );
      expect(types(), [PieceSelected, DragReturned, SelectionCleared]);
      expect(c.selected, isNull);
    });
  });

  group('castling (8×8)', () {
    final castle = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');

    test('king target square castles', () {
      make(castle)
        ..tap(sq('e1'))
        ..tap(sq('g1'));
      expect((events.last as MoveChosen).move, Move(sq('e1'), sq('g1')));
    });

    test('dropping the king on its own rook castles', () {
      make(castle)
        ..pointerDown(sq('e1'))
        ..dragStart(sq('e1'))
        ..dragEnd(sq('h1'));
      expect((events.last as MoveChosen).move, Move(sq('e1'), sq('g1')));
    });

    test('tapping the king then its queen-side rook castles long', () {
      final c = make(castle)..tap(sq('e1'));
      // Touch-down on the rook must not switch the selection.
      expect(c.pointerDown(sq('a1')), isFalse);
      expect(c.selected, sq('e1'));
      c.pointerUp(sq('a1'));
      expect((events.last as MoveChosen).move, Move(sq('e1'), sq('c1')));
    });

    test('touching the rook without castling rights switches selection', () {
      final c = make(Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w - - 0 1'))
        ..tap(sq('e1'))
        ..tap(sq('h1'));
      expect(c.selected, sq('h1'));
    });
  });

  group('promotion', () {
    final promo = Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1');

    test('junior (ask): chooser is requested, then the choice is played', () {
      final c = make(promo)
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      expect(events.last, isA<PromotionRequested>());
      expect(c.pendingPromotion?.to, sq('a8'));
      // Board input is ignored while the chooser is open.
      c.tap(sq('a1'));
      expect(events.last, isA<PromotionRequested>());
      c.choosePromotion(PieceType.knight);
      expect(
        (events.last as MoveChosen).move,
        Move(sq('a7'), sq('a8'), promotion: PieceType.knight),
      );
      expect(c.pendingPromotion, isNull);
    });

    test('cancelling the chooser springs back, no mistake', () {
      final c = make(promo)
        ..pointerDown(sq('a7'))
        ..dragStart(sq('a7'))
        ..dragEnd(sq('a8'))
        ..cancelPromotion();
      expect(events.last, isA<PromotionCancelled>());
      expect(events.whereType<IllegalAttempt>(), isEmpty);
      expect(events.whereType<MoveChosen>(), isEmpty);
      expect(c.pendingPromotion, isNull);
    });

    test('toddler (auto-Fox) promotes to a queen at once', () {
      make(promo, policy: PromotionPolicy.autoFox)
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      expect(events.whereType<PromotionRequested>(), isEmpty);
      expect(
        (events.last as MoveChosen).move,
        Move(sq('a7'), sq('a8'), promotion: PieceType.queen),
      );
    });

    test('a fixed piece from lesson data is used', () {
      make(promo, policy: const FixedPromotion(PieceType.rook))
        ..pointerDown(sq('a7'))
        ..dragStart(sq('a7'))
        ..dragEnd(sq('a8'));
      final chosen = events.last as MoveChosen;
      expect(chosen.move.promotion, PieceType.rook);
      expect(chosen.viaDrag, isTrue);
    });

    test('forAge picks the spec defaults', () {
      expect(PromotionPolicy.forAge(AgeMode.toddler), PromotionPolicy.autoFox);
      expect(PromotionPolicy.forAge(AgeMode.junior), PromotionPolicy.ask);
    });
  });

  group('single-side small boards', () {
    test('a lone beaver keeps moving with playKeepingTurn', () {
      var position = Position.fromPieces(
        size: BoardSize(5, 5),
        pieces: {sq('c3'): Piece.whiteRook},
      );
      final c = make(position, sides: InteractiveSides.sun)..tap(sq('c3'));
      expect(c.targets, hasLength(8));
      c.tap(sq('c5'));
      position = position.playKeepingTurn((events.last as MoveChosen).move);
      c
        ..configure(
          position: position,
          interactiveSides: InteractiveSides.sun,
          promotionPolicy: PromotionPolicy.autoFox,
          enabled: true,
        )
        ..tap(sq('c5'));
      expect(c.selected, sq('c5'));
    });

    test('squares off a small board are ignored as taps', () {
      final c = make(
        Position.fromPieces(
          size: BoardSize(4, 4),
          pieces: {sq('b2'): Piece.whiteKnight},
        ),
      )..tap(sq('h8'));
      expect(events, isEmpty);
      expect(c.isMovable(sq('h8')), isFalse);
    });
  });

  group('host filters (R4)', () {
    test('a rejected legal move is a gentle miss, never a move', () {
      events = [];
      final c =
          BoardController(
              position: Position.initial(),
              onEvent: (e) => events.add(e),
              acceptMove: (m) => m.uci == 'e2e4',
            )
            ..tap(sq('e2'))
            ..tap(sq('e3'));
      final miss = events.last as IllegalAttempt;
      expect(miss.rejectedByHost, isTrue);
      expect(events.whereType<MoveChosen>(), isEmpty);
      expect(c.selected, sq('e2'));
      c.tap(sq('e4'));
      expect((events.last as MoveChosen).move.uci, 'e2e4');
    });

    test('a rejected drop springs back as an illegal drop', () {
      events = [];
      BoardController(
          position: Position.initial(),
          onEvent: (e) => events.add(e),
          acceptMove: (_) => false,
        )
        ..pointerDown(sq('g1'))
        ..dragStart(sq('g1'))
        ..dragEnd(sq('f3'));
      final miss = events.last as IllegalAttempt;
      expect((miss.viaDrag, miss.rejectedByHost), (true, true));
    });

    test('a rejected promotion choice cancels the chooser', () {
      events = [];
      final c =
          BoardController(
              position: Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
              onEvent: (e) => events.add(e),
              acceptMove: (m) => m.promotion == PieceType.queen,
            )
            ..tap(sq('a7'))
            ..tap(sq('a8'))
            ..choosePromotion(PieceType.knight);
      expect(c.pendingPromotion, isNull);
      expect(types(), contains(PromotionCancelled));
      expect((events.last as IllegalAttempt).rejectedByHost, isTrue);
    });

    test('no acceptable promotion: no chooser, a gentle miss', () {
      events = [];
      BoardController(
          position: Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
          onEvent: (e) => events.add(e),
          acceptMove: (m) => m.promotion == null,
        )
        ..tap(sq('a7'))
        ..tap(sq('a8'));
      expect(events.whereType<PromotionRequested>(), isEmpty);
      expect(events.last, isA<IllegalAttempt>());
    });

    test('movableSquares freezes other pieces of the interactive side', () {
      events = [];
      final c = BoardController(
        position: Position.initial(),
        onEvent: (e) => events.add(e),
        movableSquares: {sq('g1')},
      )..tap(sq('e2'));
      expect(c.selected, isNull);
      expect(events.single, isA<NotYourTurn>());
      c.tap(sq('g1'));
      expect(c.selected, sq('g1'));
    });
  });

  test('a promotion policy change closes the chooser (R7)', () {
    final promo = Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1');
    final c = make(promo)
      ..tap(sq('a7'))
      ..tap(sq('a8'))
      ..configure(
        position: promo,
        interactiveSides: InteractiveSides.both,
        promotionPolicy: PromotionPolicy.autoFox,
        enabled: true,
      );
    expect(c.pendingPromotion, isNull);
    expect(events.last, isA<PromotionCancelled>());
  });

  test('a piece without moves wiggles instead of selecting (U1)', () {
    final c = make(Position.initial())..tap(sq('a1'));
    expect(c.selected, isNull);
    expect(events.single, isA<PieceHasNoMoves>());
    // With another piece selected, the selection stays.
    c
      ..tap(sq('e2'))
      ..tap(sq('a1'));
    expect(c.selected, sq('e2'));
    expect(events.whereType<IllegalAttempt>(), isEmpty);
  });
}
