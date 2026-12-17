// Widget tests for the Stage 2 review fixes (R1, R2, R4, R5, U1, U2).
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/board_overlays.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.parse(name);

/// A decoration with its own State, to prove it survives rebuilds.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  static int created = 0;

  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  late TestFeedback feedback;
  late List<String> log;

  setUp(() {
    feedback = TestFeedback();
    log = [];
  });

  Finder square(String name) => find.byKey(ValueKey('sem-$name'));

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(square(name)));
    await tester.pumpAndSettle();
  }

  Future<void> pump(WidgetTester tester, Widget board) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(testApp(board, feedback));
    await tester.pumpAndSettle();
  }

  testWidgets('R1: one-side check halo is on the attacked king', (
    tester,
  ) async {
    // Sun rook checks the Moon lion; Sun keeps the turn (playKeepingTurn).
    final before = Position.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 0 1');
    const move = Move(Square(0, 0), Square(0, 7));
    final after = before.playKeepingTurn(move);
    expect(after.isCheck, isFalse, reason: 'side to move is not in check');
    await pump(
      tester,
      ChessBoard(position: after, lastMove: move),
    );
    final halo = tester.getRect(find.byType(CheckHalo));
    expect(halo, tester.getRect(square('e8')));
    await tester.pumpWidget(
      testApp(ChessBoard(position: before), feedback),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CheckHalo), findsNothing);
  });

  testWidgets('R2: a stateful decoration keeps its State on select', (
    tester,
  ) async {
    _CounterState.created = 0;
    // The glow pulses forever; reduced motion makes it static.
    useReducedMotion(tester);
    await pump(
      tester,
      ChessBoard(
        position: Position.initial(),
        decorations: {sq('e4'): const _Counter()},
        glowSquares: {sq('d4')},
      ),
    );
    expect(_CounterState.created, 1);
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'g1');
    await tester.pump(const Duration(milliseconds: 500));
    expect(_CounterState.created, 1);
  });

  testWidgets('R4: a rejected move is a miss and never reaches onMove', (
    tester,
  ) async {
    await pump(
      tester,
      ChessBoard(
        position: Position.initial(),
        acceptMove: (m) => m.uci == 'e2e4',
        onMove: (m) => log.add('move ${m.uci}'),
        onIllegalAttempt: (f, t) => log.add('miss ${f.name}${t.name}'),
      ),
    );
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e3');
    expect(log, ['miss e2e3']);
    expect(feedback.sfx.played.last, Sfx.bounce);
  });

  testWidgets('R4: frozen pieces wiggle', (tester) async {
    await pump(
      tester,
      ChessBoard(
        position: Position.initial(),
        movableSquares: {sq('g1')},
        onNotYourTurn: (s) => log.add('frozen ${s.name}'),
      ),
    );
    await tapSquare(tester, 'e2');
    expect(log, ['frozen e2']);
  });

  testWidgets('R5: a new position mid-drag returns the piece; the finger '
      'is then ignored', (tester) async {
    final position = ValueNotifier(Position.initial());
    addTearDown(position.dispose);
    await pump(
      tester,
      ValueListenableBuilder<Position>(
        valueListenable: position,
        builder: (context, p, _) => ChessBoard(
          position: p,
          onMove: (m) => log.add('move ${m.uci}'),
          onIllegalAttempt: (f, t) => log.add('miss'),
        ),
      ),
    );
    final g1 = tester.getCenter(square('g1'));
    final f3 = tester.getCenter(square('f3'));
    final gesture = await tester.startGesture(g1);
    await tester.pump();
    await gesture.moveTo(Offset.lerp(g1, f3, 0.5)!);
    await tester.pump();
    await gesture.moveTo(f3);
    await tester.pump();
    position.value = Position.initial().playUci('b1c3');
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(feedback.sfx.played.last, Sfx.returnHome);
    expect(tester.takeException(), isNull);
  });

  testWidgets('R5: disabling the board mid-drag returns the piece', (
    tester,
  ) async {
    final enabled = ValueNotifier(true);
    addTearDown(enabled.dispose);
    await pump(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: enabled,
        builder: (context, on, _) => ChessBoard(
          position: Position.initial(),
          enabled: on,
          onMove: (m) => log.add('move ${m.uci}'),
        ),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(square('g1')));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(square('f3')));
    await tester.pump();
    enabled.value = false;
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(log, isEmpty);
  });

  testWidgets('U1: a piece with no moves wiggles, later taps are no mistake', (
    tester,
  ) async {
    await pump(
      tester,
      ChessBoard(
        position: Position.initial(),
        onPieceHasNoMoves: (s) => log.add('stuck ${s.name}'),
        onIllegalAttempt: (f, t) => log.add('miss'),
        onSelect: (s) => log.add('select ${s.name}'),
      ),
    );
    await tapSquare(tester, 'a1');
    await tapSquare(tester, 'a3');
    expect(log, ['stuck a1']);
    expect(feedback.sfx.played.first, Sfx.wiggle);
  });

  testWidgets('U2: the chooser has a visible back button (≥ 48 pt)', (
    tester,
  ) async {
    await pump(
      tester,
      ChessBoard(
        position: Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
        onMove: (m) => log.add('move ${m.uci}'),
        onIllegalAttempt: (f, t) => log.add('miss'),
      ),
    );
    await tapSquare(tester, 'a7');
    await tapSquare(tester, 'a8');
    final back = find.byTooltip('Back');
    expect(back, findsOneWidget);
    final size = tester.getSize(back);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('promote-q')), findsNothing);
    expect(log, isEmpty);
  });
}
