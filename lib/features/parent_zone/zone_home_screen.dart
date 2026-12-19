import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/progress_summary.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/parent_zone/duration_text.dart';
import 'package:chess_paws/features/parent_zone/widgets/today_card.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_row_card.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/features/parent_zone/zone_visit.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/grown-ups`: five doors, and above them today's time if it is up
/// (docs/ux/parent_zone.md §3).
class ZoneHomeScreen extends ConsumerWidget {
  const ZoneHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final visit = ZoneVisit.of(context);
    final settings = ref.watch(currentSettingsProvider);
    final time = ref.watch(screenTimeProvider);
    final today = ref.watch(todayUsageProvider).value;
    final summary = ref.watch(progressSummaryProvider).value;
    final animal = settings.animal;
    final limit = settings.dailyLimitMinutes;
    final levels = summary?.levelsCompleted;
    final cards = [
      ZoneRowCard(
        key: const ValueKey('zone-progress'),
        icon: const Icon(Icons.insights_rounded),
        title: l10n.zoneProgress,
        detail: levels == null
            ? null
            : levels == 0
            ? l10n.progressEmptyShort
            : today == null
            ? null
            : l10n.zoneProgressDetail(
                levels,
                playTimeText(l10n, today.secondsUsed),
              ),
        onTap: () => context.go(AppRoutes.grownUpsProgress),
      ),
      ZoneRowCard(
        key: const ValueKey('zone-profile'),
        icon: animal == null
            ? const Icon(Icons.face_rounded)
            : AnimalPiece(piece: animal.piece, size: 40),
        title: settings.nickname ?? l10n.zoneProfile,
        label: [l10n.zoneProfile, ?settings.nickname].join(', '),
        detail: switch (settings.ageMode) {
          AgeMode.toddler => l10n.playgroundAgeToddler,
          AgeMode.junior => l10n.playgroundAgeJunior,
        },
        onTap: () => context.go(AppRoutes.grownUpsProfile),
      ),
      ZoneRowCard(
        key: const ValueKey('zone-settings'),
        icon: const Icon(Icons.translate_rounded),
        title: l10n.zoneSettings,
        detail: languageNames(
          l10n,
        ).where((l) => l.$1 == visit.appLanguage).firstOrNull?.$2,
        onTap: () => context.go(AppRoutes.grownUpsSettings),
      ),
      ZoneRowCard(
        key: const ValueKey('zone-time'),
        icon: const Icon(Icons.bedtime_rounded),
        title: l10n.zoneTime,
        detail: limit == null
            ? l10n.timeNoLimit
            : time.limitLifted
            ? l10n.timeLifted
            : l10n.zoneTimeDetail(limit),
        onTap: () => context.go(AppRoutes.grownUpsTime),
      ),
      ZoneRowCard(
        key: const ValueKey('zone-data'),
        icon: const Icon(Icons.shield_rounded),
        title: l10n.zoneData,
        onTap: () => context.go(AppRoutes.grownUpsData),
      ),
    ];
    return ZoneScaffold(
      title: l10n.grownUpsTitle,
      onHome: visit.leave,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const TodayCard(onlyWhenReached: true),
          ...cards,
        ],
      ),
    );
  }
}
