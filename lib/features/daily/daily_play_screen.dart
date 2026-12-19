import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Builds the play part of a level; the router passes the mini-games' one.
typedef DailyLevelBuilder =
    Widget Function({
      required MinigameLevel level,
      required AgeMode mode,
      required Future<List<String>> Function(int stars) onWon,
      required VoidCallback onHome,
      required Widget Function(
        int stars,
        void Function(VoidCallback navigate) leave,
        VoidCallback repeat, {
        required bool homeOnly,
      })
      reward,
      Key? key,
    });

/// What the reward shows about today's quest. While `saving` it is not known
/// yet whether this is the first win: nothing is claimed.
enum DailyWin { saving, first, replay }

/// `/daily/play`: today's level and its reward (docs/ux/rewards.md §3.2–3.3).
/// A win is stored as a completed day, never as stars.
class DailyPlayScreen extends ConsumerStatefulWidget {
  const DailyPlayScreen({required this.levelBuilder, super.key});

  final DailyLevelBuilder levelBuilder;

  @override
  ConsumerState<DailyPlayScreen> createState() => _DailyPlayScreenState();
}

class _DailyPlayScreenState extends ConsumerState<DailyPlayScreen> {
  // The quest as opened: midnight or a new age mode must not swap it while
  // the child plays.
  DailyQuest? _quest;
  AgeMode? _mode;
  var _run = 0;
  DailyWin _win = DailyWin.saving;

  /// The quest is known to be counted already: any further win is a replay.
  var _counted = false;
  List<Reward> _news = const [];

  Future<List<String>> _won(DailyQuest quest) async {
    final run = _run;
    final repository = ref.read(dailyQuestRepositoryProvider);
    // Stays null if saving fails: the win is celebrated all the same.
    bool? first;
    final news = await ref.read(rewardLedgerProvider).record(() async {
      first = await repository.markCompleted(kDefaultProfileId, quest);
    });
    if (first != null) _counted = true;
    if (mounted && run == _run) {
      setState(() {
        _win = first ?? true ? DailyWin.first : DailyWin.replay;
        _news = news;
      });
    }
    return newRewardLines(news);
  }

  void _replay() {
    // The quest is already closing.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    setState(() {
      _run++;
      _win = _counted ? DailyWin.replay : DailyWin.saving;
      _news = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(storedSettingsProvider).value;
    final mode = _mode ?? settings?.ageMode ?? AgeMode.junior;
    void toMap() => context.go(AppRoutes.map);

    var failed = false;
    if (_quest == null) {
      final today = ref.watch(dailyQuestProvider);
      if (settings != null && today.value != null) {
        _quest = today.value;
        _counted = today.value!.isCompleted;
        if (_counted) _win = DailyWin.replay;
        _mode = settings.ageMode;
      }
      failed = today.hasError || (today.hasValue && today.value == null);
    }
    final quest = _quest;
    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: quest != null
          ? widget.levelBuilder(
              key: ValueKey('daily-run-$_run'),
              level: quest.level,
              mode: mode,
              onWon: (_) => _won(quest),
              onHome: toMap,
              reward: (stars, leave, repeat, {required homeOnly}) =>
                  DailyReward(
                    stars: stars,
                    mode: mode,
                    win: _win,
                    news: rewardCards(_news),
                    homeOnly: homeOnly,
                    onRepeat: repeat,
                    onMap: () => leave(toMap),
                    onReplay: () => leave(_replay),
                    onAlbum: () => leave(() => context.go(AppRoutes.album)),
                  ),
            )
          : SafeArea(
              child: failed
                  ? OopsView(
                      mode: mode,
                      onMap: () {
                        ref.read(voiceServiceProvider).stop();
                        toMap();
                      },
                    )
                  : Column(
                      children: [
                        BoardTopBar(
                          ageMode: mode,
                          onHome: toMap,
                          onRepeat: () {},
                        ),
                        const Expanded(child: WaitingUhu()),
                      ],
                    ),
            ),
    );
  }
}

/// The reward of the daily quest. The buttons work from the first moment.
class DailyReward extends ConsumerWidget {
  const DailyReward({
    required this.stars,
    required this.mode,
    required this.win,
    required this.news,
    required this.onRepeat,
    required this.onMap,
    required this.onReplay,
    required this.onAlbum,
    this.homeOnly = false,
    super.key,
  });

  final int stars;
  final AgeMode mode;
  final DailyWin win;

  /// What this win earned; a sticker comes first.
  final List<RewardCard> news;
  final VoidCallback onRepeat;
  final VoidCallback onMap;
  final VoidCallback onReplay;
  final VoidCallback onAlbum;

  /// The map button alone, because the daily limit is reached.
  final bool homeOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final size = MediaQuery.sizeOf(context);
    final sticker = news.firstOrNull?.kind == RewardCardKind.sticker
        ? news.first
        : null;
    final others = sticker == null ? news : news.sublist(1);
    final stickerSize = size.shortestSide >= 600
        ? 220.0
        : size.height < 620
        ? 120.0
        : 160.0;
    final name = sticker == null
        ? null
        : ref
              .watch(voiceLinesProvider)
              .value
              ?.text(
                sticker.nameKey,
                Localizations.localeOf(context).languageCode,
              );
    final title = switch (win) {
      DailyWin.replay => l10n.minigameComplete,
      DailyWin.first => name ?? l10n.dailyDoneTitle,
      // Not shown, only keeps the place.
      DailyWin.saving => l10n.dailyDoneTitle,
    };

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: l10n.lessonStars(stars),
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: StarSlot(size: 44, earned: i < stars),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        UhuView(size: size.height < 620 ? 72 : 96),
        const SizedBox(height: 12),
        // Empty while saving; nothing moves when the result arrives.
        if (win != DailyWin.replay)
          SizedBox(
            height: stickerSize,
            child: win == DailyWin.saving
                ? null
                : Center(
                    child: sticker == null
                        ? const QuestLeaf(
                            key: ValueKey('daily-leaf'),
                            size: 96,
                          )
                        : RewardReveal(
                            key: const ValueKey('daily-sticker'),
                            card: sticker,
                            size: stickerSize,
                            pop: const Duration(milliseconds: 450),
                            sound: Sfx.promote,
                            haptic: Haptic.medium,
                            leaves: true,
                          ),
                  ),
          ),
        if (others.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: RewardStrip(cards: others, cardSize: 72),
          ),
        if (!toddler)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Visibility(
              visible: win != DailyWin.saving,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                textScaler: UhuBubble.scalerOf(context),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: ForestPalette.ink,
                ),
              ),
            ),
          ),
      ],
    );

    // With new rewards the album is the main button.
    final hasNews = news.isNotEmpty && !homeOnly;
    final big = toddler ? 96.0 : 72.0;
    final small = toddler ? 80.0 : 56.0;
    final map = RoundButton(
      key: const ValueKey('daily-map'),
      diameter: hasNews ? small : big,
      label: l10n.lessonBackToMap,
      fill: hasNews ? ForestPalette.cream : ForestPalette.playGreen,
      onPressed: onMap,
      child: Icon(
        Icons.home_rounded,
        color: hasNews ? ForestPalette.ink : Colors.white,
        size: 36,
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            BoardTopBar(
              ageMode: mode,
              showHome: false,
              onHome: onMap,
              onRepeat: onRepeat,
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: content,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasNews) map else IdleBounce(amplitude: 6, child: map),
                  if (!homeOnly) ...[
                    const SizedBox(width: 16),
                    RoundButton(
                      key: const ValueKey('daily-replay'),
                      diameter: small,
                      label: l10n.lessonReplay,
                      fill: ForestPalette.cream,
                      onPressed: onReplay,
                      child: const Icon(
                        Icons.replay_rounded,
                        color: ForestPalette.ink,
                        size: 36,
                      ),
                    ),
                  ],
                  if (hasNews) ...[
                    const SizedBox(width: 16),
                    IdleBounce(
                      amplitude: 6,
                      child: RoundButton(
                        key: const ValueKey('daily-album'),
                        diameter: big,
                        label: l10n.mapAlbumNew,
                        fill: ForestPalette.playGreen,
                        onPressed: onAlbum,
                        child: AlbumGlyph(width: toddler ? 50 : 38),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
