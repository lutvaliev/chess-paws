import 'dart:math' as math;

import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Developer actions behind the debug sheet (map.md §8). Debug builds only.
class DebugActions {
  const DebugActions(this._ref);

  final WidgetRef _ref;

  Future<void> setAgeMode(AgeMode mode) =>
      _ref.read(settingsRepositoryProvider).setAgeMode(kDefaultProfileId, mode);

  Future<void> setSubtitles({required bool enabled}) => _ref
      .read(settingsRepositoryProvider)
      .setSubtitles(kDefaultProfileId, enabled: enabled);

  void setNoVoice({required bool enabled}) =>
      _ref.read(simulateNoVoiceProvider.notifier).set(enabled: enabled);

  /// Every loadable lesson gets 3 stars.
  Future<void> completeAll() async {
    final catalog = await _ref.read(contentCatalogProvider.future);
    await _ref
        .read(progressRepositoryProvider)
        .completeAll(kDefaultProfileId, catalog.lessons.keys);
  }

  Future<void> forgetFirstLaunch() => _ref
      .read(settingsRepositoryProvider)
      .setOnboarded(kDefaultProfileId, done: false);

  /// Erases stars, daily quests, seen rewards, the costume and the theme.
  Future<void> resetProgress() async {
    final progress = _ref.read(progressRepositoryProvider);
    final daily = _ref.read(dailyQuestRepositoryProvider);
    final rewards = _ref.read(rewardsRepositoryProvider);
    final settings = _ref.read(settingsRepositoryProvider);
    await progress.reset(kDefaultProfileId);
    await daily.reset(kDefaultProfileId);
    await rewards.reset(kDefaultProfileId);
    await settings.setCostume(kDefaultProfileId, null);
    await settings.setBoardTheme(kDefaultProfileId, null);
  }
}

/// "Unofficial looking" button at the right edge of the map, above the shelf;
/// only when [kShowPlayground] (compiled out of release builds).
class DebugMenuButton extends StatelessWidget {
  const DebugMenuButton({super.key});

  /// Not wider: on a 320 pt phone a glade ends 37 pt from the edge.
  static const size = Size(32, 48);

  @override
  Widget build(BuildContext context) {
    if (!kShowPlayground) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Opacity(
      opacity: 0.7,
      child: Semantics(
        button: true,
        label: l10n.debugMenu,
        excludeSemantics: true,
        onTap: () => _open(context),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context),
          child: SizedBox.fromSize(
            size: size,
            child: const CustomPaint(
              painter: _DashedCirclePainter(),
              child: Icon(
                Icons.bug_report_rounded,
                color: ForestPalette.ink,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const DebugSheet(),
    ).ignore();
  }
}

/// The developer sheet (text is fine here, still from ARB).
class DebugSheet extends ConsumerWidget {
  const DebugSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(storedSettingsProvider).value ?? StoredSettings.defaults;
    final noVoice = ref.watch(simulateNoVoiceProvider);
    final actions = DebugActions(ref);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(Icons.grid_on_rounded),
              title: Text(l10n.playgroundOpen),
              onTap: () {
                Navigator.of(context).pop();
                context.go(AppRoutes.playground);
              },
            ),
            const SizedBox(height: 8),
            SegmentedButton<AgeMode>(
              segments: [
                ButtonSegment(
                  value: AgeMode.toddler,
                  label: Text(l10n.playgroundAgeToddler),
                ),
                ButtonSegment(
                  value: AgeMode.junior,
                  label: Text(l10n.playgroundAgeJunior),
                ),
              ],
              selected: {settings.ageMode},
              onSelectionChanged: (s) => actions.setAgeMode(s.first).ignore(),
            ),
            SwitchListTile(
              title: Text(l10n.debugSubtitles),
              value: settings.subtitles,
              onChanged: (v) => actions.setSubtitles(enabled: v).ignore(),
            ),
            SwitchListTile(
              title: Text(l10n.debugNoVoice),
              value: noVoice,
              onChanged: (v) => actions.setNoVoice(enabled: v),
            ),
            ListTile(
              leading: const Icon(Icons.waving_hand_rounded),
              title: Text(l10n.debugFirstLaunch),
              onTap: () {
                actions.forgetFirstLaunch().ignore();
                Navigator.of(context).pop();
                context.go(AppRoutes.welcome, extra: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_rounded),
              title: Text(l10n.debugCompleteAll),
              onTap: () => actions.completeAll().ignore(),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded),
              title: Text(l10n.debugResetProgress),
              onTap: () => _confirmReset(context, actions),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _confirmReset(
    BuildContext context,
    DebugActions actions,
  ) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.debugResetConfirm),
        actions: [
          IconButton(
            tooltip: l10n.debugConfirmNo,
            onPressed: () => Navigator.of(context).pop(false),
            icon: const Icon(Icons.close_rounded),
          ),
          IconButton(
            tooltip: l10n.debugConfirmYes,
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      ),
    );
    if (yes ?? false) await actions.resetProgress();
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas.drawCircle(c, r, Paint()..color = ForestPalette.stone);
    final dash = Paint()
      ..color = ForestPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const n = 16;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        i * 2 * math.pi / n,
        math.pi / n,
        false,
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) => false;
}
