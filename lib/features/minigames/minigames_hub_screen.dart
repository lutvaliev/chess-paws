import 'dart:async';

import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mini-game hub: pick a game and a level (PROJECT_BRIEF §3.2).
class MinigamesHubScreen extends ConsumerStatefulWidget {
  const MinigamesHubScreen({super.key});

  static const welcomeKey = 'uhu.minigame.hub.welcome';

  @override
  ConsumerState<MinigamesHubScreen> createState() => _MinigamesHubScreenState();
}

class _MinigamesHubScreenState extends ConsumerState<MinigamesHubScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Opened by a deep link to a level, the hub sits underneath it and
      // must not talk over the level's intro.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
        unawaited(_voice.say(const [MinigamesHubScreen.welcomeKey]));
      }
    });
  }

  @override
  Widget build(BuildContext context) => CalmAfterLeaving(
    child: PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _voice.stop();
      },
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final mode =
        ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;
    final content = ref.watch(minigameContentProvider);
    final progress = ref.watch(lessonProgressProvider);
    final entitlement = ref.watch(entitlementServiceProvider);
    final lines = ref.watch(voiceLinesProvider).value;
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: mode,
              onHome: () {
                _voice.stop();
                context.go(AppRoutes.map);
              },
              onRepeat: () {
                unawaited(_voice.say(const [MinigamesHubScreen.welcomeKey]));
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                children: [
                  const UhuView(size: 72),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      mode == AgeMode.toddler
                          ? ''
                          : (lines?.text(MinigamesHubScreen.welcomeKey, lang) ??
                                l10n.minigamesTitle),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: ForestPalette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: content.when(
                loading: () => const Center(
                  child: UhuView(size: 96, thinking: true),
                ),
                error: (e, _) => Center(child: Text(l10n.contentLoadError)),
                data: (data) {
                  final stars = {
                    for (final e in (progress.value ?? {}).entries)
                      e.key: e.value.bestStars,
                  };
                  final hub = buildHub(
                    content: data,
                    mode: mode,
                    bestStarsByLevel: stars,
                    canAccess: entitlement.canAccess,
                  );
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: hub.games.length,
                    itemBuilder: (context, i) {
                      final game = hub.games[i];
                      final title =
                          lines?.text(game.info.titleVoiceKey, lang) ??
                          game.info.id;
                      return _GameCard(
                        title: title,
                        game: game,
                        mode: mode,
                        onLevel: (id) => context.go(AppRoutes.minigame(id)),
                        onLocked: () {
                          unawaited(
                            _voice.say(
                              const ['uhu.minigame.common.locked'],
                              kind: VoiceLineKind.feedback,
                            ),
                          );
                        },
                        onPicture: () {
                          unawaited(_voice.say([game.info.titleVoiceKey]));
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.title,
    required this.game,
    required this.mode,
    required this.onLevel,
    required this.onLocked,
    required this.onPicture,
  });

  final String title;
  final MinigameHubGame game;
  final AgeMode mode;
  final ValueChanged<String> onLevel;
  final VoidCallback onLocked;

  /// The picture says the game's name aloud.
  final VoidCallback onPicture;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      // One group for a screen reader; the picture button says the name.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ForestPalette.sage,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: title,
                  child: GestureDetector(
                    onTap: onPicture,
                    child: GamePicture(gameId: game.info.id),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _levels(context, l10n)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _levels(BuildContext context, AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (mode != AgeMode.toddler)
        ExcludeSemantics(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: ForestPalette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      if (mode != AgeMode.toddler) const SizedBox(height: 10),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (i, level) in game.levels.indexed)
            _LevelChip(
              index: i + 1,
              level: level,
              mode: mode,
              label: [
                l10n.minigameLevel(i + 1),
                if (level.bestStars case final stars?) l10n.lessonStars(stars),
              ].join(', '),
              onTap: () {
                if (level.status == MinigameLevelStatus.locked) {
                  onLocked();
                } else {
                  onLevel(level.id);
                }
              },
            ),
        ],
      ),
    ],
  );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.index,
    required this.level,
    required this.mode,
    required this.label,
    required this.onTap,
  });

  final int index;
  final MinigameHubLevel level;
  final AgeMode mode;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = level.status == MinigameLevelStatus.locked;
    return Semantics(
      button: true,
      enabled: !locked,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      // Its own Material: an Ink would paint on the Scaffold, under the card.
      child: Material(
        color: locked
            ? ForestPalette.moss.withValues(alpha: 0.35)
            : ForestPalette.bubble,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: locked
              ? BorderSide.none
              : const BorderSide(color: ForestPalette.goldEdge, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 72,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (mode == AgeMode.toddler)
                  // No digits before reading age: one paw per level number.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var n = 0; n < index; n++)
                        const CustomPaint(
                          size: Size.square(20),
                          painter: DecorationPainter(
                            [DecorationKind.pawprint],
                            pawColor: BoardDecoration.defaultPawColor,
                          ),
                        ),
                    ],
                  )
                else
                  Text(
                    '$index',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: ForestPalette.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (level.bestStars != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var s = 0; s < level.bestStars!; s++)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 1),
                          child: StarSlot(size: 10, earned: true),
                        ),
                    ],
                  )
                else if (locked)
                  Icon(
                    Icons.bedtime_rounded,
                    size: 16,
                    color: ForestPalette.ink.withValues(alpha: 0.5),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
