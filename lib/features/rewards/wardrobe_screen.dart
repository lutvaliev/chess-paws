import 'dart:async';

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/rewards/reward_glyphs.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/rewards/rewards_visit.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tabs.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tile.dart';
import 'package:chess_paws/features/rewards/widgets/rewards_uhu.dart';
import 'package:chess_paws/features/rewards/widgets/wardrobe_preview.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/album/wardrobe`: costumes and board themes (docs/ux/rewards.md §5).
/// A tap wears it and saves it; only found things can be worn.
class WardrobeScreen extends ConsumerStatefulWidget {
  const WardrobeScreen({super.key});

  static const welcomeKey = 'uhu.rewards.wardrobe.welcome';
  static const emptyKey = 'uhu.rewards.wardrobe.empty';
  static const noneKey = 'uhu.rewards.wardrobe.none';

  @override
  ConsumerState<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends ConsumerState<WardrobeScreen>
    with RewardsVisit<WardrobeScreen> {
  late final SettingsRepository _settings = ref.read(
    settingsRepositoryProvider,
  );

  // Shown at once; goes back to the saved one if saving fails.
  String? _costume;
  String? _savedCostume;
  String _theme = kDefaultBoardTheme;
  String _savedTheme = kDefaultBoardTheme;
  var _costumeTaps = 0;
  var _themeTaps = 0;
  var _hops = 0;
  Reward? _hint;

  @override
  RewardsTab get tab => RewardsTab.wardrobe;

  @override
  Iterable<RewardStatus<Reward>> ownStatuses(RewardOverview overview) => [
    ...overview.costumes,
    ...overview.themes,
  ];

  @override
  String welcomeKey(RewardOverview overview) =>
      ownStatuses(
        overview,
      ).any((s) => s.state.isOwned && s.reward.rule is! AlwaysRule)
      ? WardrobeScreen.welcomeKey
      : WardrobeScreen.emptyKey;

  @override
  void onShown(RewardOverview overview) {
    _costume = _savedCostume = ref.read(wornCostumeProvider)?.id;
    _theme = _savedTheme = ref.read(boardThemeProvider);
  }

  void _say(String key) =>
      unawaited(voice.say([key], kind: VoiceLineKind.feedback));

  void _feedback(Sfx sound, Haptic haptic) {
    ref.read(sfxServiceProvider).play(sound);
    ref.read(hapticsServiceProvider).play(haptic);
  }

  void _askHidden(Reward reward) {
    setState(() => _hint = reward);
    _say(reward.hintVoiceKey);
  }

  /// [reward] is `null` for "no costume".
  void _wear(CostumeReward? reward) {
    final id = reward?.id;
    final again = id == _costume;
    setState(() {
      _hint = null;
      _costume = id;
      if (again || id != null) _hops++;
    });
    _say(reward?.nameVoiceKey ?? WardrobeScreen.noneKey);
    if (again) return _feedback(Sfx.select, Haptic.selection);
    _feedback(id == null ? Sfx.returnHome : Sfx.lessonFound, Haptic.light);
    final tap = ++_costumeTaps;
    unawaited(
      _save(
        () => _settings.setCostume(kDefaultProfileId, id),
        onSaved: () => _savedCostume = id,
        // A newer tap decides for itself.
        isLatest: () => tap == _costumeTaps,
        undo: () => _costume = _savedCostume,
      ),
    );
  }

  void _use(ThemeReward reward) {
    final id = reward.id;
    final again = id == _theme;
    setState(() {
      _hint = null;
      _theme = id;
      if (again) _hops++;
    });
    _say(reward.nameVoiceKey);
    if (again) return _feedback(Sfx.select, Haptic.selection);
    _feedback(Sfx.lessonFound, Haptic.light);
    final tap = ++_themeTaps;
    unawaited(
      _save(
        () => _settings.setBoardTheme(kDefaultProfileId, id),
        onSaved: () => _savedTheme = id,
        isLatest: () => tap == _themeTaps,
        undo: () => _theme = _savedTheme,
      ),
    );
  }

  Future<void> _save(
    Future<void> Function() save, {
    required VoidCallback onSaved,
    required bool Function() isLatest,
    required VoidCallback undo,
  }) async {
    try {
      await save();
      onSaved();
    } on Object catch (e) {
      debugPrint('Wardrobe: saving failed: ${e.runtimeType}');
      if (!mounted || !isLatest()) return;
      setState(undo);
      unawaited(
        voice.say(const [OopsView.voiceKey], remember: false),
      );
    }
  }

  @override
  Widget buildContent(
    BuildContext context,
    RewardOverview overview,
    AgeMode mode,
  ) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    String text(String key) => lines?.text(key, lang) ?? '';

    final screen = MediaQuery.sizeOf(context);
    final square = screen.shortestSide >= 600
        ? 128.0
        : screen.height < 620
        ? 76.0
        : 88.0;
    final costumeName = overview.costumes
        .where((s) => s.reward.id == _costume)
        .map((s) => text(s.reward.nameVoiceKey))
        .firstOrNull;
    final themeName = overview.themes
        .where((s) => s.reward.id == _theme)
        .map((s) => text(s.reward.nameVoiceKey))
        .firstOrNull;
    final preview = WardrobePreview(
      costumeId: _costume,
      themeId: _theme,
      square: square,
      hops: _hops,
      label: l10n.wardrobePreview(
        costumeName ?? l10n.wardrobeNone,
        themeName ?? '',
      ),
    );
    const welcomePicture = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        WardrobeGlyph(size: 44),
        Icon(Icons.touch_app_rounded, size: 40, color: ForestPalette.ink),
      ],
    );

    return Column(
      children: [
        // In both modes: what Uhu shows never covers an animal, and nothing
        // moves when it appears.
        RewardsUhuRow(
          mode: mode,
          title: l10n.wardrobeTitle,
          hint: _hint,
          picture: welcomePicture,
          onRepeat: repeat,
        ),
        preview,
        const SizedBox(height: 4),
        Expanded(
          child: BottomFade(
            child: LayoutBuilder(
              builder: (context, c) {
                final most = c.maxWidth >= 600 ? 6 : 3;
                final columns = toddler
                    ? most
                    : RewardTile.columnsFor(
                        context,
                        [
                          l10n.wardrobeNone,
                          for (final s in overview.costumes)
                            text(s.reward.nameVoiceKey),
                          for (final s in overview.themes)
                            text(s.reward.nameVoiceKey),
                        ],
                        most: most,
                        width: c.maxWidth - 32,
                        gap: 12,
                      );
                final width = (c.maxWidth - 32 - 12 * (columns - 1)) / columns;
                // A single column is for long names, not for giant tiles.
                final size = columns == 1 ? (width - 12) / 2 : width;
                return SingleChildScrollView(
                  key: const ValueKey('wardrobe-tiles'),
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    BottomFade.height + 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GroupStart(
                        title: l10n.wardrobeCostumes,
                        showText: !toddler,
                        first: true,
                      ),
                      _Tiles(
                        size: width,
                        children: [
                          _costumeTile(null, size, toddler, l10n, text),
                          for (final s in overview.costumes)
                            _costumeTile(s, size, toddler, l10n, text),
                        ],
                      ),
                      GroupStart(
                        title: l10n.wardrobeThemes,
                        showText: !toddler,
                      ),
                      _Tiles(
                        size: width,
                        children: [
                          for (final s in overview.themes)
                            _themeTile(s, size, toddler, l10n, text),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  RewardTileState _tileState(RewardState state, {required bool chosen}) =>
      switch (state) {
        RewardState.locked => RewardTileState.undiscovered,
        _ when chosen => RewardTileState.chosen,
        RewardState.fresh => RewardTileState.isNew,
        RewardState.earned => RewardTileState.owned,
      };

  Widget _costumeTile(
    RewardStatus<CostumeReward>? s,
    double size,
    bool toddler,
    AppLocalizations l10n,
    String Function(String) text,
  ) {
    final reward = s?.reward;
    final hidden = s != null && !s.state.isOwned;
    final name = reward == null ? l10n.wardrobeNone : text(reward.nameVoiceKey);
    return RewardTile(
      key: ValueKey('costume-${reward?.id ?? 'none'}'),
      hidden: hidden,
      checked: !hidden && _costume == reward?.id,
      label: hidden
          ? l10n.wardrobeItemHidden(name, text(reward!.hintVoiceKey))
          : s?.state == RewardState.fresh && _costume != reward?.id
          ? l10n.wardrobeItemNew(name)
          : name,
      name: toddler ? null : name,
      onTap: hidden ? () => _askHidden(reward!) : () => _wear(reward),
      art: ({required solidEdge}) => CostumeTileArt(
        costumeId: reward?.id,
        size: size,
        animal:
            ref.watch(storedSettingsProvider).value?.animal ??
            ForestAnimal.bunny,
        solidEdge: solidEdge,
        state: _tileState(
          s?.state ?? RewardState.earned,
          chosen: _costume == reward?.id,
        ),
      ),
    );
  }

  Widget _themeTile(
    RewardStatus<ThemeReward> s,
    double size,
    bool toddler,
    AppLocalizations l10n,
    String Function(String) text,
  ) {
    final reward = s.reward;
    final hidden = !s.state.isOwned;
    final name = text(reward.nameVoiceKey);
    return RewardTile(
      key: ValueKey('theme-${reward.id}'),
      hidden: hidden,
      checked: !hidden && _theme == reward.id,
      label: hidden
          ? l10n.wardrobeItemHidden(name, text(reward.hintVoiceKey))
          : s.state == RewardState.fresh && _theme != reward.id
          ? l10n.wardrobeItemNew(name)
          : name,
      name: toddler ? null : name,
      onTap: hidden ? () => _askHidden(reward) : () => _use(reward),
      art: ({required solidEdge}) => ThemeTileArt(
        themeId: reward.id,
        size: size,
        solidEdge: solidEdge,
        state: _tileState(s.state, chosen: _theme == reward.id),
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.size, required this.children});

  final double size;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      for (final child in children)
        // Not a hair too wide for the row because of rounding.
        SizedBox(width: size - 0.01, child: child),
    ],
  );
}
