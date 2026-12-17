import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  group('full game', () {
    test('plays legal moves, ignores illegal ones', () {
      final sub = container.listen(fullGameProvider, (_, _) {});
      addTearDown(sub.close);
      final c = container.read(fullGameProvider.notifier)
        ..play(Move.fromUci('e2e4'))
        ..play(Move.fromUci('e2e4'));
      final state = container.read(fullGameProvider);
      expect(state.game.moves, [Move.fromUci('e2e4')]);
      expect(state.lastMove, Move.fromUci('e2e4'));
      c
        ..flip()
        ..bounceTurnBadge();
      expect(
        container.read(fullGameProvider).orientation,
        BoardOrientation.moonAtBottom,
      );
      expect(container.read(fullGameProvider).badgeBounce, 1);
      c.restart();
      final restarted = container.read(fullGameProvider);
      expect(restarted.game.moves, isEmpty);
      expect(restarted.lastMove, isNull);
      expect(restarted.orientation, BoardOrientation.moonAtBottom);
    });

    test('no moves after checkmate', () {
      final sub = container.listen(fullGameProvider, (_, _) {});
      addTearDown(sub.close);
      final c = container.read(fullGameProvider.notifier);
      for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
        c.play(Move.fromUci(uci));
      }
      final game = container.read(fullGameProvider).game;
      expect(game.outcome?.winner, Side.black);
      c.play(Move.fromUci('a2a3'));
      expect(container.read(fullGameProvider).game.moves, hasLength(4));
    });
  });

  group('sandboxes', () {
    test('beaver starts on c3 (5×5), pony on b2 (4×4) with 4 jumps', () {
      final beaver = SandboxBoard.beaver.startPosition;
      expect(beaver.size, BoardSize(5, 5));
      expect(beaver.pieceAt(Square.parse('c3')), Piece.whiteRook);
      expect(beaver.hasKing(Side.white), isFalse);
      final pony = SandboxBoard.pony.startPosition;
      expect(pony.size, BoardSize(4, 4));
      expect(pony.legalMovesFrom(Square.parse('b2')), hasLength(4));
    });

    test('the piece keeps the turn forever; restart resets', () {
      final provider = sandboxProvider(SandboxBoard.pony);
      final sub = container.listen(provider, (_, _) {});
      addTearDown(sub.close);
      final c = container.read(provider.notifier)
        ..play(Move.fromUci('b2d3'))
        ..play(Move.fromUci('d3b4'));
      final state = container.read(provider);
      expect(state.position.pieceAt(Square.parse('b4')), Piece.whiteKnight);
      expect(state.position.sideToMove, Side.white);
      c.restart();
      expect(
        container.read(provider).position,
        SandboxBoard.pony.startPosition,
      );
      expect(container.read(provider).lastMove, isNull);
    });
  });

  test('settings: age override and coordinates', () {
    final c = container.read(playgroundSettingsProvider.notifier);
    expect(
      container.read(playgroundSettingsProvider).ageFor(AgeMode.toddler),
      AgeMode.toddler,
    );
    c
      ..setAgeOverride(AgeMode.junior)
      ..toggleCoordinates();
    final s = container.read(playgroundSettingsProvider);
    expect(s.ageFor(AgeMode.toddler), AgeMode.junior);
    expect(s.showCoordinates, isTrue);
  });
}
