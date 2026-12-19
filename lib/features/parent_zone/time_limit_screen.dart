import 'dart:async';

import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/parent_zone/widgets/today_card.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/grown-ups/time` (docs/ux/parent_zone.md §7).
class TimeLimitScreen extends ConsumerStatefulWidget {
  const TimeLimitScreen({super.key});

  @override
  ConsumerState<TimeLimitScreen> createState() => _TimeLimitScreenState();
}

class _TimeLimitScreenState extends ConsumerState<TimeLimitScreen>
    with SavesAtOnce {
  Future<void> _choose(int? minutes) async => showSaved(
    saved: await ref.read(screenTimeProvider.notifier).setLimit(minutes),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final limit = ref.watch(
      currentSettingsProvider.select((s) => s.dailyLimitMinutes),
    );
    return ZoneScaffold(
      title: l10n.zoneTime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SaveError(visible: saveFailed),
          const TodayCard(),
          const SizedBox(height: 12),
          Text(l10n.timeHelp, style: zoneText),
          const SizedBox(height: 16),
          for (final minutes in [null, ...dailyLimitChoices])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceCard(
                key: ValueKey('limit-${minutes ?? 'none'}'),
                selected: minutes == limit,
                label: _name(l10n, minutes),
                minHeight: 56,
                words: [(_name(l10n, minutes), _choice)],
                onTap: () => unawaited(_choose(minutes)),
                child: Text(
                  _name(l10n, minutes),
                  textAlign: TextAlign.center,
                  style: _choice,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static final TextStyle _choice = zoneTitle.copyWith(
    fontWeight: FontWeight.w700,
  );

  static String _name(AppLocalizations l10n, int? minutes) =>
      minutes == null ? l10n.timeNoLimit : l10n.timeOption(minutes);
}
