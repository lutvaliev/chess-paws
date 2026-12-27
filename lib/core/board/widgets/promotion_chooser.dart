import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/piece_set_scope.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Junior-mode promotion chooser (§5.4): dimmed scrim, a rounded card with
/// 4 big portraits in one row (Fox, Beaver, Elephant, Pony, or the classic
/// pieces of a `PieceSetScope`). No
/// text, nothing pre-selected. One tap chooses; tapping the scrim cancels.
class PromotionChooser extends StatelessWidget {
  const PromotionChooser({
    required this.side,
    required this.onChoose,
    required this.onCancel,
    super.key,
  });

  final Side side;
  final ValueChanged<PieceType> onChoose;
  final VoidCallback onCancel;

  /// Portrait size; ≥ 72 pt by spec.
  static const double portrait = 72;

  /// Below this screen width the card is packed closer to stay on it.
  static const double _roomy = 4 * portrait + 3 * 8 + 2 * 12 + 16;

  static const List<PieceType> _order = [
    PieceType.queen,
    PieceType.rook,
    PieceType.bishop,
    PieceType.knight,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pieces = PieceSetScope.of(context);
    final tight = MediaQuery.sizeOf(context).width < _roomy;
    final inset = tight ? 6.0 : 12.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onCancel,
              child: const ColoredBox(color: Color(0x4D000000)),
            ),
          ),
        ),
        Center(
          child: OverflowBox(
            maxWidth: double.infinity,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: pieces == PieceSet.classic
                  ? l10n.boardPromotionChooserClassic
                  : l10n.boardPromotionChooser,
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                elevation: 6,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(inset, 4, inset, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A visible way back besides the scrim (U2).
                      IconButton(
                        key: const ValueKey('promote-back'),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(48),
                        ),
                        tooltip: l10n.boardPromotionBack,
                        onPressed: onCancel,
                        icon: const Icon(Icons.close_rounded),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, type) in _order.indexed) ...[
                            if (i > 0) SizedBox(width: tight ? 2 : 8),
                            _Portrait(
                              piece: Piece(side, type),
                              label: pieceName(l10n, type, pieces),
                              onTap: () => onChoose(type),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.piece,
    required this.label,
    required this.onTap,
  });

  final Piece piece;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        key: ValueKey('promote-${piece.type.letter}'),
        onTap: onTap,
        radius: PromotionChooser.portrait / 2,
        child: SizedBox.square(
          dimension: PromotionChooser.portrait,
          child: CustomPaint(
            painter: AnimalPiecePainter(
              piece: piece,
              colors: ChessPawsColors.of(context),
              costume: CostumeScope.of(context),
              pieces: PieceSetScope.of(context),
            ),
          ),
        ),
      ),
    );
  }
}
