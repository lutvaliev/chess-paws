// Stage 3 board API: tap mode, host signals, animation-end signal,
// showMoveMarkers, decorations (LESSON_SCHEMA §10).
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_feedback.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/board_overlays.dart';
import 'package:chess_paws/core/board/widgets/square_signal_effect.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

Square sq(String name) => Square.parse(name);

class _Host extends StatefulWidget {
  const _Host({
    required this.initial,
    required this.log,
    this.tapMode = false,
    this.enabled = true,
    this.showMoveMarkers = true,
    this.signals,
    this.decorations = const {},
    this.decorationLabels = const {},
  });

  final Position initial;
  final List<String> log;
  final bool tapMode;
  final bool enabled;
  final bool showMoveMarkers;
  final BoardSignals? signals;
  final Map<Square, Widget> decorations;
  final Map<Square, String> decorationLabels;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Position position = widget.initial;
  Move? lastMove;

  void apply(Move m) => setState(() {
    position = position.playKeepingTurn(m);
    lastMove = m;
  });

  @override
  Widget build(BuildContext context) => ChessBoard(
    position: position,
    lastMove: lastMove,
    interactiveSides: InteractiveSides.sun,
    tapMode: widget.tapMode,
    enabled: widget.enabled,
    showMoveMarkers: widget.showMoveMarkers,
    signals: widget.signals,
    decorations: widget.decorations,
    decorationLabels: widget.decorationLabels,
    onSquareTap: (s) => widget.log.add('tap ${s.name}'),
    onNotYourTurn: (s) => widget.log.add('notYourTurn ${s.name}'),
    onSelect: (s) => widget.log.add('select ${s.name}'),
    onMove: (m) {
      widget.log.add('move ${m.uci}');
      apply(m);
    },
    onMoveAnimationEnd: (m) => widget.log.add('animEnd ${m.uci}'),
  );
}

void main() {
  late TestFeedback feedback;
  late List<String> log;
  final position = Position.fromFen('5/5/2p2/5/R4 w - - 0 1');

  setUp(() {
    feedback = TestFeedback();
    log = [];
  });

  Future<void> pump(WidgetTester tester, _Host host) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(testApp(host, feedback));
    await tester.pumpAndSettle();
  }

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(find.byKey(ValueKey('sem-$name'))));
    await tester.pumpAndSettle();
  }

  group('tap mode', () {
    testWidgets('every square reports, never wiggles or selects', (
      tester,
    ) async {
      await pump(tester, _Host(initial: position, log: log, tapMode: true));
      await tapSquare(tester, 'a1'); // Own piece.
      await tapSquare(tester, 'c3'); // Other side's piece.
      await tapSquare(tester, 'e5'); // Empty.
      expect(log, ['tap a1', 'tap c3', 'tap e5']);
      expect(feedback.sfx.played, everyElement(Sfx.select));
      expect(feedback.sfx.played, hasLength(3));
      expect(feedback.haptics.played, everyElement(Haptic.selection));
    });

    testWidgets('disabled tap mode: no events', (tester) async {
      await pump(
        tester,
        _Host(initial: position, log: log, tapMode: true, enabled: false),
      );
      await tapSquare(tester, 'a1');
      await tapSquare(tester, 'e5');
      expect(log, isEmpty);
    });

    testWidgets('semantics: every square offers the select action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, _Host(initial: position, log: log, tapMode: true));
      expect(
        tester.getSemantics(find.byKey(const ValueKey('sem-e5'))),
        matchesSemantics(
          label: 'e5, empty',
          hasTapAction: true,
          hasSelectedState: true,
          onTapHint: 'Select',
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('showMoveMarkers: false hides the dots', (tester) async {
    await pump(
      tester,
      _Host(initial: position, log: log, showMoveMarkers: false),
    );
    await tapSquare(tester, 'a1');
    expect(log, ['select a1']);
    expect(
      tester.widget<MoveMarkers>(find.byType(MoveMarkers)).targets,
      isEmpty,
    );
  });

  testWidgets('markers are shown by default', (tester) async {
    await pump(tester, _Host(initial: position, log: log));
    await tapSquare(tester, 'a1');
    expect(
      tester.widget<MoveMarkers>(find.byType(MoveMarkers)).targets,
      isNotEmpty,
    );
  });

  group('onMoveAnimationEnd', () {
    testWidgets('fires after the move animation', (tester) async {
      await pump(tester, _Host(initial: position, log: log));
      tester.state<_HostState>(find.byType(_Host)).apply(Move.fromUci('a1a4'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(log, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      expect(log, ['animEnd a1a4']);
    });

    testWidgets('reduced motion: right after the frame', (tester) async {
      useReducedMotion(tester);
      await pump(tester, _Host(initial: position, log: log));
      tester.state<_HostState>(find.byType(_Host)).apply(Move.fromUci('a1a4'));
      await tester.pump();
      await tester.pump();
      expect(log, ['animEnd a1a4']);
    });
  });

  group('host signals', () {
    testWidgets('miss: bounce + light haptic + ripple overlay', (tester) async {
      final signals = BoardSignals();
      addTearDown(signals.dispose);
      await pump(tester, _Host(initial: position, log: log, signals: signals));
      signals.miss(sq('e5'));
      await tester.pump();
      expect(feedback.sfx.played, [Sfx.bounce]);
      expect(feedback.haptics.played, [Haptic.light]);
      expect(find.byType(SquareSignalEffect), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(SquareSignalEffect), findsNothing);
    });

    testWidgets('found: lesson sound; celebrate/twinkle are silent', (
      tester,
    ) async {
      final signals = BoardSignals();
      addTearDown(signals.dispose);
      await pump(tester, _Host(initial: position, log: log, signals: signals));
      signals
        ..found(sq('b2'))
        ..celebrate({sq('c2'), sq('d2')})
        ..twinkle(sq('e2'));
      await tester.pump();
      expect(feedback.sfx.played, [Sfx.lessonFound]);
      expect(find.byType(SquareSignalEffect), findsNWidgets(4));
      await tester.pumpAndSettle();
    });

    testWidgets('invite on a piece makes it hop (no overlay)', (tester) async {
      final signals = BoardSignals();
      addTearDown(signals.dispose);
      await pump(tester, _Host(initial: position, log: log, signals: signals));
      signals.invite({sq('a1'), sq('e5')});
      await tester.pump();
      expect(find.byType(SquareSignalEffect), findsOneWidget, reason: 'e5');
      await tester.pumpAndSettle();
    });

    testWidgets('stale signals are dropped when a board attaches', (
      tester,
    ) async {
      final signals = BoardSignals()..miss(sq('a1'));
      addTearDown(signals.dispose);
      await pump(tester, _Host(initial: position, log: log, signals: signals));
      expect(feedback.sfx.played, isEmpty);
    });
  });

  testWidgets('decorations render and label their squares', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      _Host(
        initial: position,
        log: log,
        decorations: {
          sq('e5'): BoardDecoration.single(DecorationKind.carrot),
          sq('b2'): const BoardDecoration(
            kinds: [DecorationKind.highlight, DecorationKind.pawprint],
          ),
          sq('d1'): BoardDecoration.single(DecorationKind.flag),
        },
        decorationLabels: {sq('e5'): 'carrot'},
      ),
    );
    expect(find.byType(BoardDecoration), findsNWidgets(3));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('sem-e5'))),
      matchesSemantics(
        label: 'e5, empty',
        hint: 'carrot',
        hasTapAction: true,
        hasSelectedState: true,
      ),
    );
    handle.dispose();
  });

  group('controller and feedback tables', () {
    test('tap mode controller: SquareTapped, nothing movable', () {
      final events = <BoardEvent>[];
      final c = BoardController(
        position: position,
        onEvent: events.add,
        tapMode: true,
      );
      expect(c.isMovable(sq('a1')), isFalse);
      expect(c.pointerDown(sq('a1')), isFalse);
      c.tap(sq('a1'));
      expect((events.single as SquareTapped).square, sq('a1'));
      expect(c.selected, isNull);
    });

    test('switching to tap mode clears a selection', () {
      final events = <BoardEvent>[];
      final c = BoardController(position: position, onEvent: events.add)
        ..tap(sq('a1'));
      expect(c.selected, sq('a1'));
      c.configure(
        position: position,
        interactiveSides: InteractiveSides.both,
        promotionPolicy: PromotionPolicy.ask,
        enabled: true,
        tapMode: true,
      );
      expect(c.selected, isNull);
      expect(events.last, isA<SelectionCleared>());
    });

    test('feedback for SquareTapped and signals', () {
      expect(
        BoardFeedback.forEvent(SquareTapped(sq('a1'))),
        const BoardCue(sound: Sfx.select, haptic: Haptic.selection),
      );
      expect(
        BoardFeedback.forSignal(BoardSignalKind.miss),
        const BoardCue(sound: Sfx.bounce, haptic: Haptic.light),
      );
      expect(
        BoardFeedback.forSignal(BoardSignalKind.found),
        const BoardCue(sound: Sfx.lessonFound, haptic: Haptic.light),
      );
      for (final k in [
        BoardSignalKind.twinkle,
        BoardSignalKind.celebrate,
        BoardSignalKind.invite,
      ]) {
        expect(BoardFeedback.forSignal(k), BoardCue.none);
      }
    });

    test('decoration kinds: ids, manifest keys, authorable', () {
      expect(DecorationKind.tryParse('carrot'), DecorationKind.carrot);
      expect(DecorationKind.tryParse('nope'), isNull);
      expect(DecorationKind.pawprint.assetKey, 'deco.pawprint');
      expect(
        DecorationKind.authorable,
        isNot(contains(DecorationKind.pawprint)),
      );
    });
  });
}
