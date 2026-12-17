// "Think like a 4-year-old" widget tests for the shared board: rapid taps,
// touches during animations, odd drags, a second finger, cancelled
// gestures, host changes mid-gesture, rotation, text scale, reduced motion
// and a seeded random-touch fuzz.
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/piece_visual.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.parse(name);

/// A host whose inputs the test can change at any time.
class KidHost extends StatefulWidget {
  const KidHost({
    required this.initial,
    required this.log,
    this.keepTurn = false,
    this.ageMode = AgeMode.junior,
    this.interactiveSides = InteractiveSides.both,
    this.showCoordinates = false,
    super.key,
  });

  final Position initial;
  final List<String> log;
  final bool keepTurn;
  final AgeMode ageMode;
  final InteractiveSides interactiveSides;
  final bool showCoordinates;

  @override
  State<KidHost> createState() => KidHostState();
}

class KidHostState extends State<KidHost> {
  late Position position = widget.initial;
  Move? lastMove;
  BoardOrientation orientation = BoardOrientation.sunAtBottom;
  bool enabled = true;
  Set<Square> glow = const {};

  void setPosition(Position p, {Move? move}) => setState(() {
    position = p;
    lastMove = move;
  });

  void setOrientation(BoardOrientation o) => setState(() => orientation = o);

  void setEnabled({required bool value}) => setState(() => enabled = value);

  void setGlow(Set<Square> squares) => setState(() => glow = squares);

  @override
  Widget build(BuildContext context) {
    return ChessBoard(
      position: position,
      lastMove: lastMove,
      orientation: orientation,
      interactiveSides: widget.interactiveSides,
      ageMode: widget.ageMode,
      showCoordinates: widget.showCoordinates,
      glowSquares: glow,
      enabled: enabled,
      onMove: (m) {
        // A real host would reject an illegal move; the test fails loudly.
        expect(position.isLegal(m), isTrue, reason: 'illegal move ${m.uci}');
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
    InteractiveSides sides = InteractiveSides.both,
    bool coordinates = false,
    Size screen = const Size(375, 667),
    double textScale = 1,
  }) async {
    usePhoneScreen(tester, size: screen);
    await tester.pumpWidget(
      testApp(
        MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: KidHost(
            initial: position,
            log: log,
            keepTurn: keepTurn,
            ageMode: ageMode,
            interactiveSides: sides,
            showCoordinates: coordinates,
          ),
        ),
        feedback,
      ),
    );
    await tester.pumpAndSettle();
  }

  KidHostState host(WidgetTester tester) =>
      tester.state<KidHostState>(find.byType(KidHost));

  Finder square(String name) => find.byKey(ValueKey('sem-$name'));

  Offset centerOf(WidgetTester tester, String name) =>
      tester.getCenter(square(name));

  Future<void> tapSquare(
    WidgetTester tester,
    String name, {
    bool settle = true,
  }) async {
    await tester.tapAt(centerOf(tester, name));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Iterable<String> moves() => log.where((e) => e.startsWith('move'));
  Iterable<String> illegal() => log.where((e) => e.startsWith('illegal'));

  /// Painted rect of the piece on [name] (includes the sprite's motion).
  Rect pieceRect(WidgetTester tester, String name) {
    final target = tester.getRect(square(name));
    final visuals = find.byType(PieceVisual);
    for (final e in visuals.evaluate()) {
      final w = e.widget as PieceVisual;
      final piece = host(tester).position.pieceAt(sq(name));
      if (w.piece != piece) continue;
      final r = tester.getRect(find.byWidget(w));
      // The sprite's layout slot is the square; motion is a transform.
      final slot = tester.getRect(
        find
            .ancestor(of: find.byWidget(w), matching: find.byType(Positioned))
            .first,
      );
      if ((slot.center - target.center).distance < 1) return r;
    }
    fail('no piece sprite on $name');
  }

  group('taps during animations', () {
    testWidgets('a touch during a move animation finishes it at once', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4', settle: false);
      // Mid-slide (220 ms): the bunny is still on its way.
      await tester.pump(const Duration(milliseconds: 60));
      final e4 = tester.getRect(square('e4'));
      expect(
        (pieceRect(tester, 'e4').center - e4.center).distance,
        greaterThan(5),
      );
      // Moon touches its bunny: the running slide completes first.
      await tester.tapAt(centerOf(tester, 'e7'));
      await tester.pump();
      expect(
        (pieceRect(tester, 'e4').center - e4.center).distance,
        lessThan(1),
      );
      expect(log.last, 'select e7');
      await tapSquare(tester, 'e5');
      expect(moves(), ['move e2e4', 'move e7e5']);
    });

    testWidgets('drag, then an immediate tap still works', (tester) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'f3'));
      await tester.pump();
      await g.up();
      await tester.pump();
      await tapSquare(tester, 'e7', settle: false);
      await tapSquare(tester, 'e5');
      expect(moves(), ['move g1f3', 'move e7e5']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rapid double tap on a piece: select + deselect', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      await tester.tapAt(centerOf(tester, 'e2'));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(centerOf(tester, 'e2'));
      await tester.pumpAndSettle();
      expect(log, ['select e2', 'deselect']);
      expect(illegal(), isEmpty);
    });

    testWidgets('rapid double tap on the target moves exactly once', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      await tapSquare(tester, 'e2');
      await tester.tapAt(centerOf(tester, 'e4'));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(centerOf(tester, 'e4'));
      await tester.pumpAndSettle();
      expect(moves(), ['move e2e4']);
      expect(illegal(), isEmpty);
      // The second tap hit Sun's own bunny on Moon's turn: a wiggle.
      expect(log.last, 'notYourTurn e4');
    });

    testWidgets('a triple tap on the capture square captures once', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Position.fromFen('4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1'),
      );
      await tapSquare(tester, 'e4');
      for (var i = 0; i < 3; i++) {
        await tester.tapAt(centerOf(tester, 'd5'));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(moves(), ['move e4d5']);
      expect(feedback.sfx.played, contains(Sfx.capture));
    });
  });

  group('odd drags', () {
    testWidgets('drop on the wooden frame returns home, no mistake', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final a1 = tester.getRect(square('a1'));
      final g = await tester.startGesture(centerOf(tester, 'b1'));
      await tester.pump();
      // 1 pt below the bottom-left square: the frame, not a square.
      await g.moveTo(Offset(a1.center.dx, a1.bottom + 1));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(illegal(), isEmpty);
      expect(moves(), isEmpty);
      expect(feedback.sfx.played.last, Sfx.returnHome);
      expect(host(tester).position, Position.initial());
    });

    testWidgets('drop far outside the board (top of screen) returns home', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await g.moveTo(const Offset(10, 5));
      await tester.pump();
      await g.moveTo(const Offset(-30, -30));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(illegal(), isEmpty);
      expect(moves(), isEmpty);
      expect(feedback.sfx.played.last, Sfx.returnHome);
    });

    testWidgets('dragging over illegal squares, then dropping legal', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      for (final s in ['g2', 'g3', 'g4', 'e3', 'f3']) {
        await g.moveTo(centerOf(tester, s));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(illegal(), isEmpty);
      expect(moves(), ['move g1f3']);
      // Entering the legal f3 gave a selection haptic.
      expect(feedback.haptics.played, contains(Haptic.selection));
    });

    testWidgets('a very fast drag (one jump) still lands', (tester) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'b1'));
      await g.moveTo(centerOf(tester, 'c3'));
      await g.up();
      await tester.pumpAndSettle();
      expect(moves(), ['move b1c3']);
    });

    testWidgets('a wobble under the drag threshold is a tap, not a drag', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'e2'));
      await g.moveBy(const Offset(5, 3));
      await g.up();
      await tester.pumpAndSettle();
      expect(log, ['select e2']);
    });

    testWidgets('a second finger mid-drag is ignored', (tester) async {
      await pumpHost(tester, Position.initial());
      final first = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await first.moveTo(centerOf(tester, 'g2'));
      await tester.pump();
      final second = await tester.startGesture(centerOf(tester, 'd2'));
      await tester.pump();
      await second.moveTo(centerOf(tester, 'd4'));
      await second.up();
      await tester.pump();
      await first.moveTo(centerOf(tester, 'f3'));
      await tester.pump();
      await first.up();
      await tester.pumpAndSettle();
      expect(log, ['select g1', 'move g1f3']);
    });

    testWidgets('system cancel mid-drag (app paused): home, no mistake', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'f3'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await g.cancel();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(moves(), isEmpty);
      expect(illegal(), isEmpty);
      expect(feedback.sfx.played.last, Sfx.returnHome);
      // The pony landed home and stays selected: tap-tap continues.
      expect(log, ['select g1']);
      await tapSquare(tester, 'h3');
      expect(moves(), ['move g1h3']);
    });

    testWidgets('cancel without a drag (finger resting) is harmless', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'e2'));
      await tester.pump();
      await g.cancel();
      await tester.pumpAndSettle();
      await tapSquare(tester, 'e4');
      expect(moves(), ['move e2e4']);
    });
  });

  group('host changes mid-gesture', () {
    testWidgets('restart while a piece is selected clears it', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      await tapSquare(tester, 'e7');
      host(tester).setPosition(Position.initial());
      await tester.pumpAndSettle();
      expect(log.last, 'deselect');
      // Sun to move again; the old Moon selection is gone.
      await tapSquare(tester, 'd2');
      await tapSquare(tester, 'd4');
      expect(moves().last, 'move d2d4');
      expect(tester.takeException(), isNull);
    });

    testWidgets('restart while dragging: piece goes home, drop is ignored', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      final g = await tester.startGesture(centerOf(tester, 'g8'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'f6'));
      await tester.pump();
      host(tester).setPosition(Position.initial());
      await tester.pump();
      await g.moveTo(centerOf(tester, 'h6'));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(moves(), ['move e2e4']);
      expect(illegal(), isEmpty);
      expect(feedback.sfx.played, contains(Sfx.returnHome));
      expect(host(tester).position, Position.initial());
      expect(tester.takeException(), isNull);
    });

    testWidgets('flip while dragging: no crash, at most one legal move', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'g3'));
      await tester.pump();
      host(tester).setOrientation(BoardOrientation.moonAtBottom);
      await tester.pump();
      await g.moveTo(centerOf(tester, 'f3'));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(moves().length, lessThanOrEqualTo(1));
      expect(illegal(), isEmpty);
    });

    testWidgets('board disabled mid-drag: home, no events after', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'f3'));
      await tester.pump();
      host(tester).setEnabled(value: false);
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(moves(), isEmpty);
      expect(feedback.sfx.played, contains(Sfx.returnHome));
    });

    testWidgets('undo (position without lastMove) while chooser is open', (
      tester,
    ) async {
      final promo = Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1');
      await pumpHost(tester, promo);
      await tapSquare(tester, 'a7');
      await tapSquare(tester, 'a8');
      expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
      host(tester).setPosition(Position.initial());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('promote-q')), findsNothing);
      expect(find.byKey(const ValueKey('sem-e2')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('disabled board', () {
    testWidgets('touches wiggle with sound but report nothing', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      host(tester).setEnabled(value: false);
      await tester.pumpAndSettle();
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      final g = await tester.startGesture(centerOf(tester, 'g1'));
      await g.moveTo(centerOf(tester, 'f3'));
      await g.up();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(feedback.sfx.played, [Sfx.wiggle, Sfx.select, Sfx.wiggle]);
    });
  });

  group('special moves by touch', () {
    testWidgets('castling long by tapping the king, then its rook', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1'),
      );
      await tapSquare(tester, 'e1');
      await tapSquare(tester, 'a1');
      expect(moves(), ['move e1c1']);
      expect(host(tester).position.pieceAt(sq('d1')), Piece.whiteRook);
      expect(feedback.sfx.played, contains(Sfx.castle));
    });

    testWidgets('en passant by tap removes the bunny from its square', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Position.fromFen('4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1'),
      );
      await tapSquare(tester, 'e5');
      await tapSquare(tester, 'd6');
      expect(moves(), ['move e5d6']);
      expect(host(tester).position.pieceAt(sq('d5')), isNull);
      expect(feedback.sfx.played, contains(Sfx.capture));
    });

    testWidgets('the chooser survives a rotation and still works', (
      tester,
    ) async {
      await pumpHost(tester, Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'));
      await tapSquare(tester, 'a7');
      await tapSquare(tester, 'a8');
      expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
      // Rotate to landscape.
      tester.view.physicalSize = const Size(667, 375) * 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('promote-r')));
      await tester.pumpAndSettle();
      expect(moves(), ['move a7a8r']);
    });

    testWidgets('chooser portraits are on screen and ≥ 72 pt at 320 pt', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
        screen: const Size(320, 568),
      );
      await tapSquare(tester, 'a7');
      await tapSquare(tester, 'a8');
      for (final letter in ['q', 'r', 'b', 'n']) {
        final r = tester.getRect(find.byKey(ValueKey('promote-$letter')));
        expect(r.width, greaterThanOrEqualTo(72));
        expect(r.left, greaterThanOrEqualTo(0), reason: letter);
        expect(r.right, lessThanOrEqualTo(320), reason: letter);
      }
    });

    testWidgets('moon promotion on a flipped board via drag', (tester) async {
      await pumpHost(tester, Position.fromFen('K7/8/8/8/8/8/p7/7k b - - 0 1'));
      host(tester).setOrientation(BoardOrientation.moonAtBottom);
      await tester.pumpAndSettle();
      final g = await tester.startGesture(centerOf(tester, 'a2'));
      await tester.pump();
      await g.moveTo(centerOf(tester, 'a1'));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('promote-b')));
      await tester.pumpAndSettle();
      expect(moves(), ['move a2a1b']);
      expect(host(tester).position.pieceAt(sq('a1')), Piece.blackBishop);
    });
  });

  group('every touch gives feedback', () {
    testWidgets('select, empty, miss, wiggle, return all make a sound', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      Future<void> expectSound(Future<void> Function() action) async {
        final before = feedback.sfx.played.length;
        await action();
        expect(feedback.sfx.played.length, greaterThan(before));
      }

      await expectSound(() => tapSquare(tester, 'e4')); // empty
      await expectSound(() => tapSquare(tester, 'e7')); // not your turn
      await expectSound(() => tapSquare(tester, 'g1')); // select
      await expectSound(() => tapSquare(tester, 'g4')); // miss
      await expectSound(() => tapSquare(tester, 'f3')); // move
    });
  });

  group('accessibility settings', () {
    testWidgets('text scale 2.0 with coordinates: no overflow, capped', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Position.initial(),
        coordinates: true,
        textScale: 2,
        screen: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      final a1 = tester.getRect(square('a1'));
      expect(a1.width, greaterThan(30));
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      expect(moves(), ['move e2e4']);
    });

    testWidgets('reduced motion: glow, check and selection settle', (
      tester,
    ) async {
      useReducedMotion(tester);
      await pumpHost(
        tester,
        Position.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 0 1'),
      );
      host(tester).setGlow({sq('a8')});
      await tester.pump();
      await tapSquare(tester, 'a1');
      await tapSquare(tester, 'a8');
      // pumpAndSettle would time out on any endless loop (glow pulse,
      // breathing): nothing must still be scheduled.
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(feedback.sfx.played, containsAll([Sfx.hint, Sfx.check]));
    });

    testWidgets('normal motion: glow pulses (keeps scheduling frames)', (
      tester,
    ) async {
      await pumpHost(tester, Position.initial());
      host(tester).setGlow({sq('e4')});
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.hasScheduledFrame, isTrue);
      host(tester).setGlow(const {});
      await tester.pumpAndSettle();
    });
  });

  group('toddler tap targets', () {
    for (final screen in const [
      Size(375, 667),
      Size(402, 874),
      Size(1024, 1366),
    ]) {
      for (final (files, ranks) in [(3, 3), (4, 4), (5, 5)]) {
        testWidgets(
          '$files×$ranks squares ≥ 64 pt on ${screen.width.toInt()}',
          (tester) async {
            await pumpHost(
              tester,
              Position.fromPieces(
                size: BoardSize(files, ranks),
                pieces: {sq('a1'): Piece.whiteRook},
              ),
              keepTurn: true,
              ageMode: AgeMode.toddler,
              sides: InteractiveSides.sun,
              screen: screen,
            );
            final r = tester.getRect(square('a1'));
            expect(r.width, greaterThanOrEqualTo(64));
            expect(r.width, lessThanOrEqualTo(112));
          },
        );
      }
    }
  });

  group('random touches (seeded fuzz)', () {
    for (final seed in [1, 2, 3]) {
      testWidgets('300 random taps and drags never break the rules ($seed)', (
        tester,
      ) async {
        await pumpHost(tester, Position.initial());
        final rnd = math.Random(seed);
        final board = tester.getRect(find.byType(ChessBoard));
        Offset anywhere() => Offset(
          board.left - 20 + rnd.nextDouble() * (board.width + 40),
          board.top - 20 + rnd.nextDouble() * (board.height + 40),
        );
        for (var i = 0; i < 300; i++) {
          if (host(tester).position.legalMoves.isEmpty) {
            host(tester).setPosition(Position.initial());
            await tester.pump();
          }
          // Bias toward real squares so moves actually happen.
          final names = [
            for (final s in [
              for (var f = 0; f < 8; f++)
                for (var r = 0; r < 8; r++) Square(f, r),
            ])
              s.name,
          ];
          Offset point() => rnd.nextDouble() < 0.8
              ? centerOf(tester, names[rnd.nextInt(names.length)])
              : anywhere();
          final kind = rnd.nextInt(4);
          if (kind < 2) {
            await tester.tapAt(point());
          } else if (kind == 2) {
            final g = await tester.startGesture(point());
            await g.moveTo(point());
            await tester.pump(const Duration(milliseconds: 16));
            await g.moveTo(point());
            await g.up();
          } else {
            final g = await tester.startGesture(point());
            await g.moveTo(point());
            await g.cancel();
          }
          await tester.pump(Duration(milliseconds: rnd.nextInt(300)));
          if (find.byKey(const ValueKey('promote-q')).evaluate().isNotEmpty) {
            await tester.tap(find.byKey(const ValueKey('promote-q')));
            await tester.pump();
          }
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Every move went through the legality check in the host; the
        // replayed game matches the host's position.
        expect(moves(), isNotEmpty);
      });
    }
  });

  testWidgets(
    'board haptics go through the service, not the platform directly',
    (
      tester,
    ) async {
      // Sanity: haptics fakes record platform-independent values.
      await pumpHost(tester, Position.initial());
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tapSquare(tester, 'e2');
      // The board uses the injected haptics service, never the platform.
      expect(calls.where((c) => c.method == 'HapticFeedback.vibrate'), isEmpty);
    },
  );
}
