import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Compact reward strip for a finished mini-game level.
class MinigameReward extends StatelessWidget {
  const MinigameReward({
    required this.stars,
    required this.mode,
    required this.onHub,
    required this.onReplay,
    super.key,
  });

  final int stars;
  final AgeMode mode;
  final VoidCallback onHub;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        const Spacer(),
        const UhuView(size: 96),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: StarSlot(size: 36, earned: i < stars),
              ),
          ],
        ),
        if (mode != AgeMode.toddler) ...[
          const SizedBox(height: 12),
          Text(
            l10n.minigameComplete,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ForestPalette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundAction(
                icon: Icons.home_rounded,
                label: l10n.minigameBackToGames,
                onTap: onHub,
              ),
              const SizedBox(width: 20),
              _RoundAction(
                icon: Icons.replay_rounded,
                label: l10n.lessonReplay,
                onTap: onReplay,
              ),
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
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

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
            width: 64,
            height: 64,
            child: Icon(icon, color: ForestPalette.bubble, size: 32),
          ),
        ),
      ),
    );
  }
}
