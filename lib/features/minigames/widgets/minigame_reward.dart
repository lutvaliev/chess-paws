import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The reward of a finished mini-game level: stars, new rewards if there are
/// any, and the two buttons.
class MinigameReward extends StatelessWidget {
  const MinigameReward({
    required this.stars,
    required this.mode,
    required this.onHub,
    required this.onReplay,
    required this.onRepeat,
    this.news = const [],
    super.key,
  });

  final int stars;
  final AgeMode mode;
  final VoidCallback onHub;

  /// `null`: the house is the only button.
  final VoidCallback? onReplay;
  final VoidCallback onRepeat;
  final List<RewardCard> news;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final onReplay = this.onReplay;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const UhuView(size: 96),
        const SizedBox(height: 16),
        Semantics(
          label: l10n.lessonStars(stars),
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: StarSlot(size: 36, earned: i < stars),
                ),
            ],
          ),
        ),
        if (!toddler) ...[
          const SizedBox(height: 12),
          Text(
            l10n.minigameComplete,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ForestPalette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (news.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: RewardStrip(
              cards: news,
              cardSize: toddler ? 96 : 88,
            ),
          ),
      ],
    );
    return Column(
      children: [
        BoardTopBar(
          ageMode: mode,
          showHome: false,
          onHome: onHub,
          onRepeat: onRepeat,
        ),
        Expanded(
          child: Center(child: SingleChildScrollView(child: content)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundAction(
                icon: Icons.home_rounded,
                label: l10n.minigameBackToGames,
                onTap: onHub,
                size: onReplay == null ? (toddler ? 96 : 72) : 64,
              ),
              if (onReplay != null) ...[
                const SizedBox(width: 20),
                _RoundAction(
                  icon: Icons.replay_rounded,
                  label: l10n.lessonReplay,
                  onTap: onReplay,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 64,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: ForestPalette.playGreen,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: ForestPalette.bubble, size: size / 2),
          ),
        ),
      ),
    );
  }
}
