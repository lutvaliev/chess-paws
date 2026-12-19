import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/minigames/minigame_play.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Plays one mini-game level by id.
class MinigameScreen extends ConsumerWidget {
  const MinigameScreen({required this.levelId, super.key});

  final String levelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(storedSettingsProvider).value;
    final mode = settings?.ageMode ?? AgeMode.junior;
    final content = ref.watch(minigameContentProvider);
    final progress = ref.watch(lessonProgressProvider);
    final entitlement = ref.watch(entitlementServiceProvider);
    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: content.when(
        loading: () => _shell(
          mode,
          context,
          const UhuView(size: 96, thinking: true),
        ),
        error: (_, _) => _shell(
          mode,
          context,
          Text(AppLocalizations.of(context).contentLoadError),
        ),
        data: (data) {
          final done = progress.value;
          if (settings == null || done == null) {
            return _shell(
              mode,
              context,
              const UhuView(size: 96, thinking: true),
            );
          }
          final hub = buildHub(
            content: data,
            mode: mode,
            bestStarsByLevel: {
              for (final e in done.entries) e.key: e.value.bestStars,
            },
            canAccess: entitlement.canAccess,
          );
          final level = data.level(levelId);
          if (level == null || !hub.canPlay(levelId)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go(AppRoutes.minigames);
            });
            return _shell(
              mode,
              context,
              const UhuView(size: 96, thinking: true),
            );
          }
          return _MinigameRun(level: level, mode: mode);
        },
      ),
    );
  }

  Widget _shell(AgeMode mode, BuildContext context, Widget child) => SafeArea(
    child: Column(
      children: [
        BoardTopBar(
          ageMode: mode,
          onHome: () => context.go(AppRoutes.minigames),
          onRepeat: () {},
        ),
        Expanded(child: Center(child: child)),
      ],
    ),
  );
}

/// One level from the hub: saves the stars and shows what they earned.
class _MinigameRun extends ConsumerStatefulWidget {
  const _MinigameRun({required this.level, required this.mode});

  final MinigameLevel level;
  final AgeMode mode;

  @override
  ConsumerState<_MinigameRun> createState() => _MinigameRunState();
}

class _MinigameRunState extends ConsumerState<_MinigameRun> {
  List<Reward> _news = const [];

  Future<List<String>> _won(int stars) async {
    final progress = ref.read(progressRepositoryProvider);
    final news = await ref
        .read(rewardLedgerProvider)
        .record(
          () => progress.recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: widget.level.id,
            stars: stars,
          ),
        );
    if (mounted) setState(() => _news = news);
    return newRewardLines(news);
  }

  @override
  Widget build(BuildContext context) => MinigamePlay(
    level: widget.level,
    mode: widget.mode,
    onWon: _won,
    onHome: () => context.go(AppRoutes.minigames),
    reward: (stars, leave, repeat, {required homeOnly}) => MinigameReward(
      stars: stars,
      mode: widget.mode,
      news: rewardCards(_news),
      onRepeat: repeat,
      onHub: () => leave(() => context.go(AppRoutes.minigames)),
      onReplay: homeOnly
          ? null
          : () => leave(
              () =>
                  context.pushReplacement(AppRoutes.minigame(widget.level.id)),
            ),
    ),
  );
}
