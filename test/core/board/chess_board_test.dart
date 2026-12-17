import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.parse(name);

/// A host that applies moves like a real screen would.
class BoardHost extends StatefulWidget {
  const BoardHost({
    required this.initial,
    required this.log,
    this.keepTurn = false,
    this.ageMode = AgeMode.junior,
    this.orientation = BoardOrientation.sunAtBottom,
    this.interactiveSides = InteractiveSides.both,
    this.showCoordinates = false,
    this.glowSquares = const {},
    super.key,
  });

  final Position initial;
  final List<String> log;
  final bool keepTurn;
  final AgeMode ageMode;
  final BoardOrientation orientation;
  final InteractiveSides interactiveSides;
  final bool showCoordinates;
  final Set<Square> glowSquares;

  @override
  State<BoardHost> createState() => BoardHostState();
}

class BoardHostState extends State<BoardHost> {
  late Position position = widget.initial;
  Move? lastMove;

  @override
  Widget build(BuildContext context) {
    return ChessBoard(
      position: position,
      lastMove: lastMove,
      orientation: widget.orientation,
      interactiveSides: widget.interactiveSides,
      ageMode: widget.ageMode,
      showCoordinates: widget.showCoordinates,
      glowSquares: widget.glowSquares,
      onMove: (m) {
        widget.log.add('move ${m.uci}');
        setState(() {
          position = widget.keepTurn
              ? position.playKeepingTurn(m)
              : position.play(m);
          lastMove = m;
        });
      },
      onIllegalAttempt: (f, t) => widget.log.add('illegal ${f.name}${t.name}'),
      onNotYourTurn: (s) => widget.log.add('notYourTurn ${s.name}'),
      onSelect: (s) => widget.log.add('select ${s.name}'),
      onDeselect: () => widget.log.add('deselect'),
    );
  }
}

void main() {
  late TestFeedback feedback;
  late List<String> log;

  setUp(() {
    feedback = TestFeedback();
    log = [];
  });

  Future<void> pumpHost(
    WidgetTester tester,
    Position position, {
    bool keepTurn = false,
    AgeMode ageMode = AgeMode.junior,
    BoardOrientation orientation = BoardOrientation.sunAtBottom,
    InteractiveSides sides = InteractiveSides.both,
    bool coordinates = false,
  }) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      testApp(
        BoardHost(
          initial: position,
          log: log,
          keepTurn: keepTurn,
          ageMode: ageMode,
          orientation: orientation,
          interactiveSides: sides,
          showCoordinates: coordinates,
        ),
        feedback,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder square(String name) => find.byKey(ValueKey('sem-$name'));

  Offset centerOf(WidgetTester tester, String name) =>
      tester.getCenter(square(name));

  Position hostPosition(WidgetTester tester) =>
      tester.state<BoardHostState>(find.byType(BoardHost)).position;

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(centerOf(tester, name));
    await tester.pumpAndSettle();
  }

  Future<void> drag(
    WidgetTester tester,
    String from,
    Offset to, {
    bool settle = true,
  }) async {
    final gesture = await tester.startGesture(centerOf(tester, from));
    await tester.pump();
    final start = centerOf(tester, from);
    // Several small steps, like a real finger.
    for (var i = 1; i <= 5; i++) {
      await gesture.moveTo(Offset.lerp(start, to, i / 5)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('tap-tap moves a piece with sound and haptic', (tester) async {
    await pumpHost(tester, Position.initial());
    await tapSquare(tester, 'e2');
    expect(log, ['select e2']);
    expect(feedback.sfx.played.last, Sfx.select);
    await tapSquare(tester, 'e4');
    expect(log.last, 'move e2e4');
    expect(hostPosition(tester).pieceAt(sq('e4')), Piece.whitePawn);
    expect(feedback.sfx.played.last, Sfx.move);
    expect(feedback.haptics.played, [Haptic.selection, Haptic.light]);
  });

  testWidgets('drag and drop moves a piece', (tester) async {
    await pumpHost(tester, Position.initial());
    // The drop target is the square under the finger.
    await drag(tester, 'g1', centerOf(tester, 'f3'));
    expect(log, ['select g1', 'move g1f3']);
    expect(hostPosition(tester).pieceAt(sq('f3')), Piece.whiteKnight);
  });

  testWidgets('drag off the board returns the piece, no mistake', (
    tester,
  ) async {
    await pumpHost(tester, Position.initial());
    final board = tester.getRect(find.byType(ChessBoard));
    await drag(tester, 'g1', Offset(board.center.dx, board.bottom + 40));
    expect(log.where((e) => e.startsWith('illegal')), isEmpty);
    expect(log.where((e) => e.startsWith('move')), isEmpty);
    expect(hostPosition(tester), Position.initial());
    expect(feedback.sfx.played.last, Sfx.returnHome);
  });

  testWidgets('illegal drop springs back with exactly one event', (
    tester,
  ) async {
    await pumpHost(tester, Position.initial());
    await drag(tester, 'g1', centerOf(tester, 'g4'));
    expect(log.where((e) => e.startsWith('illegal')), ['illegal g1g4']);
    expect(hostPosition(tester), Position.initial());
    expect(feedback.sfx.played.last, Sfx.bounce);
  });

  testWidgets('touching the opponent wiggles and reports not-your-turn', (
    tester,
  ) async {
    await pumpHost(tester, Position.initial());
    await tapSquare(tester, 'e7');
    expect(log, ['notYourTurn e7']);
    expect(feedback.sfx.played.last, Sfx.wiggle);
  });

  testWidgets('junior promotion: chooser, then pick the Pony', (
    tester,
  ) async {
    await pumpHost(tester, Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'));
    await tapSquare(tester, 'a7');
    await tapSquare(tester, 'a8');
    expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
    expect(find.bySemanticsLabel('Who should the Bunny become?'), findsOne);
    expect(log.where((e) => e.startsWith('move')), isEmpty);
    await tester.tap(find.byKey(const ValueKey('promote-n')));
    await tester.pumpAndSettle();
    expect(log.last, 'move a7a8n');
    expect(hostPosition(tester).pieceAt(sq('a8')), Piece.whiteKnight);
    expect(find.byKey(const ValueKey('promote-q')), findsNothing);
    expect(feedback.sfx.played, contains(Sfx.promote));
  });

  testWidgets('junior promotion: tapping the scrim cancels, no mistake', (
    tester,
  ) async {
    await pumpHost(tester, Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'));
    // Square semantics are hidden while the chooser is open.
    final board = tester.getRect(square('a8'));
    await drag(tester, 'a7', centerOf(tester, 'a8'));
    expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
    // Top-left corner of the board is scrim, not the card.
    await tester.tapAt(board.topLeft + const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('promote-q')), findsNothing);
    expect(log.where((e) => e.startsWith('illegal')), isEmpty);
    expect(log.where((e) => e.startsWith('move')), isEmpty);
    expect(hostPosition(tester).pieceAt(sq('a7')), Piece.whitePawn);
  });

  testWidgets('toddler promotion becomes a Fox without asking', (
    tester,
  ) async {
    await pumpHost(
      tester,
      Position.fromPieces(
        size: BoardSize(4, 4),
        pieces: {sq('b3'): Piece.whitePawn},
      ),
      keepTurn: true,
      ageMode: AgeMode.toddler,
    );
    await tapSquare(tester, 'b3');
    await tapSquare(tester, 'b4');
    expect(find.byKey(const ValueKey('promote-q')), findsNothing);
    expect(log.last, 'move b3b4q');
  });

  testWidgets('castling by dropping the king on its rook', (tester) async {
    await pumpHost(
      tester,
      Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1'),
    );
    await drag(tester, 'e1', centerOf(tester, 'h1'));
    expect(log.last, 'move e1g1');
    expect(hostPosition(tester).pieceAt(sq('f1')), Piece.whiteRook);
    expect(feedback.sfx.played, contains(Sfx.castle));
  });

  testWidgets('a move giving check plays the check cue after the move', (
    tester,
  ) async {
    await pumpHost(
      tester,
      Position.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 0 1'),
    );
    await tapSquare(tester, 'a1');
    await tapSquare(tester, 'a8');
    final played = feedback.sfx.played;
    expect(played.indexOf(Sfx.check), greaterThan(played.indexOf(Sfx.move)));
  });

  testWidgets('a beaver on a 5×5 board moves forever (single side)', (
    tester,
  ) async {
    await pumpHost(
      tester,
      Position.fromPieces(
        size: BoardSize(5, 5),
        pieces: {sq('c3'): Piece.whiteRook},
      ),
      keepTurn: true,
      ageMode: AgeMode.toddler,
      sides: InteractiveSides.sun,
    );
    expect(tester.getSize(square('c3')).width, greaterThanOrEqualTo(64));
    await tapSquare(tester, 'c3');
    await tapSquare(tester, 'c5');
    await tapSquare(tester, 'c5');
    await tapSquare(tester, 'a5');
    expect(log.where((e) => e.startsWith('move')), ['move c3c5', 'move c5a5']);
  });

  testWidgets('every square has a semantics label with its coordinate', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpHost(tester, Position.initial(), ageMode: AgeMode.toddler);
    expect(find.bySemanticsLabel('e2, Sun Bunny'), findsOneWidget);
    expect(find.bySemanticsLabel('e8, Moon Lion'), findsOneWidget);
    expect(find.bySemanticsLabel('e4, empty'), findsOneWidget);
    await tapSquare(tester, 'e2');
    expect(
      tester.getSemantics(square('e4')),
      matchesSemantics(
        label: 'e4, empty',
        hint: 'can move here',
        hasSelectedState: true,
        hasTapAction: true,
        onTapHint: 'Move here',
      ),
    );
    handle.dispose();
  });

  testWidgets('screen-reader double-tap moves a piece', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHost(tester, Position.initial());
    tester.semantics.tap(find.semantics.byLabel('e2, Sun Bunny'));
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel('e4, empty'));
    await tester.pumpAndSettle();
    expect(log.last, 'move e2e4');
    handle.dispose();
  });

  group('renders any size', () {
    for (final (files, ranks) in [(3, 3), (4, 6), (8, 8), (3, 8), (8, 3)]) {
      testWidgets('$files×$ranks', (tester) async {
        final size = BoardSize(files, ranks);
        await pumpHost(
          tester,
          Position.fromPieces(size: size, pieces: {sq('a1'): Piece.whiteRook}),
          keepTurn: true,
        );
        expect(find.byType(ChessBoard), findsOneWidget);
        final a1 = tester.getRect(square('a1'));
        final corner = Square(files - 1, ranks - 1).name;
        final top = tester.getRect(square(corner));
        expect(a1.width, a1.height);
        expect(a1.width, lessThanOrEqualTo(112));
        // a1 bottom-left, the far corner top-right.
        expect(a1.left, lessThan(top.left + 1));
        expect(a1.top, greaterThan(top.top - 1));
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('flipped board puts a1 top-right; pieces still work', (
    tester,
  ) async {
    await pumpHost(
      tester,
      Position.initial(),
      orientation: BoardOrientation.moonAtBottom,
    );
    final a1 = tester.getRect(square('a1'));
    final h8 = tester.getRect(square('h8'));
    expect(a1.top, lessThan(h8.top));
    expect(a1.left, greaterThan(h8.left));
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e4');
    expect(log.last, 'move e2e4');
  });

  testWidgets('reduced motion still completes moves and feedback', (
    tester,
  ) async {
    useReducedMotion(tester);
    await pumpHost(tester, Position.initial());
    await drag(tester, 'g1', centerOf(tester, 'g4'));
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e5');
    await tapSquare(tester, 'e4');
    expect(log.where((e) => e.startsWith('illegal')), hasLength(2));
    expect(log.last, 'move e2e4');
  });

  testWidgets('a second finger is ignored', (tester) async {
    await pumpHost(tester, Position.initial());
    final first = await tester.startGesture(centerOf(tester, 'e2'));
    final second = await tester.startGesture(centerOf(tester, 'd2'));
    await second.up();
    await first.up();
    await tester.pumpAndSettle();
    expect(log, ['select e2']);
  });
}
