import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/rewards/reward_card.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/core/rewards/reward_card.dart';

/// The picture of [card].
class RewardCardArt extends StatelessWidget {
  const RewardCardArt({
    required this.card,
    required this.size,
    super.key,
  });

  final RewardCard card;
  final double size;

  @override
  Widget build(BuildContext context) => switch (card.kind) {
    RewardCardKind.sticker => Sticker(
      kind: card.artKind ?? '',
      id: card.id,
      size: size,
    ),
    RewardCardKind.costume => CostumeTileArt(
      costumeId: card.id,
      size: size,
    ),
    RewardCardKind.theme => ThemeTileArt(themeId: card.id, size: size),
  };
}

/// New rewards after a level (docs/ux/rewards.md §6): up to three cards in a
/// row; from four on, two cards and a pile. It only decorates: nothing waits
/// for it. While [started] is false its place is kept empty.
class RewardStrip extends StatelessWidget {
  const RewardStrip({
    required this.cards,
    required this.cardSize,
    this.started = true,
    super.key,
  });

  final List<RewardCard> cards;
  final double cardSize;
  final bool started;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    if (!started) return SizedBox(height: cardSize);
    final shown = math.min(cards.length, 3);
    final piled = cards.length > 3 ? cards.length - 2 : 0;
    return SizedBox(
      height: cardSize,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < shown; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              RewardReveal(
                key: ValueKey('reward-card-$i'),
                card: cards[i],
                size: cardSize,
                delay: Duration(milliseconds: 250 * i),
                leaves: i == 0,
                piled: i == 2 ? piled : 0,
              ),
            ],
            // Room for the frames behind the pile.
            if (piled > 0) const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }
}

/// One reward that pops in with a sound; a tap says its name.
class RewardReveal extends ConsumerStatefulWidget {
  const RewardReveal({
    required this.card,
    required this.size,
    this.delay = Duration.zero,
    this.pop = const Duration(milliseconds: 350),
    this.sound = Sfx.lessonFound,
    this.haptic = Haptic.light,
    this.leaves = false,
    this.piled = 0,
    super.key,
  });

  final RewardCard card;
  final double size;
  final Duration delay;
  final Duration pop;
  final Sfx sound;
  final Haptic haptic;

  /// Eight small leaves drift away from it.
  final bool leaves;

  /// More than 0: the top of a pile standing for this many rewards.
  final int piled;

  @override
  ConsumerState<RewardReveal> createState() => _RewardRevealState();
}

class _RewardRevealState extends ConsumerState<RewardReveal>
    with TickerProviderStateMixin {
  static const _leafTime = Duration(milliseconds: 900);

  // Runs over delay + pop (+ leaves), so no timer is left behind.
  late final AnimationController _clock = AnimationController(vsync: this);
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  var _reduced = false;
  var _heard = false;
  late final SfxService _sfx;
  late final HapticsService _haptics;

  @override
  void initState() {
    super.initState();
    _sfx = ref.read(sfxServiceProvider);
    _haptics = ref.read(hapticsServiceProvider);
  }

  static final _popScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.4, end: 1.08), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 1), weight: 1),
  ]);

  int get _popMs => _reduced ? 200 : widget.pop.inMilliseconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_clock.duration != null) return;
    final leaves = widget.leaves && !_reduced;
    _clock
      ..duration =
          widget.delay +
          Duration(
            milliseconds: math.max(
              _popMs,
              leaves ? _leafTime.inMilliseconds : 0,
            ),
          )
      ..addListener(_tick);
    unawaited(_clock.forward());
  }

  int get _ms =>
      (_clock.value * _clock.duration!.inMilliseconds).round() -
      widget.delay.inMilliseconds;

  void _tick() {
    if (_heard || _ms < 0) return;
    _heard = true;
    _sfx.play(widget.sound);
    _haptics.play(widget.haptic);
  }

  @override
  void dispose() {
    _clock.dispose();
    _bounce.dispose();
    super.dispose();
  }

  void _tap() {
    _haptics.play(Haptic.light);
    unawaited(
      ref.read(voiceServiceProvider).say([
        if (widget.piled > 0) kNewRewardsKey else widget.card.nameKey,
      ], kind: VoiceLineKind.feedback),
    );
    if (!_reduced) unawaited(_bounce.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name =
        ref.watch(voiceLinesProvider).value?.text(widget.card.nameKey, lang) ??
        '';
    final size = widget.size;
    final label = widget.piled > 0
        ? l10n.rewardPile(widget.piled)
        : l10n.rewardNew(name);
    return Semantics(
      // A button of its own, also inside a labelled card.
      container: true,
      button: true,
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_clock, _bounce]),
          builder: (context, child) {
            final t = (_ms / _popMs).clamp(0.0, 1.0);
            final hop = 1 + 0.06 * math.sin(math.pi * _bounce.value);
            final leafT = _ms / _leafTime.inMilliseconds;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: _reduced ? t : (_ms < 0 ? 0 : 1),
                  child: Transform.scale(
                    scale: _reduced ? 1 : _popScale.transform(t) * hop,
                    child: child,
                  ),
                ),
                if (widget.leaves && !_reduced && leafT > 0 && leafT < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _DriftPainter(leafT)),
                    ),
                  ),
              ],
            );
          },
          child: widget.piled > 0
              ? Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final shift in const [10.0, 5.0])
                      Positioned(
                        left: shift,
                        top: -shift / 2,
                        child: CustomPaint(
                          size: Size.square(size),
                          painter: const RewardFramePainter(
                            fill: ForestPalette.bubble,
                            edge: ForestPalette.goldEdge,
                            edgeWidth: 1.5,
                          ),
                        ),
                      ),
                    _art(),
                  ],
                )
              : _art(),
        ),
      ),
    );
  }

  Widget _art() => RewardCardArt(
    card: widget.card,
    size: widget.size,
  );
}

/// Eight leaves moving outwards and fading.
class _DriftPainter extends CustomPainter {
  const _DriftPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.3;
      final r = size.shortestSide * (0.45 + 0.35 * Curves.easeOut.transform(t));
      paint.color =
          (i.isEven ? ForestPalette.leafLight : ForestPalette.flowerCenter)
              .withValues(alpha: 1 - t);
      canvas
        ..save()
        ..translate(
          c.dx + math.cos(a) * r,
          c.dy + math.sin(a) * r + size.height * 0.12 * t,
        )
        ..rotate(a + t * 2)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 12, height: 7),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DriftPainter oldDelegate) => oldDelegate.t != t;
}
