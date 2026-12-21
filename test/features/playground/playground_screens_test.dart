import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/turn_badge.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;

  Future<ProviderContainer> pumpApp(WidgetTester tester) async {
    feedback = TestFeedback();
    usePhoneScreen(tester);
    // Turn badges breathe forever; reduced motion makes them static so the
    // tests can settle.
    useReducedMotion(tester);
    final container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('en'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(find.byKey(ValueKey('sem-$name'))));
    await tester.pumpAndSettle();
  }

  testWidgets('map → playground → full game, a move, back home', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    // The Playground lives in the debug menu (map.md §8).
    await tester.tap(find.bySemanticsLabel('Developer menu'));
    await tester.pumpAndSettle();
    feedback.sfx.played.clear();
    await tester.tap(find.text('Playground'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Full game for two players'), findsOne);
    expect(find.bySemanticsLabel('Beaver on a small board'), findsOne);
    expect(find.bySemanticsLabel('Pony on a small board'), findsOne);

    await tester.tap(find.bySemanticsLabel('Full game for two players'));
    await tester.pumpAndSettle();
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(find.byType(TurnBadge), findsNWidgets(2));

    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e4');
    expect(container.read(fullGameProvider).game.moves, hasLength(1));

    // Moon's turn now: touching a Sun piece bounces the badge.
    await tapSquare(tester, 'd2');
    expect(container.read(fullGameProvider).badgeBounce, 1);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsOneWidget);
    // The short pause after leaving a page must end before the test does.
    await tester.pump(LeavingPages.shortest);
  });

  testWidgets('flip and restart with ✓ / ✕', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.playgroundFull);
    await tester.pumpAndSettle();
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e4');

    await tester.tap(find.byTooltip('Turn the board around'));
    await tester.pumpAndSettle();
    final a1 = tester.getRect(find.byKey(const ValueKey('sem-a1')));
    final h8 = tester.getRect(find.byKey(const ValueKey('sem-h8')));
    expect(a1.top, lessThan(h8.top));

    await tester.tap(find.byTooltip('Start again'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('No, keep playing'));
    await tester.pumpAndSettle();
    expect(container.read(fullGameProvider).game.moves, hasLength(1));

    await tester.tap(find.byTooltip('Start again'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Yes, start again'));
    await tester.pumpAndSettle();
    expect(container.read(fullGameProvider).game.moves, isEmpty);
  });

  testWidgets('checkmate shows the celebration card for the winner', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.playgroundFull);
    await tester.pumpAndSettle();
    for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
      container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
      await tester.pumpAndSettle();
    }
    expect(find.text('Moon team wins!'), findsOneWidget);
    expect(feedback.sfx.played, contains(Sfx.win));
    await tester.tap(find.byTooltip('Start again').first);
    await tester.pumpAndSettle();
    expect(find.text('Moon team wins!'), findsNothing);
  });

  testWidgets('beaver and pony sandboxes move a single piece', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.playgroundBeaver);
    await tester.pumpAndSettle();
    final c3 = tester.getSize(find.byKey(const ValueKey('sem-c3')));
    expect(c3.width, greaterThanOrEqualTo(64));
    await tapSquare(tester, 'c3');
    await tapSquare(tester, 'a3');
    expect(
      container
          .read(sandboxProvider(SandboxBoard.beaver))
          .position
          .pieceAt(Square.parse('a3')),
      Piece.whiteRook,
    );

    container.read(routerProvider).go(AppRoutes.playgroundPony);
    await tester.pumpAndSettle();
    await tapSquare(tester, 'b2');
    await tapSquare(tester, 'd3');
    expect(
      container
          .read(sandboxProvider(SandboxBoard.pony))
          .position
          .pieceAt(Square.parse('d3')),
      Piece.whiteKnight,
    );
  });

  testWidgets('owner switches change the age mode', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.playground);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ages 6–10'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show coordinates'));
    await tester.pumpAndSettle();
    final s = container.read(playgroundSettingsProvider);
    expect(s.ageOverride, isNotNull);
    expect(s.showCoordinates, isTrue);
  });

  testWidgets('R6: system back returns playground → map', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.playgroundBeaver);
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(await navigator.maybePop(), isTrue);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Beaver on a small board'), findsOne);
    expect(await navigator.maybePop(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsOneWidget);
    // The short pause after leaving a page must end before the test does.
    await tester.pump(LeavingPages.shortest);
  });

  testWidgets('Q1: during the flip crossfade the old board makes no move', (
    tester,
  ) async {
    feedback = TestFeedback();
    usePhoneScreen(tester);
    final container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('en'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    container.read(routerProvider).go(AppRoutes.playgroundFull);
    // Turn badges breathe forever: pump fixed frames instead of settling.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final g1 = tester.getCenter(find.byKey(const ValueKey('sem-g1')));
    final f3 = tester.getCenter(find.byKey(const ValueKey('sem-f3')));
    final drag = await tester.startGesture(g1);
    await tester.pump(const Duration(milliseconds: 16));
    await drag.moveTo(f3);
    await tester.pump(const Duration(milliseconds: 16));
    container.read(fullGameProvider.notifier).flip();
    await tester.pump(const Duration(milliseconds: 50));
    // The old board is still fading out under the finger.
    expect(find.byType(ChessBoard), findsNWidgets(2));
    await drag.up();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(fullGameProvider).game.moves, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
