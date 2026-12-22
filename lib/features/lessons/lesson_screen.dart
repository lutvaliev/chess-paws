import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/carrot_basket.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/engine/lesson_voice_keys.dart';
import 'package:chess_paws/features/lessons/lesson_controller.dart';
import 'package:chess_paws/features/lessons/lesson_launch.dart';
import 'package:chess_paws/features/lessons/widgets/intro_view.dart';
import 'package:chess_paws/features/lessons/widgets/lesson_board.dart';
import 'package:chess_paws/features/lessons/widgets/progress_paws.dart';
import 'package:chess_paws/features/lessons/widgets/reward_view.dart';
import 'package:chess_paws/features/lessons/widgets/speech_bubble.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Lesson timings for the screen; tests override it to shorten waits.
final lessonTimingsProvider = Provider<LessonTimings>(
  (ref) => const LessonTimings(),
);

/// A lesson by id (docs/ux/lesson.md): intro → tasks → reward. Unknown ids
/// return to the map; broken lessons show Uhu's "oops" with a Map button.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({required this.lessonId, super.key});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launch = ref.watch(lessonLaunchProvider(lessonId));
    final mode =
        ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;
    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: switch (launch) {
        AsyncData(value: LaunchReady(:final lesson)) when lesson.game != null =>
          _Redirect(
            mode: mode,
            to: AppRoutes.playAgainst(
              lesson.game!.opponent,
              lessonId: lesson.id,
            ),
          ),
        AsyncData(value: final LaunchReady ready) => _LessonRun(
          key: ValueKey('run-$lessonId'),
          launch: ready,
        ),
        AsyncData(value: LaunchUnknown()) => _Redirect(mode: mode),
        AsyncData(value: LaunchBroken()) || AsyncError() => _LessonError(
          mode: mode,
        ),
        _ => _LessonLoading(mode: mode),
      },
    );
  }
}

void _goToMap(BuildContext context) => context.go(AppRoutes.map);

/// Top bar + thinking Uhu while the lesson loads (lesson.md §10).
class _LessonLoading extends ConsumerWidget {
  const _LessonLoading({required this.mode});

  final AgeMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Column(
        children: [
          BoardTopBar(
            ageMode: mode,
            onHome: () => _goToMap(context),
            onRepeat: () {},
          ),
          const Expanded(
            child: Center(child: UhuView(size: 96, thinking: true)),
          ),
        ],
      ),
    );
  }
}

/// Leaves for [to] at once: the map after a bad deep link, the game of a
/// game lesson.
class _Redirect extends StatefulWidget {
  const _Redirect({required this.mode, this.to = AppRoutes.map});

  final AgeMode mode;
  final String to;

  @override
  State<_Redirect> createState() => _RedirectState();
}

class _RedirectState extends State<_Redirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(widget.to);
    });
  }

  @override
  Widget build(BuildContext context) => _LessonLoading(mode: widget.mode);
}

/// Missing / invalid lesson: Uhu + `uhu.common.oops_map` + Map only.
class _LessonError extends ConsumerStatefulWidget {
  const _LessonError({required this.mode});

  final AgeMode mode;

  @override
  ConsumerState<_LessonError> createState() => _LessonErrorState();
}

class _LessonErrorState extends ConsumerState<_LessonError> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_voice.say(const [LessonVoiceKeys.oopsMap]));
  }

  /// At once, not in [dispose]: the next screen may be speaking by then.
  void _leave() {
    _voice.stop();
    _goToMap(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toddler = widget.mode == AgeMode.toddler;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _voice.stop();
      },
      child: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: widget.mode,
              onHome: _leave,
              onRepeat: () => unawaited(_voice.repeatLast()),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UhuView(
                        size: 128,
                        label: l10n.repeatButtonLabel,
                        onTap: () => unawaited(_voice.repeatLast()),
                      ),
                      const SizedBox(height: 24),
                      RoundButton(
                        key: const ValueKey('lesson-error-map'),
                        diameter: toddler ? 96 : 72,
                        label: l10n.lessonBackToMap,
                        onPressed: _leave,
                        child: const Icon(
                          Icons.home_rounded,
                          color: ForestPalette.ink,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A running lesson: owns the [LessonController] for its lifetime.
class _LessonRun extends ConsumerStatefulWidget {
  const _LessonRun({required this.launch, super.key});

  final LaunchReady launch;

  @override
  ConsumerState<_LessonRun> createState() => _LessonRunState();
}

class _LessonRunState extends ConsumerState<_LessonRun>
    with WidgetsBindingObserver {
  late final LessonController _c;
  final _events = ActivityEvents();

  @override
  void initState() {
    super.initState();
    _c = LessonController(
      launch: widget.launch,
      voice: ref.read(voiceServiceProvider),
      sfx: ref.read(sfxServiceProvider),
      haptics: ref.read(hapticsServiceProvider),
      progress: ref.read(progressRepositoryProvider),
      ledger: ref.read(rewardLedgerProvider),
      limit: _events,
      timings: ref.read(lessonTimingsProvider),
    );
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.start();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _c.resume();
      case AppLifecycleState.paused ||
          AppLifecycleState.hidden ||
          AppLifecycleState.detached:
        _c.pause();
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ActivityLimit(
      events: _events,
      onStop: _c.stop,
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _c.stop();
        },
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) => _LessonLayout(controller: _c),
        ),
      ),
    );
  }
}

class _LessonLayout extends StatelessWidget {
  const _LessonLayout({required this.controller});

  final LessonController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    // Uhu stops talking first: the next screen speaks at once.
    void leave(String route) {
      c.stop();
      context.go(route);
    }

    final l10n = AppLocalizations.of(context);
    final launch = c.launch;
    final mode = launch.mode;
    final toddler = mode == AgeMode.toddler;
    final s = c.state;
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final bubble = c.bubble;
    final showBubble =
        bubble != null && (bubble.silent || (!toddler && launch.subtitles));
    final showText =
        !toddler && (launch.subtitles || (bubble?.silent ?? false));
    final pointing = bubble != null && bubble.silent && bubble.visible;
    final reward = s.phase == LessonPhase.reward;
    final next = launch.after.nextLessonId;
    // Instructions always, other lines when they are shown (lesson.md §11).
    final liveText =
        showBubble || bubble?.line.kind == VoiceLineKind.instruction
        ? bubble?.line.text
        : null;
    // Uhu's words for a screen reader, on the place of [child] even when no
    // bubble is shown: a node of zero size would never reach it.
    Widget said({required Widget child}) => Semantics(
      container: liveText != null,
      explicitChildNodes: liveText != null,
      liveRegion: liveText != null,
      label: liveText == null ? null : l10n.lessonUhuSays(liveText),
      child: child,
    );

    Widget uhu(double size) => UhuView(
      size: size,
      speaking: c.speaking,
      pointing: pointing,
      dozing: s.dozing,
      label: l10n.repeatButtonLabel,
      onTap: c.repeat,
    );

    Widget bubbleWidget(double maxHeight) => showBubble
        ? SpeechBubble(
            bubble: bubble,
            showText: showText,
            maxHeight: maxHeight,
          )
        : const SizedBox.shrink();

    final uhuSize = tablet ? (toddler ? 128.0 : 96.0) : (toddler ? 96.0 : 64.0);
    // Junior: the row fits a 3-line subtitle (lesson.md §3.2). Fixed for all
    // tasks so the board never jumps; longer lines shrink the font. The intro
    // has no board and the longest lines: its bubble may grow down to 5.
    double heightForLines(int lines) => toddler
        ? uhuSize + 4
        : math.max(
            uhuSize + 4,
            SpeechBubble.heightFor(
              lines,
              MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
            ),
          );
    final bubbleHeight = heightForLines(3);
    final tallestBubble = s.phase == LessonPhase.intro
        ? heightForLines(5)
        : bubbleHeight;
    final position = s.position;
    final zone = switch (s.phase) {
      LessonPhase.intro => IntroView(
        chapterId: launch.lesson.chapterId,
        mode: mode,
        playVisible: s.playVisible,
        playKick: c.playKick,
        onPlay: c.play,
        tablet: tablet,
      ),
      LessonPhase.task || LessonPhase.celebrating =>
        position == null
            ? const SizedBox.expand()
            : AnimatedSwitcher(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 150
                      : 250,
                ),
                child: KeyedSubtree(
                  key: ValueKey('task-${c.run}-${s.taskIndex}'),
                  child: LessonBoard(
                    controller: c,
                    state: s,
                    position: position,
                    mode: mode,
                  ),
                ),
              ),
      LessonPhase.reward => RewardView(
        key: ValueKey('reward-${c.run}'),
        stars: c.saved?.stars ?? s.result?.stars ?? 1,
        mode: mode,
        // Same side margin as the lesson bubble row (12 + bubble inset).
        uhu: (size) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: said(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                uhu(size),
                if (showBubble) ...[
                  const SizedBox(width: 4),
                  Flexible(child: bubbleWidget(math.max(size, bubbleHeight))),
                ],
              ],
            ),
          ),
        ),
        news: rewardCards(c.news),
        onStarShown: c.onStarShown,
        onStarsDone: c.onStarsDone,
        onMap: () => leave(AppRoutes.map),
        onReplay: c.homeOnly ? null : c.replay,
        replayKick: c.replayKick,
        onNext: next == null || c.homeOnly
            ? null
            : () => leave(AppRoutes.lesson(next)),
        completesChapter: launch.after.completesChapter || c.homeOnly,
      ),
    };

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => c.touch(),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                SizedBox(
                  height: toddler ? 72 : 56,
                  child: BoardTopBar(
                    ageMode: mode,
                    onHome: () => leave(AppRoutes.map),
                    onRepeat: c.repeat,
                    // The reward has its own Map / Replay / Next buttons.
                    showHome: !reward,
                    center: reward
                        ? null
                        : ProgressPaws(
                            total: s.taskCount,
                            done: s.completedTasks,
                            current: s.taskIndex,
                            mode: mode,
                          ),
                  ),
                ),
                if (!reward)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      height: tallestBubble + 4,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: bubbleHeight + 4,
                            child: Center(child: uhu(uhuSize)),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: said(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: bubbleHeight + 4,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  heightFactor: 1,
                                  child: bubbleWidget(tallestBubble),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (s.carrotsTotal > 0 && !reward)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CarrotBasket(
                      total: s.carrotsTotal,
                      collected: s.carrotsCollected,
                      height: toddler ? 48 : 40,
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
                    child: zone,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
