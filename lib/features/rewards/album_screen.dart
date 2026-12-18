import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/rewards/rewards_visit.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tabs.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tile.dart';
import 'package:chess_paws/features/rewards/widgets/rewards_uhu.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/album`: all stickers of this age mode (docs/ux/rewards.md §4).
class AlbumScreen extends ConsumerStatefulWidget {
  const AlbumScreen({super.key});

  static const welcomeKey = 'uhu.rewards.album.welcome';
  static const newKey = 'uhu.rewards.album.new';
  static const emptyKey = 'uhu.rewards.album.empty';

  @override
  ConsumerState<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends ConsumerState<AlbumScreen>
    with RewardsVisit<AlbumScreen> {
  StickerReward? _hint;

  /// Looked at during this visit: no longer new.
  final _opened = <String>{};

  @override
  RewardsTab get tab => RewardsTab.album;

  @override
  Iterable<RewardStatus<Reward>> ownStatuses(RewardOverview overview) =>
      overview.stickers;

  @override
  String welcomeKey(RewardOverview overview) {
    final states = overview.stickers.map((s) => s.state);
    if (states.contains(RewardState.fresh)) return AlbumScreen.newKey;
    return states.any((s) => s.isOwned)
        ? AlbumScreen.welcomeKey
        : AlbumScreen.emptyKey;
  }

  void _tap(RewardStatus<StickerReward> sticker) {
    if (!sticker.state.isOwned) {
      setState(() => _hint = sticker.reward);
      unawaited(
        voice.say([
          sticker.reward.hintVoiceKey,
        ], kind: VoiceLineKind.feedback),
      );
      return;
    }
    ref.read(sfxServiceProvider).play(Sfx.uiTap);
    ref.read(hapticsServiceProvider).play(Haptic.light);
    setState(() {
      _hint = null;
      _opened.add(sticker.reward.id);
    });
    // The sticker screen marks it as seen.
    leaveTo(AppRoutes.sticker(sticker.reward.id));
  }

  @override
  Widget buildContent(
    BuildContext context,
    RewardOverview overview,
    AgeMode mode,
  ) {
    final key = welcomeKey(overview);
    return Column(
      children: [
        RewardsUhuRow(
          mode: mode,
          title: AppLocalizations.of(context).albumTitle,
          note: key == AlbumScreen.emptyKey ? key : null,
          hint: _hint,
          picture: const AlbumGlyph(width: 48),
          onRepeat: repeat,
        ),
        Expanded(
          child: _StickerGrid(
            stickers: overview.stickers,
            opened: _opened,
            mode: mode,
            onTap: _tap,
          ),
        ),
      ],
    );
  }
}

/// One line of the album: a group start or a row of stickers.
class _AlbumRow {
  const _AlbumRow.start(this.kind, this.height, {required this.first})
    : stickers = const [];
  const _AlbumRow.stickers(this.kind, this.stickers, this.height)
    : first = false;

  final StickerArtKind kind;
  final List<RewardStatus<StickerReward>> stickers;
  final double height;
  final bool first;
}

class _StickerGrid extends ConsumerStatefulWidget {
  const _StickerGrid({
    required this.stickers,
    required this.opened,
    required this.mode,
    required this.onTap,
  });

  final List<RewardStatus<StickerReward>> stickers;
  final Set<String> opened;
  final AgeMode mode;
  final ValueChanged<RewardStatus<StickerReward>> onTap;

  @override
  ConsumerState<_StickerGrid> createState() => _StickerGridState();
}

class _StickerGridState extends ConsumerState<_StickerGrid> {
  // Created when the first new sticker's place is known.
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _build);

  Widget _build(BuildContext context, BoxConstraints c) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final lines = ref.watch(voiceLinesProvider).value;
    final toddler = widget.mode == AgeMode.toddler;
    final wide = c.maxWidth >= 600;
    final scaler = UhuBubble.scalerOf(context);
    final gap = toddler ? 16.0 : 12.0;
    final columns = toddler
        ? (wide ? 4 : 2)
        : (wide ? 5 : 3) - (scaler.scale(10) > 13 ? 1 : 0);
    final tile = (c.maxWidth - 32 - gap * (columns - 1)) / columns;

    String text(String key) => lines?.text(key, lang) ?? '';
    String? nameUnder(RewardStatus<StickerReward> s) =>
        toddler || !s.state.isOwned ? null : text(s.reward.nameVoiceKey);

    final rows = <_AlbumRow>[];
    for (final kind in StickerArtKind.values) {
      final group = [
        for (final s in widget.stickers)
          if (s.reward.art.kind == kind) s,
      ];
      if (group.isEmpty) continue;
      final first = rows.isEmpty;
      rows.add(
        _AlbumRow.start(
          kind,
          GroupStart.heightFor(context, showText: !toddler, first: first),
          first: first,
        ),
      );
      for (var i = 0; i < group.length; i += columns) {
        final stickers = group.sublist(i, math.min(i + columns, group.length));
        final names = [
          for (final s in stickers) _nameHeight(nameUnder(s), tile, scaler),
        ].fold<double>(0, math.max);
        rows.add(_AlbumRow.stickers(kind, stickers, tile + names + gap));
      }
    }

    // Where each row starts. If a row would end exactly at the edge, a
    // little space on top makes the next one peek in.
    final tops = <double>[];
    var total = 0.0;
    for (final row in rows) {
      tops.add(total);
      total += row.height;
    }
    final height = c.maxHeight;
    double top = 4;
    final visible = tops.where((t) => t + top <= height - 16);
    if (visible.isNotEmpty && total + top > height) {
      final last = visible.length - 1;
      // The art of the last row that starts in view is complete.
      if (top + tops[last] + rows[last].height - gap <= height) top += 24;
    }
    const bottom = BottomFade.height + 8;

    final scroll = _scroll ??= ScrollController(
      initialScrollOffset: _firstNew(rows, tops, top, height, total, bottom),
    );
    return BottomFade(
      child: ListView.builder(
        key: const ValueKey('album-grid'),
        controller: scroll,
        padding: EdgeInsets.fromLTRB(16, top, 16, bottom),
        itemCount: rows.length,
        itemExtentBuilder: (i, _) => i < rows.length ? rows[i].height : null,
        itemBuilder: (context, i) {
          final row = rows[i];
          if (row.stickers.isEmpty) {
            return GroupStart(
              title: switch (row.kind) {
                StickerArtKind.animal => l10n.albumGroupAnimals,
                StickerArtKind.chapter => l10n.albumGroupChapters,
                StickerArtKind.minigame => l10n.albumGroupGames,
                StickerArtKind.opponent => l10n.albumGroupRivals,
                StickerArtKind.leaf => l10n.albumGroupLeaves,
              },
              showText: !toddler,
              first: row.first,
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (j, s) in row.stickers.indexed) ...[
                if (j > 0) SizedBox(width: gap),
                SizedBox(
                  width: tile,
                  child: _tile(s, tile, nameUnder(s), text, l10n),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _tile(
    RewardStatus<StickerReward> s,
    double size,
    String? name,
    String Function(String key) text,
    AppLocalizations l10n,
  ) {
    final reward = s.reward;
    final hidden = !s.state.isOwned;
    final fresh =
        s.state == RewardState.fresh && !widget.opened.contains(reward.id);
    final spoken = text(reward.nameVoiceKey);
    return RewardTile(
      key: ValueKey('sticker-${reward.id}'),
      hidden: hidden,
      label: hidden
          ? l10n.albumStickerHidden(text(reward.hintVoiceKey))
          : fresh
          ? l10n.albumStickerNew(spoken)
          : l10n.albumSticker(spoken),
      name: name,
      onTap: () => widget.onTap(s),
      art: ({required solidEdge}) => StickerHero(
        id: reward.id,
        child: Sticker(
          kind: reward.art.kind.name,
          id: reward.art.id,
          size: size,
          solidEdge: solidEdge,
          state: hidden
              ? StickerState.undiscovered
              : fresh
              ? StickerState.isNew
              : StickerState.earned,
        ),
      ),
    );
  }

  static double _nameHeight(String? name, double width, TextScaler scaler) {
    if (name == null) return 0;
    final painter = TextPainter(
      text: TextSpan(text: name, style: RewardTile.nameStyle),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 2,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height + RewardTile.nameGap;
  }

  /// Scroll offset at which the first new sticker is fully visible.
  static double _firstNew(
    List<_AlbumRow> rows,
    List<double> tops,
    double top,
    double height,
    double total,
    double bottom,
  ) {
    final i = rows.indexWhere(
      (r) => r.stickers.any((s) => s.state == RewardState.fresh),
    );
    if (i < 0) return 0;
    final start = top + tops[i];
    if (start + rows[i].height <= height - BottomFade.height) return 0;
    final end = math.max<double>(0, top + total + bottom - height);
    return (start - 24).clamp(0, end);
  }
}

/// Lets a sticker grow out of its tile into the detail. Not with reduced
/// motion.
class StickerHero extends StatelessWidget {
  const StickerHero({required this.id, required this.child, super.key});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: !MediaQuery.disableAnimationsOf(context),
    child: Hero(
      tag: 'sticker-$id',
      child: FittedBox(child: child),
    ),
  );
}
