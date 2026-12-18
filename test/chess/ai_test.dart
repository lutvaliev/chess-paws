import 'dart:math';

import 'package:chess_paws/chess/chess.dart';
import 'package:test/test.dart';

List<ScoredMove> _rank(String fen, int depth, {int margin = 0}) =>
    MoveSearch(depth: depth).rank(Position.fromFen(fen), margin: margin);

/// Points for [a] out of [games] against [b], alternating colours.
double _match(AiLevel a, AiLevel b, {required int games}) {
  var points = 0.0;
  for (var g = 0; g < games; g++) {
    final white = g.isEven ? a : b;
    final players = {
      Side.white: ComputerPlayer(white, random: Random(g * 2 + 1)),
      Side.black: ComputerPlayer(
        g.isEven ? b : a,
        random: Random(g * 2 + 2),
      ),
    };
    var game = Game();
    while (!game.isOver && game.moves.length < 160) {
      game = game.play(
        players[game.position.sideToMove]!.chooseMove(game)!,
      );
    }
    final winner = game.outcome?.winner;
    if (winner == null) {
      points += 0.5;
    } else if ((winner == Side.white) == (white == a)) {
      points += 1;
    }
  }
  return points;
}

void main() {
  group('MoveSearch', () {
    test('finds mate in one at every depth', () {
      const fen = '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1';
      for (final depth in [1, 2, 3]) {
        final best = _rank(fen, depth).first;
        expect(best.move.uci, 'e1e8');
        expect(best.score, MoveSearch.mateScore - 1);
      }
    });

    test('finds mate in two', () {
      // 1.Ra7 (any) 2.Rb8#: a two-rook ladder.
      const fen = '7k/8/R7/1R6/8/8/8/6K1 w - - 0 1';
      var p = Position.fromFen(fen);
      p = p.play(MoveSearch(depth: 3).rank(p).first.move);
      p = p.play(p.legalMoves.first);
      p = p.play(MoveSearch(depth: 1).rank(p).first.move);
      expect(p.isCheckmate, isTrue);
    });

    test('takes a free piece and leaves a defended one', () {
      expect(
        _rank('4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1', 1).first.move.uci,
        'd2d5',
      );
      expect(
        _rank('4k3/8/4p3/3n4/8/8/3Q4/4K3 w - - 0 1', 1).first.move.uci,
        isNot('d2d5'),
      );
    });

    test('promotes to a queen', () {
      expect(
        _rank('8/P6k/8/8/8/8/8/K7 w - - 0 1', 1).first.move.uci,
        'a7a8q',
      );
    });

    test('no legal move gives an empty ranking', () {
      expect(_rank('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1', 2), isEmpty);
    });

    test('avoids stalemate when winning', () {
      final p = Position.fromFen('7k/8/6K1/8/8/8/8/5Q2 w - - 0 1');
      final best = MoveSearch(depth: 2).rank(p).first.move;
      expect(p.play(best).isStalemate, isFalse);
    });

    test('margin keeps only moves close to the best, best first', () {
      final all = _rank(Position.initial().toFen(), 2, margin: 30);
      expect(all.length, greaterThan(1));
      for (var i = 1; i < all.length; i++) {
        expect(all[i].score, lessThanOrEqualTo(all[i - 1].score));
        expect(all[i].score, greaterThanOrEqualTo(all.first.score - 30));
      }
      expect('${all.first}', contains(all.first.move.uci));
    });

    test('a tiny node budget still gives a legal move', () {
      final p = Position.initial();
      final best = MoveSearch(depth: 5, maxNodes: 1).rank(p).first.move;
      expect(p.isLegal(best), isTrue);
    });

    test('a winning side does not step into a drawn repetition', () {
      final p = Position.fromFen('7k/8/8/8/8/8/R7/K7 w - - 0 1');
      final search = MoveSearch(depth: 2);
      final best = search.rank(p).first.move;
      final other = search
          .rank(p, drawn: {p.play(best).repetitionKey})
          .first
          .move;
      expect(other, isNot(best));
    });

    test('works on small boards without kings', () {
      final p = Position.fromFen('3p/4/P3/4 w - - 0 1');
      expect(p.isLegal(MoveSearch(depth: 3).rank(p).first.move), isTrue);
    });
  });

  group('ComputerPlayer', () {
    test('every level plays a legal game', () {
      for (final level in AiLevel.values) {
        final player = ComputerPlayer(level, random: Random(5));
        var game = Game();
        for (var i = 0; i < 24 && !game.isOver; i++) {
          game = game.play(player.chooseMove(game)!);
        }
        expect(game.moves, isNotEmpty);
      }
    });

    test('a finished game has no move and no hint', () {
      final over = Game(Position.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1'));
      expect(ComputerPlayer(AiLevel.easy).chooseMove(over), isNull);
      expect(ComputerPlayer.bestMove(over), isNull);
    });

    test('the expert never misses mate in one', () {
      final game = Game(
        Position.fromFen('6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1'),
      );
      for (var seed = 0; seed < 10; seed++) {
        final move = ComputerPlayer(
          AiLevel.expert,
          random: Random(seed),
        ).chooseMove(game);
        expect(move!.uci, 'e1e8');
      }
      expect(ComputerPlayer.bestMove(game)!.uci, 'e1e8');
    });

    test('the expert mates a lone king with a queen', () {
      final white = ComputerPlayer(AiLevel.expert, random: Random(1));
      final black = ComputerPlayer(AiLevel.medium, random: Random(2));
      var game = Game(Position.fromFen('8/8/8/3k4/8/8/8/Q3K3 w - - 0 1'));
      while (!game.isOver && game.moves.length < 100) {
        final mover = game.position.sideToMove == Side.white ? white : black;
        game = game.play(mover.chooseMove(game)!);
      }
      expect(game.outcome?.winner, Side.white);
    });

    test(
      'each level beats the one below',
      () {
        expect(_match(AiLevel.medium, AiLevel.easy, games: 10), greaterThan(6));
        expect(_match(AiLevel.hard, AiLevel.medium, games: 10), greaterThan(6));
        expect(
          _match(AiLevel.expert, AiLevel.hard, games: 6),
          greaterThan(3.5),
        );
      },
      timeout: const Timeout(Duration(minutes: 4)),
    );
  });
}
