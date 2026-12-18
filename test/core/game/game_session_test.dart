import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/game/game_session.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers with the given moves in order; an empty queue is an error.
class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async =>
      Move.fromUci(replies.removeAt(0));
}

void main() {
  GameSession make(
    List<String> replies, {
    HintSource? hint,
    Side childSide = Side.white,
    Game? game,
  }) {
    final s = GameSession(
      opponent: _Scripted(replies),
      hintSource: hint ?? (_) async => Move.fromUci('e2e4'),
      childSide: childSide,
      game: game,
    );
    addTearDown(s.dispose);
    return s;
  }

  void second(FakeAsync a) => a.elapse(const Duration(seconds: 1));

  test('the opponent replies after the delay', () {
    fakeAsync((a) {
      final s = make(['e7e5'])..play(Move.fromUci('e2e4'));
      expect(s.thinking, isTrue);
      expect(s.canMove, isFalse);
      a.elapse(const Duration(milliseconds: 500));
      expect(s.game.uciMoves, ['e2e4']);
      second(a);
      expect(s.game.uciMoves, ['e2e4', 'e7e5']);
      expect(s.lastMove, Move.fromUci('e7e5'));
      expect(s.canMove, isTrue);
    });
  });

  test('illegal moves and moves while thinking are ignored', () {
    fakeAsync((a) {
      final s = make(['e7e5'])..play(Move.fromUci('e2e5'));
      expect(s.game.moves, isEmpty);
      s
        ..play(Move.fromUci('e2e4'))
        ..play(Move.fromUci('d7d5'));
      expect(s.game.moves, hasLength(1));
      second(a);
    });
  });

  test('undo takes back the reply and the child move', () {
    fakeAsync((a) {
      final s = make(['e7e5'])..play(Move.fromUci('e2e4'));
      second(a);
      s.undo();
      expect(s.game.moves, isEmpty);
      expect(s.lastMove, isNull);
      expect(s.canUndo, isFalse);
      s.undo();
      expect(s.game.moves, isEmpty);
    });
  });

  test('undo while the opponent thinks drops the late reply', () {
    fakeAsync((a) {
      final s = make(['e7e5'])
        ..play(Move.fromUci('e2e4'))
        ..undo();
      expect(s.thinking, isFalse);
      second(a);
      expect(s.game.moves, isEmpty);
      expect(s.canMove, isTrue);
    });
  });

  test('undo works after the game ended', () {
    fakeAsync((a) {
      final s = make(
        [],
        game: Game(Position.fromFen('6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1')),
      )..play(Move.fromUci('a1a8'));
      expect(s.game.outcome?.winner, Side.white);
      expect(s.canMove, isFalse);
      s.undo();
      expect(s.game.isOver, isFalse);
      expect(s.canMove, isTrue);
    });
  });

  test('a child playing Moon: the opponent opens, its move stays', () {
    fakeAsync((a) {
      final s = make(['e2e4', 'd2d4'], childSide: Side.black);
      expect(s.thinking, isTrue);
      second(a);
      expect(s.canUndo, isFalse);
      s.play(Move.fromUci('e7e5'));
      second(a);
      s.undo();
      expect(s.game.uciMoves, ['e2e4']);
    });
  });

  test('a hint appears once and goes away with the next move', () {
    fakeAsync((a) {
      var asked = 0;
      final s = make(
        ['e7e5'],
        hint: (_) async {
          asked++;
          return Move.fromUci('g1f3');
        },
      );
      unawaited(s.requestHint());
      expect(s.hintPending, isTrue);
      a.flushMicrotasks();
      expect(s.hint, Move.fromUci('g1f3'));
      unawaited(s.requestHint());
      a.flushMicrotasks();
      expect(asked, 1);
      s.play(Move.fromUci('e2e4'));
      expect(s.hint, isNull);
      second(a);
    });
  });

  test('a late hint for an old position is dropped', () {
    fakeAsync((a) {
      final answer = Completer<Move?>();
      final s = make(['e7e5'], hint: (_) => answer.future);
      unawaited(s.requestHint());
      s.play(Move.fromUci('e2e4'));
      answer.complete(Move.fromUci('g1f3'));
      second(a);
      expect(s.hint, isNull);
      expect(s.hintPending, isFalse);
    });
  });

  test('a failing hint ends quietly', () {
    fakeAsync((a) {
      final s = make([], hint: (_) async => throw StateError('x'));
      unawaited(s.requestHint());
      a.flushMicrotasks();
      expect(s.hintPending, isFalse);
      expect(s.hint, isNull);
    });
  });

  test('a failing opponent can be asked again', () {
    fakeAsync((a) {
      final replies = <String>[];
      final s = make(replies)..play(Move.fromUci('e2e4'));
      second(a);
      expect(s.replyFailed, isTrue);
      expect(s.canMove, isFalse);
      replies.add('e7e5');
      s.retry();
      second(a);
      expect(s.replyFailed, isFalse);
      expect(s.game.uciMoves, ['e2e4', 'e7e5']);
    });
  });

  test('restart and dispose ignore a pending reply', () {
    fakeAsync((a) {
      final s = make(['e7e5'])
        ..play(Move.fromUci('e2e4'))
        ..restart();
      second(a);
      expect(s.game.moves, isEmpty);

      GameSession(opponent: _Scripted(['e7e5']))
        ..play(Move.fromUci('e2e4'))
        ..dispose();
      second(a);
    });
  });

  test('two players on one device: both move, undo is one move', () {
    final s = GameSession(opponent: const LocalHotseatOpponent());
    addTearDown(s.dispose);
    s
      ..play(Move.fromUci('e2e4'))
      ..play(Move.fromUci('e7e5'));
    expect(s.game.moves, hasLength(2));
    s.undo();
    expect(s.game.uciMoves, ['e2e4']);
  });

  test('the computer and the hint answer from a real isolate', () async {
    final game = Game().playUci('e2e4');
    final reply = await const LocalAIOpponent(AiLevel.easy).requestMove(game);
    expect(game.position.isLegal(reply), isTrue);
    final hint = await computeHint(game);
    expect(game.position.isLegal(hint!), isTrue);
  });
}
