import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The shelf with the map's buttons (docs/ux/rewards.md §2): Continue, Album
/// and Daily on the left, Games and Play on the right. It is opaque and the
/// map ends above it. As low as the touch sizes allow: two rows on phones, one
/// on wide screens.
class MapShelf extends ConsumerWidget {
  const MapShelf({
    required this.mode,
    required this.showPlay,
    required this.animal,
    required this.loading,
    required this.onContinue,
    required this.onDailySleeping,
    required this.onOpen,
    super.key,
  });

  static const double buttonSize = 64;

  final AgeMode mode;

  /// Full games, in both modes (D-031); hidden until the mode is known.
  final bool showPlay;
  final ForestAnimal? animal;

  /// Keeps the place of Continue, so the shelf does not jump.
  final bool loading;

  /// `null` hides Continue.
  final VoidCallback? onContinue;

  /// The quest button was tapped while there is no quest.
  final VoidCallback onDailySleeping;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const radius = BorderRadius.vertical(top: Radius.circular(20));
    final padding = MediaQuery.paddingOf(context);
    // The outer box is the thin line along the top edge.
    return DecoratedBox(
      key: const ValueKey('map-shelf'),
      decoration: const BoxDecoration(
        color: ForestPalette.cardEdge,
        borderRadius: radius,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 1.5),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: ForestPalette.cream,
            borderRadius: radius,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16 + padding.left,
              8,
              16 + padding.right,
              8 + padding.bottom,
            ),
            child: LayoutBuilder(
              builder: (context, c) => _rows(context, ref, c.maxWidth),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rows(BuildContext context, WidgetRef ref, double width) {
    final l10n = AppLocalizations.of(context);
    final hasNew = ref.watch(
      rewardOverviewProvider.select((o) => o.value?.hasNew ?? false),
    );
    final onContinue = this.onContinue;
    final gap = SizedBox(width: width < 324 ? 8 : 12);
    final go = onContinue == null
        ? (loading ? SizedBox(height: ContinueButton.heightFor(mode)) : null)
        : ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SizedBox(
              width: mode == AgeMode.junior ? double.infinity : null,
              child: ContinueButton(
                mode: mode,
                animal: animal,
                onTap: onContinue,
              ),
            ),
          );
    final oneRow = width >= 560;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (go != null && !oneRow) ...[go, const SizedBox(height: 8)],
        Row(
          children: [
            MapButton(
              key: const ValueKey('map-album'),
              size: buttonSize,
              label: hasNew ? l10n.mapAlbumNew : l10n.mapAlbum,
              onTap: () => onOpen(AppRoutes.album),
              mark: hasNew ? const NewStar() : null,
              markAlignment: Alignment.topRight,
              child: const AlbumGlyph(),
            ),
            gap,
            DailyButton(
              size: buttonSize,
              onOpen: () => onOpen(AppRoutes.daily),
              onSleeping: onDailySleeping,
            ),
            gap,
            Expanded(
              child: oneRow && go != null
                  ? Center(child: go)
                  : const SizedBox.shrink(),
            ),
            gap,
            MapButton(
              size: buttonSize,
              label: l10n.minigamesOpen,
              onTap: () => onOpen(AppRoutes.minigames),
              child: const Icon(
                Icons.sports_esports_rounded,
                size: 36,
                color: ForestPalette.bubble,
              ),
            ),
            if (showPlay) ...[
              gap,
              MapButton(
                size: buttonSize,
                label: l10n.playOpen,
                onTap: () => onOpen(AppRoutes.play),
                child: const AnimalPiece(piece: Piece.whiteKing),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// One clear "go on" action with the child's own animal in its costume; no
/// words in the 3–5 mode.
class ContinueButton extends ConsumerWidget {
  const ContinueButton({
    required this.mode,
    required this.animal,
    required this.onTap,
    super.key,
  });

  final AgeMode mode;
  final ForestAnimal? animal;
  final VoidCallback onTap;

  static double heightFor(AgeMode mode) => mode == AgeMode.toddler ? 64 : 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context).mapContinue;
    final animal = this.animal;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        key: const ValueKey('map-continue'),
        color: ForestPalette.gold,
        elevation: 2,
        shape: const StadiumBorder(
          side: BorderSide(color: ForestPalette.goldEdge, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: heightFor(mode),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              // Only very large text has to shrink: 6-10 mode has a full row.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (animal != null)
                      AnimalPiece(
                        piece: animal.piece,
                        costume: Costume.byId(
                          ref.watch(wornCostumeProvider)?.id,
                        ),
                      ),
                    if (mode == AgeMode.junior)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          text,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: ForestPalette.ink,
                          ),
                        ),
                      ),
                    const Icon(
                      Icons.play_arrow_rounded,
                      size: 40,
                      color: ForestPalette.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round map button. Icon only, so 3–5 mode stays free of text; the label
/// is for screen readers.
class MapButton extends StatelessWidget {
  const MapButton({
    required this.size,
    required this.label,
    required this.onTap,
    required this.child,
    this.fill = ForestPalette.playGreen,
    this.edge,
    this.mark,
    this.markAlignment = Alignment.bottomRight,
    super.key,
  });

  final double size;
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final Color fill;
  final Color? edge;

  /// A small picture on the rim.
  final Widget? mark;
  final Alignment markAlignment;

  @override
  Widget build(BuildContext context) {
    final edge = this.edge;
    final mark = this.mark;
    return Semantics(
      button: true,
      label: label,
      child: Stack(
        children: [
          Material(
            color: fill,
            elevation: 2,
            shape: CircleBorder(
              side: edge == null
                  ? BorderSide.none
                  : BorderSide(color: edge, width: 2),
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: size,
                child: Center(child: child),
              ),
            ),
          ),
          if (mark != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(alignment: markAlignment, child: mark),
              ),
            ),
        ],
      ),
    );
  }
}

/// Today's quest (docs/ux/rewards.md §2.3).
class DailyButton extends ConsumerStatefulWidget {
  const DailyButton({
    required this.size,
    required this.onOpen,
    required this.onSleeping,
    super.key,
  });

  final double size;
  final VoidCallback onOpen;
  final VoidCallback onSleeping;

  @override
  ConsumerState<DailyButton> createState() => _DailyButtonState();
}

class _DailyButtonState extends ConsumerState<DailyButton>
    with TickerProviderStateMixin {
  // One sway, 1 s after the button appears; never again.
  late final AnimationController _sway;
  late final AnimationController _tilt;
  var _swayed = false;

  @override
  void initState() {
    super.initState();
    _sway = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _tilt = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
  }

  @override
  void dispose() {
    _sway.dispose();
    _tilt.dispose();
    super.dispose();
  }

  void _startSway() {
    if (_swayed) return;
    _swayed = true;
    if (!MediaQuery.disableAnimationsOf(context)) unawaited(_sway.forward());
  }

  double get _angle {
    final sway = ((_sway.value * 1600 - 1000) / 600).clamp(0.0, 1.0);
    return (8 * math.sin(sway * 2 * math.pi) +
            3 * math.sin(_tilt.value * 2 * math.pi)) *
        math.pi /
        180;
  }

  Widget _moving(Widget child) => AnimatedBuilder(
    animation: Listenable.merge([_sway, _tilt]),
    builder: (context, child) => Transform.rotate(angle: _angle, child: child),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quest = ref.watch(dailyQuestProvider);
    const key = ValueKey('map-daily');
    if (!quest.hasValue && !quest.hasError) {
      return SizedBox.square(dimension: widget.size);
    }
    switch (quest.value) {
      case null:
        return MapButton(
          key: key,
          size: widget.size,
          label: l10n.mapDailySleeping,
          fill: ForestPalette.sleepingStone,
          onTap: () {
            if (!MediaQuery.disableAnimationsOf(context)) {
              unawaited(_tilt.forward(from: 0));
            }
            widget.onSleeping();
          },
          mark: const CustomPaint(
            size: Size.square(24),
            painter: ZzzPainter(),
          ),
          markAlignment: Alignment.topRight,
          child: _moving(
            const ColorFiltered(
              colorFilter: ColorFilter.mode(kUndiscoveredInk, BlendMode.srcIn),
              child: QuestLeaf(size: 48),
            ),
          ),
        );
      case DailyQuest(isCompleted: true):
        return MapButton(
          key: key,
          size: widget.size,
          label: l10n.mapDailyDone,
          fill: ForestPalette.sage,
          edge: ForestPalette.cardEdge,
          onTap: widget.onOpen,
          mark: const CheckDisc(),
          child: const QuestLeaf(size: 48),
        );
      case DailyQuest():
        _startSway();
        return MapButton(
          key: key,
          size: widget.size,
          label: l10n.mapDaily,
          fill: ForestPalette.gold,
          edge: ForestPalette.goldEdge,
          onTap: widget.onOpen,
          child: _moving(const QuestLeaf(size: 48)),
        );
    }
  }
}
