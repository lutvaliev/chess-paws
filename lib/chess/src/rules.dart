// All classes here are deeply immutable (final fields only); the lint cannot
// see that without package:meta, which lib/chess does not depend on.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:chess_paws/chess/src/types.dart';

/// Optional rules that can be switched per game or lesson (D-004).
///
/// Castling and en passant only ever happen on the standard 8×8 board; on
/// other sizes those flags have no effect.
final class RuleSet {
  /// Creates a rule set.
  const RuleSet({
    this.allowCastling = true,
    this.allowEnPassant = true,
    this.allowPawnDoubleStep = true,
  });

  /// Default rules for [size]: everything on for 8×8, everything off for
  /// small boards.
  factory RuleSet.defaultFor(BoardSize size) =>
      size.isStandard ? standard : small;

  /// Standard chess rules.
  static const RuleSet standard = RuleSet();

  /// Default for small boards: no castling, no en passant, no double step.
  static const RuleSet small = RuleSet(
    allowCastling: false,
    allowEnPassant: false,
    allowPawnDoubleStep: false,
  );

  /// Whether castling is allowed (8×8 only).
  final bool allowCastling;

  /// Whether en passant captures are allowed (8×8 only).
  final bool allowEnPassant;

  /// Whether a pawn on its starting rank (second rank from its side) may
  /// advance two squares. Never allowed if it would land on the last rank.
  final bool allowPawnDoubleStep;

  /// Returns a copy with the given fields replaced.
  RuleSet copyWith({
    bool? allowCastling,
    bool? allowEnPassant,
    bool? allowPawnDoubleStep,
  }) => RuleSet(
    allowCastling: allowCastling ?? this.allowCastling,
    allowEnPassant: allowEnPassant ?? this.allowEnPassant,
    allowPawnDoubleStep: allowPawnDoubleStep ?? this.allowPawnDoubleStep,
  );

  @override
  bool operator ==(Object other) =>
      other is RuleSet &&
      other.allowCastling == allowCastling &&
      other.allowEnPassant == allowEnPassant &&
      other.allowPawnDoubleStep == allowPawnDoubleStep;

  @override
  int get hashCode => Object.hash(
    allowCastling,
    allowEnPassant,
    allowPawnDoubleStep,
  );

  @override
  String toString() =>
      'RuleSet(castling: $allowCastling, enPassant: $allowEnPassant, '
      'doubleStep: $allowPawnDoubleStep)';
}

/// Which castling moves are still available (8×8 only).
final class CastlingRights {
  /// Creates castling rights.
  const CastlingRights({
    this.whiteKingSide = false,
    this.whiteQueenSide = false,
    this.blackKingSide = false,
    this.blackQueenSide = false,
  });

  /// No castling rights.
  static const CastlingRights none = CastlingRights();

  /// All four castling rights.
  static const CastlingRights all = CastlingRights(
    whiteKingSide: true,
    whiteQueenSide: true,
    blackKingSide: true,
    blackQueenSide: true,
  );

  /// White may castle king side (`K`).
  final bool whiteKingSide;

  /// White may castle queen side (`Q`).
  final bool whiteQueenSide;

  /// Black may castle king side (`k`).
  final bool blackKingSide;

  /// Black may castle queen side (`q`).
  final bool blackQueenSide;

  /// FEN castling field (`KQkq`, `-`, ...).
  String get fen {
    final s =
        '${whiteKingSide ? 'K' : ''}${whiteQueenSide ? 'Q' : ''}'
        '${blackKingSide ? 'k' : ''}${blackQueenSide ? 'q' : ''}';
    return s.isEmpty ? '-' : s;
  }

  @override
  bool operator ==(Object other) =>
      other is CastlingRights &&
      other.whiteKingSide == whiteKingSide &&
      other.whiteQueenSide == whiteQueenSide &&
      other.blackKingSide == blackKingSide &&
      other.blackQueenSide == blackQueenSide;

  @override
  int get hashCode =>
      Object.hash(whiteKingSide, whiteQueenSide, blackKingSide, blackQueenSide);

  @override
  String toString() => 'CastlingRights($fen)';
}
