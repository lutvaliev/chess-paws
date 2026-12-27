import 'package:chess_paws/core/board/piece_set.dart';
import 'package:flutter/widgets.dart';

export 'package:chess_paws/core/board/piece_set.dart';

/// Sets how the pieces of every `ChessBoard` below it look and are called
/// by a screen reader. Without a scope they are animals.
class PieceSetScope extends InheritedWidget {
  const PieceSetScope({required this.pieces, required super.child, super.key});

  final PieceSet pieces;

  static PieceSet of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PieceSetScope>()?.pieces ??
      PieceSet.animals;

  @override
  bool updateShouldNotify(PieceSetScope oldWidget) =>
      oldWidget.pieces != pieces;
}
