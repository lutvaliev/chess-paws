import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';

/// Localized team name.
String teamName(AppLocalizations l10n, Side side) =>
    side == Side.white ? l10n.teamSun : l10n.teamMoon;

/// Localized animal name.
String animalName(AppLocalizations l10n, PieceType type) => switch (type) {
  PieceType.king => l10n.pieceLion,
  PieceType.queen => l10n.pieceFox,
  PieceType.rook => l10n.pieceBeaver,
  PieceType.bishop => l10n.pieceElephant,
  PieceType.knight => l10n.piecePony,
  PieceType.pawn => l10n.pieceBunny,
};

/// Localized name of a piece in [pieces]: "Beaver" or "rook".
String pieceName(AppLocalizations l10n, PieceType type, PieceSet pieces) =>
    pieces == PieceSet.animals
    ? animalName(l10n, type)
    : switch (type) {
        PieceType.king => l10n.pieceKing,
        PieceType.queen => l10n.pieceQueen,
        PieceType.rook => l10n.pieceRook,
        PieceType.bishop => l10n.pieceBishop,
        PieceType.knight => l10n.pieceKnight,
        PieceType.pawn => l10n.piecePawn,
      };

/// What a screen reader says about one square (§9).
@immutable
class SquareSemantics {
  const SquareSemantics({
    required this.label,
    required this.hint,
    this.tapHint,
  });

  /// Coordinate + content, e.g. "e4, Sun Fox". Coordinates are always
  /// included, also in toddler mode.
  final String label;

  /// States joined with ", " (selected, can move here, ...); may be empty.
  final String hint;

  /// Name of the double-tap action, or `null` if a tap does nothing useful.
  final String? tapHint;
}

/// Builds the semantics of [square]. Pure: unit-tested.
SquareSemantics describeSquare({
  required AppLocalizations l10n,
  required Square square,
  required Piece? piece,
  required bool selected,
  required bool isTarget,
  required bool isCapture,
  required bool glowing,
  required bool inCheck,
  required bool lastMove,
  required bool movable,
  bool tapMode = false,
  PieceSet pieces = PieceSet.animals,
  List<String> extras = const [],
}) {
  final label = piece == null
      ? l10n.boardSquareEmpty(square.name)
      : l10n.boardSquareOccupied(
          square.name,
          teamId(piece.side),
          pieceId(piece.type, pieces),
        );
  final hints = [
    if (selected) l10n.boardHintSelected,
    if (isTarget) isCapture ? l10n.boardHintCanCapture : l10n.boardHintCanMove,
    if (glowing) l10n.boardHintTryHere,
    if (inCheck) l10n.boardHintInCheck,
    if (lastMove) l10n.boardHintLastMove,
    ...extras,
  ];
  final tapHint = tapMode
      ? l10n.boardActionSelect
      : isTarget
      ? l10n.boardActionMoveHere
      : (movable && !selected ? l10n.boardActionSelect : null);
  return SquareSemantics(
    label: label,
    hint: hints.join(', '),
    tapHint: tapHint,
  );
}

/// Live-region announcement after [info] was played, resulting in [after].
String announceMove(
  AppLocalizations l10n,
  MoveInfo info,
  Position after, {
  PieceSet pieces = PieceSet.animals,
}) {
  String id(PieceType type) => pieceId(type, pieces);
  final team = teamId(info.piece.side);
  final String main;
  if (info.isCastling) {
    main = l10n.boardAnnounceCastle(team);
  } else if (info.isPromotion) {
    main = l10n.boardAnnouncePromote(id(info.move.promotion!));
  } else if (info.isCapture) {
    main = l10n.boardAnnounceCapture(
      team,
      id(info.piece.type),
      id(info.capturedPiece!.type),
      info.move.to.name,
    );
  } else {
    main = l10n.boardAnnounceMove(
      team,
      id(info.piece.type),
      info.move.to.name,
    );
  }
  if (info.givesCheck) {
    final checked = teamId(info.piece.side.opposite);
    return '$main. ${l10n.boardAnnounceCheck(checked, id(PieceType.king))}';
  }
  return main;
}

/// What a screen reader says about the [kinds] on a square, or `null` when
/// they mean nothing to it (`ChessBoard.decorationLabels`).
String? decorationLabel(AppLocalizations l10n, List<DecorationKind> kinds) {
  final words = [
    for (final k in kinds)
      switch (k) {
        DecorationKind.carrot => l10n.lessonDecorCarrot,
        DecorationKind.flag => l10n.lessonDecorFlag,
        DecorationKind.pawprint => l10n.lessonDecorFound,
        DecorationKind.highlight => null,
      },
  ].nonNulls;
  return words.isEmpty ? null : words.join(', ');
}
