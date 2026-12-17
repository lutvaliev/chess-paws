import 'dart:math' as math;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Lesson intro (lesson.md §4): the hero on a stone disc and the big Play
/// button once it may be shown.
class IntroView extends StatelessWidget {
  const IntroView({
    required this.chapterId,
    required this.mode,
    required this.playVisible,
    required this.playKick,
    required this.onPlay,
    required this.tablet,
    super.key,
  });

  final String chapterId;
  final AgeMode mode;
  final bool playVisible;
  final int playKick;
  final VoidCallback onPlay;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final play = mode == AgeMode.toddler ? 96.0 : 72.0;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final hero = math
            .min(tablet ? 220.0 : 160.0, c.maxHeight - play - 48)
            .clamp(48.0, 220.0);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChapterEmblem(
                key: const ValueKey('lesson-hero'),
                chapterId: chapterId,
                size: hero,
              ),
              const SizedBox(height: 16),
              SizedBox.square(
                dimension: play + 20,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: reduced ? 150 : 300),
                    transitionBuilder: (child, a) => reduced
                        ? FadeTransition(opacity: a, child: child)
                        : ScaleTransition(
                            scale: CurvedAnimation(
                              parent: a,
                              curve: Curves.easeOutBack,
                            ),
                            child: child,
                          ),
                    child: playVisible
                        ? IdleBounce(
                            key: const ValueKey('play'),
                            kick: playKick,
                            child: RoundButton(
                              key: const ValueKey('lesson-play'),
                              diameter: play,
                              label: l10n.lessonPlay,
                              fill: ForestPalette.playGreen,
                              sound: null,
                              onPressed: onPlay,
                              child: const PlayTriangle(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
