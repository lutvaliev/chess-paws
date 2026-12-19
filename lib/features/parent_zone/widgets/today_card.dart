import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/parent_zone/duration_text.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Today against the limit, and what a grown-up can do about it
/// (docs/ux/parent_zone.md §7.2). Nothing without a limit or when today's
/// time cannot be read.
class TodayCard extends ConsumerStatefulWidget {
  const TodayCard({this.onlyWhenReached = false, super.key});

  /// On the zone home: appears only if the limit was reached when it opened,
  /// and then stays, because its new state is the confirmation.
  final bool onlyWhenReached;

  @override
  ConsumerState<TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends ConsumerState<TodayCard> with SavesAtOnce {
  var _wasReached = false;

  Future<void> _change(
    Future<bool> Function(ScreenTime screenTime) change,
  ) async => showSaved(
    saved: await change(ref.read(screenTimeProvider.notifier)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(screenTimeProvider);
    final today = ref.watch(todayUsageProvider).value;
    final limit = status.limitMinutes;
    if (limit == null || today == null || (!status.isKnown && !saveFailed)) {
      return const SizedBox.shrink();
    }
    final left = minutesLeft(status, today);
    final reached = left == 0;
    if (reached) _wasReached = true;
    if (widget.onlyWhenReached && !_wasReached) return const SizedBox.shrink();

    final lifted = today.limitLifted;
    return DecoratedBox(
      key: const ValueKey('today-card'),
      decoration: BoxDecoration(
        color: ForestPalette.sage,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                lifted
                    ? l10n.timeLifted
                    : reached
                    ? l10n.timeTodayUp
                    : l10n.timeTodayLeft(left!),
                style: zoneTitle,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              lifted
                  ? l10n.timeLiftedHelp(limit)
                  : l10n.timeTodayPlayed(
                      playTimeText(l10n, today.secondsUsed),
                    ),
              style: zoneText,
            ),
            SaveError(visible: saveFailed),
            const SizedBox(height: 12),
            if (lifted)
              WideButton(
                key: const ValueKey('time-use-again'),
                text: l10n.timeUseAgain,
                style: WideButtonStyle.secondary,
                fullTextScale: true,
                onPressed: () =>
                    _change((time) => time.setLimitLifted(lifted: false)),
              )
            else ...[
              WideButton(
                key: const ValueKey('time-add'),
                text: l10n.timeAdd15,
                style: reached
                    ? WideButtonStyle.main
                    : WideButtonStyle.secondary,
                fullTextScale: true,
                onPressed: () => _change((time) => time.addExtraTime()),
              ),
              const SizedBox(height: 8),
              WideButton(
                key: const ValueKey('time-lift'),
                text: l10n.timeLift,
                style: WideButtonStyle.secondary,
                fullTextScale: true,
                onPressed: () =>
                    _change((time) => time.setLimitLifted(lifted: true)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
