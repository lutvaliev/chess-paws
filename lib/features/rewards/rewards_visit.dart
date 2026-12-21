import 'dart:async';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What the album and the wardrobe have in common: one look at the rewards
/// per visit (marks do not change under the child's eyes), one welcome line,
/// and marking things as seen when the child leaves.
mixin RewardsVisit<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  late final VoiceService voice = ref.read(voiceServiceProvider);
  late final RewardsRepository _repository;
  RewardOverview? _shown;
  var _failed = false;
  var _welcomed = false;

  /// This screen's tab.
  RewardsTab get tab;

  /// Uhu's line for this visit.
  String welcomeKey(RewardOverview overview);

  /// Rewards whose "new" mark ends when this screen is left.
  Iterable<RewardStatus<Reward>> ownStatuses(RewardOverview overview);

  /// The overview has arrived.
  void onShown(RewardOverview overview) {}

  Widget buildContent(
    BuildContext context,
    RewardOverview overview,
    AgeMode mode,
  );

  @override
  void initState() {
    super.initState();
    // Needed in dispose, where `ref` is not usable.
    _repository = ref.read(rewardsRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Providers were paused behind other screens: look at the database.
      ref
        ..invalidate(lessonProgressProvider)
        ..invalidate(dailyRecordsProvider)
        ..invalidate(seenRewardsProvider)
        ..listenManual(
          rewardOverviewProvider,
          (_, next) => _arrived(next),
          fireImmediately: true,
        );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _welcome();
  }

  void _arrived(AsyncValue<RewardOverview> next) {
    if (_shown != null) return;
    final overview = next.value;
    if (next.hasError || (!next.isLoading && overview!.stickers.isEmpty)) {
      setState(() => _failed = true);
    } else if (!next.isLoading && overview != null) {
      onShown(overview);
      setState(() {
        _failed = false;
        _shown = overview;
      });
      if (ModalRoute.of(context)?.isCurrent ?? true) _welcome();
    }
  }

  void _welcome() {
    final shown = _shown;
    if (_welcomed || shown == null) return;
    _welcomed = true;
    unawaited(voice.say([welcomeKey(shown)]));
  }

  /// Says the line of the visit again; hints are not repeated.
  void repeat() {
    final shown = _shown;
    if (shown != null) unawaited(voice.say([welcomeKey(shown)]));
  }

  @override
  void dispose() {
    final shown = _shown;
    if (shown != null && _welcomed) {
      unawaited(
        markSeen([
          for (final s in ownStatuses(shown))
            if (s.state == RewardState.fresh) s.reward,
        ]),
      );
    }
    super.dispose();
  }

  Future<void> markSeen(List<Reward> rewards) =>
      markRewardsSeen(_repository, rewards);

  void leaveTo(String route) {
    voice.stop();
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final mode =
        ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;
    final shown = _shown;
    // Keeps the overview alive; the other tab's mark is always up to date.
    final live = ref.watch(rewardOverviewProvider).value;
    final stickers = (tab == RewardsTab.album ? shown : live)?.stickers;
    final clothes = tab == RewardsTab.wardrobe ? shown : live;
    return CalmAfterLeaving(
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) voice.stop();
        },
        child: Scaffold(
          backgroundColor: ForestPalette.cream,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _failed
                    ? OopsView(mode: mode, onMap: () => leaveTo(AppRoutes.map))
                    : Column(
                        children: [
                          BoardTopBar(
                            ageMode: mode,
                            onHome: () => leaveTo(AppRoutes.map),
                            onRepeat: repeat,
                            center: RewardTabs(
                              mode: mode,
                              chosen: tab,
                              albumNew: stickers?.any(_isFresh) ?? false,
                              wardrobeNew:
                                  clothes != null &&
                                  (clothes.costumes.any(_isFresh) ||
                                      clothes.themes.any(_isFresh)),
                              onChosen: (tab) => leaveTo(switch (tab) {
                                RewardsTab.album => AppRoutes.album,
                                RewardsTab.wardrobe => AppRoutes.wardrobe,
                              }),
                            ),
                          ),
                          Expanded(
                            child: shown == null
                                ? const WaitingUhu()
                                : buildContent(context, shown, mode),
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

  static bool _isFresh(RewardStatus<Reward> s) => s.state == RewardState.fresh;
}

/// Ends the "new" mark of [rewards]. A failure only keeps the mark.
Future<void> markRewardsSeen(
  RewardsRepository repository,
  List<Reward> rewards,
) async {
  if (rewards.isEmpty) return;
  try {
    await repository.markSeen(kDefaultProfileId, rewards);
  } on Object catch (e) {
    debugPrint('Rewards: marking as seen failed: ${e.runtimeType}');
  }
}
