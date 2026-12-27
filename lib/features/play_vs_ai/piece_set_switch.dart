import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Animals or real chess pieces (D-036): the Pony and the knight side by
/// side, the one in use on a light plate. A tap anywhere takes the other.
class PieceSetSwitch extends StatelessWidget {
  const PieceSetSwitch({
    required this.pieces,
    required this.onChanged,
    super.key,
  });

  final PieceSet pieces;
  final ValueChanged<PieceSet> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void change() => onChanged(pieces.other);
    return Semantics(
      button: true,
      label: pieces == PieceSet.animals
          ? l10n.playShowClassic
          : l10n.playShowAnimals,
      excludeSemantics: true,
      onTap: change,
      child: Material(
        color: ForestPalette.sage,
        shape: const StadiumBorder(
          side: BorderSide(color: ForestPalette.cardEdge, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: change,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final set in PieceSet.values)
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    width: 48,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: set == pieces
                          ? ForestPalette.cream
                          : ForestPalette.cream.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Opacity(
                      opacity: set == pieces ? 1 : 0.55,
                      child: AnimalPiece(
                        piece: Piece.whiteKnight,
                        size: 34,
                        pieces: set,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
