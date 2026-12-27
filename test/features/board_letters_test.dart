// The switch for letters and numbers on the board edge (D-037).
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  final letters = find.byKey(const ValueKey('coordinates'));

  Future<void> set(AppHarness app, {required bool on}) async {
    await app.container
        .read(settingsRepositoryProvider)
        .setCoordinates(kDefaultProfileId, enabled: on);
    await app.advance(0.5);
  }

  for (final (name, route) in [
    ('game', AppRoutes.playAgainst('hedgehog')),
    ('mini-game', AppRoutes.minigame('mate_j1')),
    ('daily quest', AppRoutes.dailyPlay),
  ]) {
    testWidgets('$name: letters follow the setting at once', (tester) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(route, wait: 3);
      expect(find.byType(ChessBoard), findsOneWidget);
      expect(letters, findsOneWidget);
      await set(app, on: false);
      expect(letters, findsNothing);
      await set(app, on: true);
      expect(letters, findsOneWidget);
    });
  }

  testWidgets('3-5: never, even with the setting on', (tester) async {
    final app = AppHarness(tester);
    await app.boot(mode: AgeMode.toddler);
    await set(app, on: true);
    await app.go(AppRoutes.playAgainst('hedgehog'), wait: 3);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(letters, findsNothing);
  });

  testWidgets('other lessons stay without letters', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await set(app, on: true);
    await app.go(AppRoutes.lesson('board_j1'), wait: 3);
    await tester.tap(find.bySemanticsLabel('Start'));
    await app.advance(2);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(letters, findsNothing);
  });

  testWidgets('a lesson about square names keeps its letters', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: {'board_j1': 3, 'board_j2': 3});
    await set(app, on: false);
    await app.go(AppRoutes.lesson('board_j3'), wait: 3);
    await tester.tap(find.bySemanticsLabel('Start'));
    await app.advance(2);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(letters, findsOneWidget);
  });
}
