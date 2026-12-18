import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_place.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/rewards/album_screen.dart';
import 'package:chess_paws/features/rewards/rewards_visit.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/album/sticker/:id`: one found sticker and what Uhu knows about it
/// (docs/ux/rewards.md §4.3).
class StickerScreen extends ConsumerStatefulWidget {
  const StickerScreen({required this.stickerId, super.key});

  final String stickerId;

  @override
  ConsumerState<StickerScreen> createState() => _StickerScreenState();
}

class _StickerScreenState extends ConsumerState<StickerScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final AnimationController _bounce;
  StickerReward? _sticker;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.listenManual(
        rewardOverviewProvider,
        (_, next) => _arrived(next),
        fireImmediately: true,
      );
    });
  }

  void _arrived(AsyncValue<RewardOverview> next) {
    if (_sticker != null) return;
    final overview = next.value;
    if (next.hasError || (!next.isLoading && overview!.stickers.isEmpty)) {
      setState(() => _failed = true);
      return;
    }
    if (next.isLoading || overview == null) return;
    for (final s in overview.stickers) {
      if (s.reward.id != widget.stickerId || !s.state.isOwned) continue;
      setState(() {
        _failed = false;
        _sticker = s.reward;
      });
      unawaited(
        markRewardsSeen(ref.read(rewardsRepositoryProvider), [s.reward]),
      );
      _say();
      return;
    }
    // Unknown or not found yet (only possible by a link).
    context.go(AppRoutes.album);
  }

  void _say() {
    final sticker = _sticker;
    if (sticker == null) return;
    unawaited(_voice.say([sticker.nameVoiceKey, sticker.factVoiceKey]));
  }

  void _tapSticker() {
    ref.read(hapticsServiceProvider).play(Haptic.light);
    _say();
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_bounce.forward(from: 0));
    }
  }

  void _leaveTo(String route) {
    _voice.stop();
    context.go(route);
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode =
        ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;
    final sticker = _sticker;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _voice.stop();
      },
      child: Scaffold(
        backgroundColor: ForestPalette.cream,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _failed
                  ? OopsView(mode: mode, onMap: () => _leaveTo(AppRoutes.map))
                  : Column(
                      children: [
                        BoardTopBar(
                          ageMode: mode,
                          onHome: () => _leaveTo(AppRoutes.map),
                          onRepeat: _say,
                        ),
                        Expanded(
                          child: sticker == null
                              ? const WaitingUhu()
                              : _content(sticker, mode),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(StickerReward sticker, AgeMode mode) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final size = (toddler ? 240.0 : 200.0) + (tablet ? 80 : 0);
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    final name = lines?.text(sticker.nameVoiceKey, lang) ?? '';
    final fact = lines?.text(sticker.factVoiceKey, lang);
    final source = _source(sticker, mode, l10n, (k) => lines?.text(k, lang));
    void back() => _leaveTo(AppRoutes.album);

    Widget text(String text, double size, FontWeight weight, Color color) =>
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            text,
            textAlign: TextAlign.center,
            textScaler: UhuBubble.scalerOf(context),
            style: TextStyle(fontSize: size, fontWeight: weight, color: color),
          ),
        );

    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Semantics(
                    button: true,
                    label: l10n.albumSticker(name),
                    excludeSemantics: true,
                    onTap: _tapSticker,
                    child: GestureDetector(
                      key: const ValueKey('sticker-detail'),
                      onTap: _tapSticker,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4EDD5),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: AnimatedBuilder(
                            animation: _bounce,
                            builder: (context, child) => Transform.scale(
                              scale:
                                  1 + 0.06 * math.sin(math.pi * _bounce.value),
                              child: child,
                            ),
                            child: StickerHero(
                              id: sticker.id,
                              child: Sticker(
                                kind: sticker.art.kind.name,
                                id: sticker.art.id,
                                size: size,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!toddler) ...[
                    text(name, 26, FontWeight.w800, ForestPalette.ink),
                    if (fact != null)
                      text(fact, 17, FontWeight.w600, ForestPalette.inkSoft),
                    if (source != null)
                      text(source, 15, FontWeight.w600, ForestPalette.inkSoft),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: toddler
              ? RoundButton(
                  key: const ValueKey('sticker-back'),
                  diameter: 96,
                  label: l10n.albumBack,
                  fill: ForestPalette.playGreen,
                  onPressed: back,
                  child: const AlbumGlyph(width: 52),
                )
              : WideButton(
                  key: const ValueKey('sticker-back'),
                  text: l10n.albumBack,
                  icon: const AlbumGlyph(width: 32),
                  onPressed: back,
                ),
        ),
      ],
    );
  }

  String? _source(
    StickerReward sticker,
    AgeMode mode,
    AppLocalizations l10n,
    String? Function(String key) text,
  ) {
    final place = rewardPlace(
      sticker.rule,
      mode: mode,
      chapters: ref.watch(contentCatalogProvider).value?.chapters,
      games: ref.watch(minigameContentProvider).value?.catalog,
    );
    final name = switch (place) {
      DailyPlace() => null,
      ChapterPlace(:final chapter) => text(chapter.titleVoiceKey),
      GamePlace(:final game) => text(game.titleVoiceKey),
      OpponentPlace(:final opponentId) => l10n.opponentName(opponentId),
      StarsPlace() || null => null,
    };
    return switch (place) {
      DailyPlace() => l10n.albumFoundDaily,
      StarsPlace() => l10n.albumFoundStars,
      _ => name == null ? null : l10n.albumFoundIn(name),
    };
  }
}
