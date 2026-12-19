import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/core/widgets/opponent_face.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/core/widgets/uhu_voice_builder.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_place.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uhu above the album or the wardrobe; he stays in view. 6–10: the title,
/// or what he says in a bubble. 3–5: a picture when he cannot be heard.
class RewardsUhuRow extends ConsumerWidget {
  const RewardsUhuRow({
    required this.mode,
    required this.title,
    required this.hint,
    required this.picture,
    required this.onRepeat,
    this.note,
    super.key,
  });

  final AgeMode mode;
  final String title;

  /// The hidden reward tapped last.
  final Reward? hint;

  /// 3–5: stands for the welcome line.
  final Widget picture;
  final VoidCallback onRepeat;

  /// Voice key of a text to show instead of the title.
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toddler = mode == AgeMode.toddler;
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    final nickname = ref.watch(currentSettingsProvider).nickname;
    final size = toddler ? 72.0 : 56.0;
    final height = toddler
        ? size + 8
        : UhuBubble.heightFor(context, 3).clamp(size, 130.0);
    final hint = this.hint;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: UhuVoiceBuilder(
        builder: (context, {required speaking, required line}) {
          final silent = line != null && !line.audible;
          final text = toddler
              ? null
              : hint != null
              ? lines?.text(hint.hintVoiceKey, lang)
              : speaking && silent
              ? line.text
              : note == null
              ? null
              : lines?.text(note!, lang);
          final picture = toddler
              ? _silentPicture(hint, line, welcome: this.picture, mode: mode)
              : null;
          return SizedBox(
            height: height,
            child: Row(
              children: [
                UhuView(
                  size: size,
                  speaking: speaking,
                  label: AppLocalizations.of(context).repeatButtonLabel,
                  onTap: onRepeat,
                ),
                const SizedBox(width: 8),
                if (text != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        liveRegion: true,
                        label: text,
                        child: UhuBubble(text: text, maxHeight: height),
                      ),
                    ),
                  )
                else if (picture != null)
                  UhuBubble(maxHeight: size, picture: picture)
                else if (!toddler)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textScaler: UhuBubble.scalerOf(context),
                            style: const TextStyle(
                              fontSize: 24,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: ForestPalette.ink,
                            ),
                          ),
                        ),
                        // Alone, because names cannot be inflected.
                        if (nickname != null)
                          Text(
                            nickname,
                            key: const ValueKey('rewards-nickname'),
                            maxLines: 1,
                            textScaler: UhuBubble.scalerOf(context),
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: ForestPalette.inkSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 3–5: what stands for [line] when it cannot be heard; `null` = nothing.
/// A hint stays until the next tap.
Widget? _silentPicture(
  Reward? hint,
  VoiceLine? line, {
  required Widget welcome,
  required AgeMode mode,
}) {
  if (line == null || line.audible) return null;
  return hint == null ? welcome : _RulePicture(rule: hint.rule, mode: mode);
}

/// How a reward is found, without words: the place and a play triangle, a
/// star, or the golden leaf.
class _RulePicture extends ConsumerWidget {
  const _RulePicture({required this.rule, required this.mode});

  final RewardRule rule;
  final AgeMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const size = 48.0;
    final place = rewardPlace(
      rule,
      mode: mode,
      chapters: ref.watch(contentCatalogProvider).value?.chapters,
      games: ref.watch(minigameContentProvider).value?.catalog,
    );
    final where = switch (place) {
      ChapterPlace(:final chapter) => ChapterEmblem(
        chapterId: chapter.id,
        size: size,
      ),
      GamePlace(:final game) => GamePicture(gameId: game.id, size: size),
      OpponentPlace(:final opponentId) => OpponentFace(
        id: opponentId,
        size: size,
      ),
      DailyPlace() => const QuestLeaf(size: size),
      StarsPlace() || null => const StarSlot(size: size, earned: true),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        where,
        if (place is ChapterPlace ||
            place is GamePlace ||
            place is OpponentPlace)
          const Icon(
            Icons.play_arrow_rounded,
            size: 44,
            color: ForestPalette.playGreen,
          ),
      ],
    );
  }
}
