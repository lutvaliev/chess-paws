import 'dart:math' as math;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The reward (lesson.md §9): stars fill one by one, then icon-only
/// buttons — Map, Replay and (same chapter, playable) Next.
class RewardView extends StatefulWidget {
  const RewardView({
    required this.stars,
    required this.mode,
    required this.uhu,
    required this.onStarShown,
    required this.onStarsDone,
    required this.onMap,
    required this.onReplay,
    required this.replayKick,
    this.onNext,
    this.completesChapter = false,
    this.news = const [],
    super.key,
  });

  /// Earned stars, 1–3.
  final int stars;
  final AgeMode mode;

  /// Uhu (with his bubble) built by the screen, at the given size.
  final Widget Function(double size) uhu;
  final ValueChanged<int> onStarShown;
  final VoidCallback onStarsDone;
  final VoidCallback onMap;

  /// `null` hides the Replay button.
  final VoidCallback? onReplay;
  final int replayKick;

  /// `null` hides the Next button.
  final VoidCallback? onNext;

  /// No Next button; Map is bigger and bounces.
  final bool completesChapter;

  /// New rewards (docs/ux/rewards.md §6), shown together with the buttons.
  final List<RewardCard> news;

  @override
  State<RewardView> createState() => _RewardViewState();
}

class _RewardViewState extends State<RewardView> with TickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this);
  late final AnimationController _leaves = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  var _shown = 0;
  var _done = false;
  late bool _reduced;

  int get _starGap => _reduced ? 300 : 450;
  int get _starFly => _reduced ? 300 : 400;
  int get _starsEnd => (widget.stars - 1) * _starGap + _starFly;
  int get _total => _starsEnd + 300;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (!_clock.isAnimating && _clock.value == 0) {
      _clock
        ..duration = Duration(milliseconds: _total)
        ..addListener(_tick);
      _clock.forward().ignore();
    }
  }

  void _tick() {
    final ms = _clock.value * _total;
    while (_shown < widget.stars && ms >= _shown * _starGap + _starFly) {
      widget.onStarShown(_shown);
      _shown++;
    }
    if (!_done && ms >= _starsEnd) {
      _done = true;
      widget.onStarsDone();
      // Falling leaves after the last star (none with reduced motion).
      if (!_reduced) _leaves.forward().ignore();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _leaves.dispose();
    super.dispose();
  }

  double _starProgress(int i) {
    final ms = _clock.value * _total - i * _starGap;
    return (ms / _starFly).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toddler = widget.mode == AgeMode.toddler;
    final hasNews = widget.news.isNotEmpty;
    final next = toddler ? 96.0 : 72.0;
    final map = widget.completesChapter ? next : (toddler ? 80.0 : 56.0);
    final replay = toddler ? 80.0 : 56.0;
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final leaves = Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _leaves,
            builder: (context, _) => _leaves.isAnimating
                ? CustomPaint(painter: _LeavesPainter(_leaves.value))
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    final content = LayoutBuilder(
      builder: (context, c) {
        // With new rewards on a small screen or with large text, stars and
        // cards get smaller so that the buttons stay in view.
        final tight =
            hasNews &&
            c.maxHeight <
                (toddler
                    ? 440
                    : 360 + 100 * MediaQuery.textScalerOf(context).scale(1));
        final starSize = tight
            ? (toddler ? 56.0 : 44.0)
            : (toddler ? 96.0 : 80.0);
        final cardSize = toddler ? 96.0 : (tight ? 64.0 : 88.0);
        // Landscape phones: the cards stand next to Uhu.
        final beside = hasNews && c.maxHeight < 400 && c.maxWidth > c.maxHeight;
        final stripSpace = hasNews && !beside ? cardSize + 24 : 0.0;
        final titleSpace = toddler ? 0.0 : 48.0;
        final uhuSize =
            (c.maxHeight - starSize - next - titleSpace - 40 - stripSpace)
                .clamp(
                  56.0,
                  tablet ? 200.0 : 160.0,
                );
        Widget strip({required bool started}) => RewardStrip(
          cards: widget.news,
          cardSize: cardSize,
          started: started,
        );
        final starsRowSize = math.min(starSize, (c.maxWidth - 32) / 3.4);
        return AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final buttons =
                _clock.value * _total >= _total - 1 || _clock.isCompleted;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Semantics(
                      label: l10n.lessonStars(widget.stars),
                      excludeSemantics: true,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == 1 ? starsRowSize * 0.3 : 0,
                                left: 4,
                                right: 4,
                              ),
                              child: _Star(
                                size: starsRowSize,
                                earned: i < widget.stars,
                                progress: i < widget.stars
                                    ? _starProgress(i)
                                    : 1,
                                reduced: _reduced,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!toddler)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.lessonComplete,
                          textAlign: TextAlign.center,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.5),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: ForestPalette.ink,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    if (beside)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: widget.uhu(uhuSize)),
                          const SizedBox(width: 12),
                          strip(started: buttons),
                        ],
                      )
                    else
                      widget.uhu(uhuSize),
                    const SizedBox(height: 12),
                    if (hasNews && !beside) ...[
                      strip(started: buttons),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      height: next + 20,
                      child: AnimatedOpacity(
                        opacity: buttons ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: buttons
                            ? _buttons(
                                l10n,
                                map: map,
                                replay: replay,
                                next: next,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    // Leaves fall behind the content so they never cover Uhu's words.
    return Stack(
      children: [
        leaves,
        Positioned.fill(child: content),
      ],
    );
  }

  Widget _buttons(
    AppLocalizations l10n, {
    required double map,
    required double replay,
    required double next,
  }) {
    final onNext = widget.onNext;
    final onReplay = widget.onReplay;
    // The only button is the main one.
    final alone = onNext == null && onReplay == null;
    Widget mapButton = RoundButton(
      key: const ValueKey('reward-map'),
      diameter: map,
      label: l10n.lessonBackToMap,
      fill: alone ? ForestPalette.playGreen : ForestPalette.stone,
      onPressed: widget.onMap,
      child: Icon(
        Icons.home_rounded,
        color: alone ? Colors.white : ForestPalette.ink,
        size: alone ? 44 : 36,
      ),
    );
    if (widget.completesChapter) mapButton = IdleBounce(child: mapButton);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        mapButton,
        if (onReplay != null) ...[
          const SizedBox(width: 16),
          IdleBounce(
            enabled: false,
            kick: widget.replayKick,
            child: RoundButton(
              key: const ValueKey('reward-replay'),
              diameter: replay,
              label: l10n.lessonReplay,
              onPressed: onReplay,
              child: const Icon(
                Icons.replay_rounded,
                color: ForestPalette.ink,
                size: 36,
              ),
            ),
          ),
        ],
        if (onNext != null) ...[
          const SizedBox(width: 16),
          IdleBounce(
            amplitude: 6,
            child: RoundButton(
              key: const ValueKey('reward-next'),
              diameter: next,
              label: l10n.lessonNext,
              fill: ForestPalette.playGreen,
              onPressed: onNext,
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({
    required this.size,
    required this.earned,
    required this.progress,
    required this.reduced,
  });

  final double size;
  final bool earned;
  final double progress;
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final outline = StarSlot(size: size, earned: false);
    if (!earned) return outline;
    final filled = StarSlot(size: size, earned: true);
    if (reduced) {
      return Stack(
        children: [
          outline,
          Opacity(opacity: progress, child: filled),
        ],
      );
    }
    // Flies up from Uhu: scale 0.4 → 1.2 → 1.0 (easeOutBack-like).
    final scale = progress == 0
        ? 0.0
        : 0.4 + 0.6 * Curves.easeOutBack.transform(progress);
    return Stack(
      children: [
        outline,
        Transform.translate(
          offset: Offset(0, (1 - progress) * size * 1.5),
          child: Transform.scale(scale: scale, child: filled),
        ),
      ],
    );
  }
}

/// Twelve leaves and petals drifting down once (lesson.md §9).
class _LeavesPainter extends CustomPainter {
  const _LeavesPainter(this.t);

  final double t;

  static const List<Color> _colors = [
    ForestPalette.leafLight,
    ForestPalette.flowerPink,
    ForestPalette.flowerYellow,
    ForestPalette.leafDark,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 12; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final delay = rnd.nextDouble() * 0.3;
      final local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + local * size.height * 0.8;
      final x = x0 + math.sin(local * math.pi * 3 + i) * 18;
      final opacity = local < 0.8 ? 1.0 : (1 - local) / 0.2;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(local * math.pi * 2 + i)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 14, height: 8),
          Paint()
            ..color = _colors[i % _colors.length].withValues(alpha: opacity),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeavesPainter oldDelegate) => oldDelegate.t != t;
}
