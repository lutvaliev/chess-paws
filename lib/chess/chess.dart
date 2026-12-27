/// Pure-Dart chess core of Chess Paws (no Flutter imports).
///
/// * `Position` — immutable position on a board of 3–8 files × 3–8 ranks;
///   legal move generation, check/mate/stalemate, FEN.
/// * `Move` — `from`/`to`/`promotion`, UCI round-trip (`e2e4`, `e7e8q`;
///   castling is the king move `e1g1`).
/// * `Game` — immutable start position + move history: undo, threefold
///   repetition, fifty-move rule, `GameOutcome`, UCI export/rebuild.
/// * `RuleSet` — castling / en passant / pawn double step switches (D-004).
/// * `ComputerPlayer` / `AiLevel` — the computer opponent and hints, built
///   on `MoveSearch` (alpha-beta, node-limited, deterministic).
/// * `ForcedMate` — exact "mate within n moves" checks on a `Position`, for
///   puzzles.
/// * `MoveInfo` — what a move does (`Position.describe`), for the board UI.
///
/// One-sided lessons and mini-games use `Position.playKeepingTurn` (the same
/// side keeps moving) and judge their goals on the `Position`; `Game` is for
/// two-sided games only. Kings are never captured: no generated move ends
/// on a king's square.
///
/// Perft helpers live in `src/position.dart` (`perft`, `perftDivide`) and
/// are deliberately not exported here.
///
/// ## Kings are optional (D-004)
///
/// A side may have zero or one king. A side without a king is never in
/// check and all its pseudo-legal moves are legal; it can never be mated.
///
/// ## FEN format
///
/// Standard FEN: `placement side castling ep halfmove fullmove`, e.g.
/// `rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1`. The two clock
/// fields may be omitted together (4 fields); they default to `0 1`. Clocks
/// are plain decimal digits, at most `Position.maxClockValue` (1,000,000);
/// clocks reached by playing saturate at that value.
///
/// The same syntax describes small boards. The board size is inferred from
/// the placement: the number of `/`-separated rows is the number of ranks
/// (first row = highest rank) and every row must expand to the same width,
/// the number of files. Both must be within 3–8. Digits are 1–8 and must not
/// be adjacent (`11` is rejected). On any board other than 8×8 the castling
/// and en-passant fields must be `-`. Example, a lone rook on a 4×4 board
/// with no kings: `4/4/1R2/4 w - - 0 1`.
///
/// Validation (throws `FenException`, never crashes): at most one king per
/// side; no pawn on its promotion rank (on 8×8 also not on its first rank);
/// castling rights require king and rook on their original squares; the
/// en-passant square must match a pawn that just double-stepped; the side
/// not to move must not be in check.
///
/// On output the en-passant square is written after every double step on
/// 8×8 (when en passant is enabled), whether or not a capture is possible.
library;

export 'src/ai.dart';
export 'src/exceptions.dart';
export 'src/game.dart';
export 'src/move.dart';
export 'src/position.dart' hide perft, perftDivide;
export 'src/rules.dart';
export 'src/types.dart';
