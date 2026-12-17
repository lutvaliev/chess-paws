import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/piece_identity.dart';
import 'package:flutter_test/flutter_test.dart';

Square sq(String name) => Square.parse(name);

void main() {
  (PieceIdentityTracker, PieceDiff) play(Position p, String uci) {
    final tracker = PieceIdentityTracker(p);
    final move = Move.fromUci(uci);
    final diff = tracker.update(p.play(move), info: p.describe(move));
    return (tracker, diff);
  }

  test('the mover keeps its id', () {
    final p = Position.initial();
    final id = PieceIdentityTracker(p).at(sq('g1'))!.id;
    final tracker = PieceIdentityTracker(p);
    final before = tracker.at(sq('g1'))!.id;
    final move = Move.fromUci('g1f3');
    final diff = tracker.update(p.play(move), info: p.describe(move));
    expect(tracker.at(sq('f3'))!.id, before);
    expect(diff.moverId, before);
    expect(diff.removed, isEmpty);
    expect(id, isNonNegative);
  });

  test('a capture removes the captured piece', () {
    final p = Position.fromFen('4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1');
    final (_, diff) = play(p, 'e4d5');
    expect(diff.removed.single.square, sq('d5'));
    expect(diff.removed.single.piece, Piece.blackPawn);
  });

  test('en passant removes the pawn from its own square', () {
    final p = Position.fromFen(
      'rnbqkbnr/ppp1p1pp/8/3pPp2/8/8/PPPP1PPP/RNBQKBNR w KQkq f6 0 3',
    );
    final (_, diff) = play(p, 'e5f6');
    expect(diff.removed.single.square, sq('f5'));
  });

  test('castling keeps king and rook ids', () {
    final p = Position.fromFen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
    final tracker = PieceIdentityTracker(p);
    final king = tracker.at(sq('e1'))!.id;
    final rook = tracker.at(sq('h1'))!.id;
    final move = Move.fromUci('e1g1');
    final diff = tracker.update(p.play(move), info: p.describe(move));
    expect(diff.moverId, king);
    expect(diff.rookId, rook);
    expect(tracker.at(sq('f1'))!.id, rook);
  });

  test('a promoted pawn keeps its id and becomes the new piece', () {
    final p = Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1');
    final tracker = PieceIdentityTracker(p);
    final pawn = tracker.at(sq('a7'))!.id;
    final move = Move.fromUci('a7a8q');
    final diff = tracker.update(p.play(move), info: p.describe(move));
    expect(diff.moverId, pawn);
    expect(tracker.at(sq('a8'))!.piece, Piece.whiteQueen);
  });

  test('a jump without a move keeps only unchanged pieces', () {
    final p = Position.initial();
    final tracker = PieceIdentityTracker(p);
    final rook = tracker.at(sq('a1'))!.id;
    final knight = tracker.at(sq('g1'))!.id;
    final diff = tracker.update(p.playUci('g1f3'));
    expect(tracker.at(sq('a1'))!.id, rook);
    expect(tracker.at(sq('f3'))!.id, isNot(knight));
    expect(diff.moverId, isNull);
    expect(diff.removed.single.id, knight);
  });
}
