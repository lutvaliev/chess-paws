import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_theme_scope.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/widgets/piece_visual.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// All six Sun animals in the chosen costume on the chosen board. Not
/// playable: an animal only hops when it is tapped.
class WardrobePreview extends StatelessWidget {
  const WardrobePreview({
    required this.costumeId,
    required this.themeId,
    required this.square,
    required this.label,
    required this.hops,
    super.key,
  });

  final String? costumeId;
  final String themeId;
  final double square;

  /// Read out whenever it changes.
  final String label;

  /// Every new value lets all animals hop, one after another.
  final int hops;

  static const double frame = 8;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    liveRegion: true,
    label: label,
    excludeSemantics: true,
    child: BoardThemeScope(
      themeId: themeId,
      blend: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 150 : 250,
      ),
      child: CostumeScope(
        costumeId: costumeId,
        child: _Animals(square: square, hops: hops, costumeId: costumeId),
      ),
    ),
  );
}

class _Animals extends ConsumerStatefulWidget {
  const _Animals({
    required this.square,
    required this.hops,
    required this.costumeId,
  });

  final double square;
  final int hops;
  final String? costumeId;

  @override
  ConsumerState<_Animals> createState() => _AnimalsState();
}

class _AnimalsState extends ConsumerState<_Animals>
    with SingleTickerProviderStateMixin {
  static const List<Piece> _pieces = [
    Piece.whiteKing,
    Piece.whiteQueen,
    Piece.whiteKnight,
    Piece.whiteBishop,
    Piece.whiteRook,
    Piece.whitePawn,
  ];
  static const _fade = 150;
  static const _hop = 180;
  static const int _total = _fade + 5 * 40 + _hop;

  late final AnimationController _all = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );
  final Map<int, EffectRequest> _effects = {};
  var _token = 0;

  @override
  void didUpdateWidget(_Animals old) {
    super.didUpdateWidget(old);
    if (old.hops != widget.hops && !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_all.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _all.dispose();
    super.dispose();
  }

  void _tap(int i) {
    ref.read(sfxServiceProvider).play(Sfx.select);
    ref.read(hapticsServiceProvider).play(Haptic.selection);
    final reduced = MediaQuery.disableAnimationsOf(context);
    setState(
      // With reduced motion "wobble" is one flash of the outline.
      () => _effects[i] = EffectRequest(
        reduced ? PieceEffect.wobble : PieceEffect.hop,
        ++_token,
      ),
    );
  }

  double _lift(int i) {
    final t = (_all.value * _total - _fade - i * 40) / _hop;
    return t <= 0 || t >= 1 ? 0 : 0.06 * math.sin(math.pi * t);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChessPawsColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final s = widget.square;
    return Container(
      padding: const EdgeInsets.all(WardrobePreview.frame),
      decoration: BoxDecoration(
        color: colors.boardFrame,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var row = 0; row < 2; row++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = row * 3; i < row * 3 + 3; i++)
                    GestureDetector(
                      key: ValueKey('preview-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _tap(i),
                      child: ColoredBox(
                        color: (i % 3 + row).isEven
                            ? colors.lightSquare
                            : colors.darkSquare,
                        child: AnimatedBuilder(
                          animation: _all,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(0, -_lift(i) * s),
                            child: child,
                          ),
                          // Inner room for crowns, hats and hops.
                          child: SizedBox.square(
                            dimension: s,
                            child: Align(
                              alignment: const Alignment(0, 0.3),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: _fade),
                                child: CostumeScope(
                                  // The old costume fades out as it was.
                                  key: ValueKey(widget.costumeId),
                                  costumeId: widget.costumeId,
                                  child: PieceVisual(
                                    piece: _pieces[i],
                                    squareSize: s * 0.82,
                                    reduceMotion: reduced,
                                    effect: _effects[i],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
