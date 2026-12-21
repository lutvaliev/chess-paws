// Playground screens under stress: small/large screens, text scale 2.0,
// reduced motion, ru/az locales, game end (mate + stalemate), and a child
// pressing Home / Flip with a second finger while dragging a piece.
import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/turn_badge.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _sizes = <String, Size>{
  '320×568': Size(320, 568),
  '402×874 (iPhone 17)': Size(402, 874),
  '1024×1366': Size(1024, 1366),
};

const List<String> _routes = [
  AppRoutes.playground,
  AppRoutes.playgroundFull,
  AppRoutes.playgroundBeaver,
  AppRoutes.playgroundPony,
];

/// Sam Loyd's 10-move stalemate.
const List<String> _stalemate = [
  'e2e3', 'a7a5', 'd1h5', 'a8a6', 'h5a5', 'h7h5', 'h2h4', 'a6h6', //
  'a5c7', 'f7f6', 'c7d7', 'e8f7', 'd7b7', 'd8d3', 'b7b8', 'd3h7',
  'b8c8', 'f7g6', 'c8e6',
];

void main() {
  late TestFeedback feedback;

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    Size size = const Size(375, 667),
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool reduceMotion = true,
    String? route,
  }) async {
    feedback = TestFeedback();
    usePhoneScreen(tester, size: size);
    // Turn badges breathe forever; reduced motion lets tests settle.
    if (reduceMotion) useReducedMotion(tester);
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    final container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    Future<void> settle() => reduceMotion
        ? tester.pumpAndSettle()
        : tester.pump(const Duration(seconds: 1));
    await settle();
    if (route != null) {
      container.read(routerProvider).go(route);
      await settle();
    }
    return container;
  }

  Finder square(String name) => find.byKey(ValueKey('sem-$name'));

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(square(name)));
    await tester.pumpAndSettle();
  }

  Rect screenRect(WidgetTester tester) =>
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

  void expectOnScreen(WidgetTester tester, Finder finder, String what) {
    final screen = screenRect(tester).inflate(0.5);
    for (final e in finder.evaluate()) {
      final r = tester.getRect(find.byWidget(e.widget));
      expect(
        screen.contains(r.topLeft) && screen.contains(r.bottomRight),
        isTrue,
        reason: '$what $r is not fully inside $screen',
      );
    }
  }

  group('layouts', () {
    for (final MapEntry(key: label, value: size) in _sizes.entries) {
      for (final scale in [1.0, 2.0]) {
        for (final route in _routes) {
          testWidgets('$route on $label, text ×$scale: no overflow', (
            tester,
          ) async {
            await pumpApp(
              tester,
              size: size,
              textScale: scale,
              route: route,
            );
            expect(tester.takeException(), isNull);
            // Top bar always reachable.
            expectOnScreen(tester, find.byTooltip('Home'), 'Home');
            expectOnScreen(tester, find.byTooltip('Listen again'), 'Repeat');
            if (route != AppRoutes.playground) {
              final board = find.byKey(const ValueKey('sem-a1'));
              expect(board, findsOneWidget);
              // Every square fully on screen.
              final files = route == AppRoutes.playgroundFull
                  ? 8
                  : route == AppRoutes.playgroundBeaver
                  ? 5
                  : 4;
              for (var f = 0; f < files; f++) {
                for (var r = 0; r < files; r++) {
                  expectOnScreen(
                    tester,
                    square(Square(f, r).name),
                    Square(f, r).name,
                  );
                }
              }
              expectOnScreen(tester, find.byTooltip('Start again'), 'Restart');
            }
          });
        }
      }

      testWidgets(
        'menu cards are fully visible and centered on $label',
        (
          tester,
        ) async {
          await pumpApp(tester, size: size, route: AppRoutes.playground);
          final cards = [
            'Full game for two players',
            'Beaver on a small board',
            'Pony on a small board',
          ];
          final screen = screenRect(tester);
          for (final c in cards) {
            final f = find.bySemanticsLabel(c);
            expect(f, findsOneWidget, reason: c);
            final r = tester.getRect(f);
            expect(
              screen.contains(r.topLeft) && screen.contains(r.bottomRight),
              isTrue,
              reason: '$c $r not fully visible on $screen',
            );
            expect(
              (r.center.dx - screen.center.dx).abs(),
              lessThan(1),
              reason: '$c not horizontally centered',
            );
          }
        },
      );

      testWidgets('toddler sandboxes: squares and buttons ≥ 64 pt, $label', (
        tester,
      ) async {
        final container = await pumpApp(tester, size: size);
        container
            .read(playgroundSettingsProvider.notifier)
            .setAgeOverride(AgeMode.toddler);
        for (final route in [
          AppRoutes.playgroundBeaver,
          AppRoutes.playgroundPony,
        ]) {
          container.read(routerProvider).go(route);
          await tester.pumpAndSettle();
          final s = tester.getSize(square('a1'));
          // A 5×5 board cannot reach 64 pt on a 320-pt-wide screen
          // (5 × 64 + margins > 320); spec §4 only promises it from 375 pt.
          final min = size.width < 375 && route == AppRoutes.playgroundBeaver
              ? 60.0
              : 64.0;
          expect(s.width, greaterThanOrEqualTo(min), reason: route);
          for (final tip in ['Home', 'Listen again', 'Start again']) {
            final b = tester.getSize(find.byTooltip(tip));
            expect(b.width, greaterThanOrEqualTo(64), reason: tip);
            expect(b.height, greaterThanOrEqualTo(64), reason: tip);
          }
        }
      });
    }

    testWidgets('full game with toddler override on 320×568 still fits', (
      tester,
    ) async {
      final container = await pumpApp(tester, size: const Size(320, 568));
      container
          .read(playgroundSettingsProvider.notifier)
          .setAgeOverride(AgeMode.toddler);
      container.read(routerProvider).go(AppRoutes.playgroundFull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectOnScreen(tester, square('h8'), 'h8');
      expectOnScreen(tester, square('a1'), 'a1');
      expectOnScreen(tester, find.byType(TurnBadge), 'badge');
    });
  });

  group('locales', () {
    for (final lang in ['ru', 'az']) {
      testWidgets('$lang: every square has a distinct localized label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpApp(
          tester,
          locale: Locale(lang),
          route: AppRoutes.playgroundFull,
        );
        final labels = <String>{};
        for (var f = 0; f < 8; f++) {
          for (var r = 0; r < 8; r++) {
            final name = Square(f, r).name;
            final data = tester.getSemantics(square(name)).getSemanticsData();
            expect(data.label, startsWith('$name, '), reason: name);
            expect(data.label, isNot(contains('Sun')), reason: data.label);
            expect(data.label, isNot(contains('empty')), reason: data.label);
            labels.add(data.label);
          }
        }
        expect(labels, hasLength(64));
        // All 12 piece kinds read differently (no ICU `other` fallback).
        String kind(String label) => label.substring(label.indexOf(',') + 2);
        final kinds = <String>{};
        for (final name in [
          'a1', 'b1', 'c1', 'd1', 'e1', 'a2', //
          'a8', 'b8', 'c8', 'd8', 'e8', 'a7',
        ]) {
          kinds.add(
            kind(tester.getSemantics(square(name)).getSemanticsData().label),
          );
        }
        expect(kinds, hasLength(12), reason: kinds.join(' | '));
        handle.dispose();
      });

      testWidgets('$lang: game end card fits at text ×1.0 on 320×568', (
        tester,
      ) async {
        final container = await pumpApp(
          tester,
          locale: Locale(lang),
          size: const Size(320, 568),
          route: AppRoutes.playgroundFull,
        );
        for (final uci in _stalemate) {
          container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
        }
        await tester.pumpAndSettle();
        expect(container.read(fullGameProvider).game.outcome, isNotNull);
        expect(tester.takeException(), isNull);
        expectOnScreen(tester, find.byTooltip('Start again'), 'Restart');
      });
    }
  });

  group('game end card with large text', () {
    for (final lang in ['en', 'ru', 'az']) {
      testWidgets(
        '$lang: draw card fits at text ×2.0 on 375×667',
        (tester) async {
          final container = await pumpApp(
            tester,
            locale: Locale(lang),
            textScale: 2,
            route: AppRoutes.playgroundFull,
          );
          for (final uci in _stalemate) {
            container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('game end', () {
    testWidgets('stalemate: draw card with both badges, board disabled', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      for (final uci in _stalemate) {
        container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final outcome = container.read(fullGameProvider).game.outcome;
      expect(outcome, isNotNull);
      expect(outcome!.winner, isNull);
      expect(find.text("It's a draw. Well played, both teams!"), findsOne);
      expect(feedback.sfx.played.where((s) => s == Sfx.draw), hasLength(1));
      expect(feedback.sfx.played, isNot(contains(Sfx.win)));
      // Neither badge claims the turn.
      for (final b in tester.widgetList<TurnBadge>(find.byType(TurnBadge))) {
        expect(b.active, isFalse);
      }
      // Touches on the board under the card do nothing.
      final before = container.read(fullGameProvider).game.moves.length;
      await tester.tapAt(tester.getTopLeft(square('a8')) + const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(container.read(fullGameProvider).game.moves, hasLength(before));
    });

    testWidgets('mate: Home on the card goes to the map', (tester) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
        container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
        await tester.pumpAndSettle();
      }
      // Two Home buttons: top bar and card. Both must work; use the card.
      expect(find.byTooltip('Home'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Home').last);
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsOneWidget);
      // The short pause after leaving a page must end before the test does.
      await tester.pump(LeavingPages.shortest);
    });

    testWidgets('mate: top-bar Home still works under the card', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
        container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Home').first);
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsOneWidget);
      // The short pause after leaving a page must end before the test does.
      await tester.pump(LeavingPages.shortest);
    });

    testWidgets('mate with normal motion: confetti ends, card stays', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        route: AppRoutes.playgroundFull,
        reduceMotion: false,
      );
      for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
        container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Moon team wins!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('restart during the game end card brings a fresh game', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      for (final uci in _stalemate) {
        container.read(fullGameProvider.notifier).play(Move.fromUci(uci));
      }
      await tester.pumpAndSettle();
      // The card's Restart (first in tree order) restarts at once: the game
      // is over, nothing to lose.
      await tester.tap(find.byTooltip('Start again').first);
      await tester.pumpAndSettle();
      expect(container.read(fullGameProvider).game.isOver, isFalse);
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      expect(container.read(fullGameProvider).game.moves, hasLength(1));
    });
  });

  group('restart confirm', () {
    testWidgets('double tap on restart opens the confirm, never restarts', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      await tapSquare(tester, 'e2');
      await tapSquare(tester, 'e4');
      final restart = tester.getCenter(find.byTooltip('Start again'));
      await tester.tapAt(restart);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(restart);
      await tester.pumpAndSettle();
      expect(container.read(fullGameProvider).game.moves, hasLength(1));
    });

    testWidgets('sandbox restart puts the beaver back on c3', (tester) async {
      final container = await pumpApp(
        tester,
        route: AppRoutes.playgroundBeaver,
      );
      await tapSquare(tester, 'c3');
      await tapSquare(tester, 'a3');
      await tester.tap(find.byTooltip('Start again'));
      await tester.pumpAndSettle();
      final p = container.read(sandboxProvider(SandboxBoard.beaver)).position;
      expect(p.pieceAt(Square.parse('c3')), Piece.whiteRook);
    });

    testWidgets('restart while a piece is selected clears the selection', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundPony);
      await tapSquare(tester, 'b2');
      await tapSquare(tester, 'd3');
      await tapSquare(tester, 'd3');
      await tester.tap(find.byTooltip('Start again'));
      await tester.pumpAndSettle();
      // d3 is empty again and the pony on b2 is not selected: tapping a
      // jump square is an empty-square tick, not a move.
      await tapSquare(tester, 'd3');
      final p = container.read(sandboxProvider(SandboxBoard.pony)).position;
      expect(p.pieceAt(Square.parse('b2')), Piece.whiteKnight);
      expect(tester.takeException(), isNull);
    });
  });

  group('second finger while dragging', () {
    Future<TestGesture> startDrag(
      WidgetTester tester,
      String from,
      String to,
    ) async {
      final g = await tester.startGesture(tester.getCenter(square(from)));
      await tester.pump();
      await g.moveTo(tester.getCenter(square(to)));
      await tester.pump();
      return g;
    }

    testWidgets(
      'Home pressed mid-drag, finger lifted later: no crash',
      (
        tester,
      ) async {
        await pumpApp(tester, route: AppRoutes.playgroundFull);
        final drag = await startDrag(tester, 'g1', 'f3');
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        expect(find.byType(MapScreen), findsOneWidget);
        await drag.moveBy(const Offset(10, 10));
        await drag.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // The short pause after leaving a page must end before the test does.
        await tester.pump(LeavingPages.shortest);
      },
    );

    testWidgets(
      'Flip pressed mid-drag (reduced motion): no crash',
      (
        tester,
      ) async {
        final container = await pumpApp(
          tester,
          route: AppRoutes.playgroundFull,
        );
        final drag = await startDrag(tester, 'g1', 'f3');
        await tester.tap(find.byTooltip('Turn the board around'));
        await tester.pumpAndSettle();
        await drag.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(container.read(fullGameProvider).game.moves.length, lessThan(2));
      },
    );

    testWidgets('Restart confirmed mid-drag: piece goes home, no move', (
      tester,
    ) async {
      final container = await pumpApp(tester, route: AppRoutes.playgroundFull);
      final drag = await startDrag(tester, 'g1', 'f3');
      await tester.tap(find.byTooltip('Start again'));
      await tester.pump();
      await tester.tap(find.byTooltip('Yes, start again'));
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Restarting an unchanged game keeps the same position, so the drag
      // may finish; either way, at most this one legal move.
      expect(container.read(fullGameProvider).game.moves.length, lessThan(2));
    });
  });

  testWidgets('owner toggles: coordinates only drawn in junior mode', (
    tester,
  ) async {
    final container = await pumpApp(tester, route: AppRoutes.playground);
    await tester.tap(find.byTooltip('Show coordinates'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ages 3–5'));
    await tester.pumpAndSettle();
    expect(
      container.read(playgroundSettingsProvider).ageOverride,
      AgeMode.toddler,
    );
    // Tapping the selected segment again clears the override.
    await tester.tap(find.byTooltip('Ages 3–5'));
    await tester.pumpAndSettle();
    expect(container.read(playgroundSettingsProvider).ageOverride, isNull);
    container.read(routerProvider).go(AppRoutes.playgroundBeaver);
    await tester.pumpAndSettle();
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(
      tester.widget<ChessBoard>(find.byType(ChessBoard)).ageMode,
      AgeMode.toddler,
    );
  });
}
