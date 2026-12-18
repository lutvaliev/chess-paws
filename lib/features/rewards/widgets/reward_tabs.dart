import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RewardsTab { album, wardrobe }

/// Album and wardrobe, side by side in the top bar.
class RewardTabs extends ConsumerWidget {
  const RewardTabs({
    required this.mode,
    required this.chosen,
    required this.albumNew,
    required this.wardrobeNew,
    required this.onChosen,
    super.key,
  });

  final AgeMode mode;
  final RewardsTab chosen;
  final bool albumNew;
  final bool wardrobeNew;

  /// The other tab was tapped.
  final ValueChanged<RewardsTab> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final size = toddler ? const Size.square(64) : const Size(56, 48);
    Widget tab(
      RewardsTab tab,
      String label,
      Widget glyph, {
      required bool fresh,
    }) {
      final selected = tab == chosen;
      void tap() {
        if (selected) return;
        ref.read(sfxServiceProvider).play(Sfx.uiTap);
        ref.read(hapticsServiceProvider).play(Haptic.light);
        onChosen(tab);
      }

      return Semantics(
        key: ValueKey('tab-${tab.name}'),
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: tap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: SizedBox.fromSize(
            size: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: selected ? ForestPalette.gold : ForestPalette.sage,
                      borderRadius: BorderRadius.circular(16),
                      border: selected
                          ? Border.all(color: ForestPalette.goldEdge, width: 2)
                          : null,
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: selected ? 6 : 0),
                      child: Center(child: glyph),
                    ),
                  ),
                ),
                // Color is not the only sign of the chosen tab.
                if (selected)
                  Positioned(
                    bottom: 4,
                    left: (size.width - 24) / 2,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: ForestPalette.ink,
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                      child: SizedBox(width: 24, height: 4),
                    ),
                  ),
                if (fresh)
                  const Positioned(right: -4, top: -2, child: NewStar()),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tab(
          RewardsTab.album,
          l10n.albumTab,
          AlbumGlyph(width: toddler ? 40 : 32),
          fresh: albumNew,
        ),
        const SizedBox(width: 8),
        tab(
          RewardsTab.wardrobe,
          l10n.wardrobeTab,
          WardrobeGlyph(size: toddler ? 36 : 28),
          fresh: wardrobeNew,
        ),
      ],
    );
  }
}
