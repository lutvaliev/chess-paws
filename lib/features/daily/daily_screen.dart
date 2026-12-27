import 'dart:async';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/rewards/golden_leaves.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/core/widgets/uhu_voice_builder.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/daily`: today's quest before it is played (docs/ux/rewards.md §3.1).
class DailyScreen extends ConsumerStatefulWidget {
  const DailyScreen({super.key});

  static const welcomeKey = 'uhu.daily.welcome';
  static const againKey = 'uhu.daily.again';

  @override
  ConsumerState<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends ConsumerState<DailyScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  var _covered = true;
  var _visit = 0;
  Timer? _idle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == !_covered) return;
    _covered = !current;
    _idle?.cancel();
    final visit = ++_visit;
    if (current) unawaited(_enter(visit));
  }

  /// Says the line of this visit, also when the child comes back from the
  /// level (its result is in the database, but this screen's providers were
  /// paused meanwhile).
  Future<void> _enter(int visit) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || visit != _visit) return;
    ref.read(currentDayProvider.notifier).refresh();
    if (visit > 1) ref.invalidate(dailyRecordsProvider);
    DailyQuest? quest;
    try {
      quest = await ref.read(dailyQuestProvider.future);
    } on Object {
      return; // The error view speaks for itself.
    }
    if (!mounted || visit != _visit || quest == null) return;
    final line = [
      if (quest.isCompleted) DailyScreen.againKey else DailyScreen.welcomeKey,
    ];
    final outcome = await _voice.say(line);
    if (!mounted || visit != _visit || outcome == VoiceOutcome.interrupted) {
      return;
    }
    if (quest.isCompleted) return;
    // Once more if nothing happens, then silence.
    _idle = Timer(
      const Duration(seconds: 15),
      () => unawaited(_voice.say(line, remember: false)),
    );
  }

  void _repeat() {
    _idle?.cancel();
    unawaited(_voice.repeatLast());
  }

  void _leaveTo(String route) {
    _visit++;
    _idle?.cancel();
    _voice.stop();
    context.go(route);
  }

  @override
  void dispose() {
    _idle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode =
        ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;
    final quest = ref.watch(dailyQuestProvider);
    // A new day while the screen is open: a new quest, a new welcome.
    ref.listen(currentDayProvider, (_, _) {
      if (_covered) return;
      _idle?.cancel();
      unawaited(_enter(++_visit));
    });
    return CalmAfterLeaving(
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            _visit++;
            _idle?.cancel();
            _voice.stop();
          }
        },
        child: Scaffold(
          backgroundColor: ForestPalette.cream,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: switch (quest.value) {
                  final DailyQuest today => Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => _idle?.cancel(),
                    child: _intro(today, mode),
                  ),
                  null when quest.hasValue || quest.hasError => OopsView(
                    mode: mode,
                    onMap: () => _leaveTo(AppRoutes.map),
                  ),
                  null => Column(
                    children: [
                      BoardTopBar(
                        ageMode: mode,
                        onHome: () => _leaveTo(AppRoutes.map),
                        onRepeat: () {},
                      ),
                      const Expanded(child: WaitingUhu()),
                    ],
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(DailyQuest quest, AgeMode mode) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    final done = quest.isCompleted;
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final title = done
        ? l10n.dailyDoneTitle
        : lines?.text(quest.level.titleVoiceKey, lang) ?? l10n.mapDaily;
    final copy = lines?.text(quest.level.voice.instruction, lang);
    void play() => _leaveTo(AppRoutes.dailyPlay);

    return Column(
      children: [
        BoardTopBar(
          ageMode: mode,
          onHome: () => _leaveTo(AppRoutes.map),
          onRepeat: _repeat,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final small = c.maxHeight < (toddler ? 440 : 480);
              final uhu = toddler ? (small ? 72.0 : 96.0) : 72.0;
              // What is left for the panel next to Uhu, words and gaps.
              final words = toddler ? 0.0 : 120.0;
              final panel = (c.maxHeight - uhu * 1.2 - words - 140).clamp(
                140.0,
                tablet ? 280.0 : 200.0,
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight - 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _uhuRow(uhu, toddler: toddler),
                      const SizedBox(height: 16),
                      _QuestPanel(
                        level: quest.level,
                        height: panel,
                        done: done,
                      ),
                      if (!toddler) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            textScaler: UhuBubble.scalerOf(context),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: ForestPalette.ink,
                            ),
                          ),
                        ),
                        if (copy != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            copy,
                            textAlign: TextAlign.center,
                            textScaler: UhuBubble.scalerOf(context),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: ForestPalette.inkSoft,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: IdleBounce(
            amplitude: 6,
            child: toddler
                ? RoundButton(
                    key: const ValueKey('daily-play'),
                    diameter: 96,
                    label: done ? l10n.dailyAgain : l10n.dailyStart,
                    fill: ForestPalette.playGreen,
                    onPressed: play,
                    child: done
                        ? const Icon(
                            Icons.replay_rounded,
                            color: Colors.white,
                            size: 52,
                          )
                        : const PlayTriangle(),
                  )
                : WideButton(
                    key: const ValueKey('daily-play'),
                    text: done ? l10n.dailyAgain : l10n.dailyStart,
                    icon: Icon(
                      done ? Icons.replay_rounded : Icons.play_arrow_rounded,
                      size: 30,
                    ),
                    onPressed: play,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _uhuRow(double size, {required bool toddler}) {
    final bubbleHeight = toddler
        ? size
        : UhuBubble.heightFor(context, 3).clamp(size, 160.0);
    return UhuVoiceBuilder(
      builder: (context, {required speaking, required line}) {
        final silent = line != null && !line.audible;
        final text = toddler ? null : line?.text;
        return SizedBox(
          height: toddler ? size * 1.2 : bubbleHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              UhuView(
                size: size,
                speaking: speaking,
                pointing: silent && speaking,
                label: AppLocalizations.of(context).repeatButtonLabel,
                onTap: _repeat,
              ),
              if (text != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: UhuBubble(text: text, maxHeight: bubbleHeight),
                ),
              ] else if (toddler && silent) ...[
                const SizedBox(width: 8),
                UhuBubble(
                  maxHeight: size,
                  picture: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      QuestLeaf(size: 48),
                      Icon(
                        Icons.play_arrow_rounded,
                        size: 44,
                        color: ForestPalette.playGreen,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The level's picture with the quest leaf.
class _QuestPanel extends StatelessWidget {
  const _QuestPanel({
    required this.level,
    required this.height,
    required this.done,
  });

  final MinigameLevel level;
  final double height;
  final bool done;

  static String _gameId(MinigameType type) => switch (type) {
    MinigameType.collectCarrots => 'collect_carrots',
    MinigameType.hideLion => 'hide_lion',
    MinigameType.bunnyBattle => 'bunny_battle',
    MinigameType.whereCanGo => 'where_can_go',
    MinigameType.countThreats => 'count_threats',
    MinigameType.mateInOne => 'mate_in_one',
    MinigameType.mateInTwo => 'mate_in_two',
  };

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: height,
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 440),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E5B7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Center(
            child: GamePicture(
              gameId: _gameId(level.type),
              size: height < 168 ? height - 24 : 144,
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Stack(
              children: [
                const QuestLeaf(size: 56),
                if (done)
                  const Positioned(right: 0, bottom: 0, child: CheckDisc()),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
