import 'dart:math' as math;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/progress_summary.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/parent_zone/duration_text.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

/// `/grown-ups/progress` (docs/ux/parent_zone.md §4).
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(progressSummaryProvider);
    final days = ref.watch(usageHistoryProvider);
    final lines = ref.watch(voiceLinesProvider);
    final progress = summary.value;
    final week = days.value;
    final Widget content;
    if (progress != null && week != null && lines.hasValue) {
      content = _Progress(progress: progress, days: week, lines: lines.value!);
    } else if (summary.hasError || days.hasError) {
      content = _LoadError(
        onRetry: () => ref
          ..invalidate(contentCatalogProvider)
          ..invalidate(minigameContentProvider)
          ..invalidate(lessonProgressProvider)
          ..invalidate(usageHistoryProvider),
      );
    } else {
      content = const Padding(
        padding: EdgeInsets.only(top: 80),
        child: WaitingUhu(emptyAtFirst: true),
      );
    }
    return ZoneScaffold(title: l10n.zoneProgress, child: content);
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        const SizedBox(height: 24),
        const UhuView(size: 96),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.zoneLoadError,
            textAlign: TextAlign.center,
            style: zoneText,
          ),
        ),
        const SizedBox(height: 20),
        WideButton(
          key: const ValueKey('progress-retry'),
          text: l10n.retryButtonLabel,
          icon: const Icon(Icons.refresh_rounded, size: 28),
          fullTextScale: true,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.progress,
    required this.days,
    required this.lines,
  });

  final ProgressSummary progress;

  /// Today first.
  final List<DayUsage> days;
  final VoiceLines lines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final levels = progress.levelsCompleted;
    final hasTime = days.any((d) => d.secondsUsed > 0);
    String name(TopicSummary topic) => topicName(topic, lines, l10n, lang);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (levels == 0)
          ..._empty(l10n)
        else ...[
          _Tiles(levels: levels, stars: progress.stars),
          ChoiceHeading(l10n.progressPractice),
          ..._practice(l10n, name),
          ChoiceHeading(l10n.progressTopics),
          _Rows([
            for (final topic in progress.topics)
              if (topic.completedCount > 0)
                _TopicRow(
                  key: ValueKey('topic-${topic.id}'),
                  name: name(topic),
                  done: topic.completedCount,
                  total: topic.levels.length,
                ),
          ]),
        ],
        if (levels > 0 || hasTime) ...[
          ChoiceHeading(l10n.progressTime),
          _Week(days: days),
        ],
        if (progress.hasOtherModeResults)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              l10n.progressOtherMode(switch (progress.mode) {
                AgeMode.toddler => l10n.playgroundAgeToddler,
                AgeMode.junior => l10n.playgroundAgeJunior,
              }),
              style: zoneSmallText,
            ),
          ),
      ],
    );
  }

  List<Widget> _empty(AppLocalizations l10n) => [
    const SizedBox(height: 16),
    const Center(child: UhuView(size: 96)),
    const SizedBox(height: 16),
    Semantics(
      header: true,
      child: Text(
        l10n.progressEmptyTitle,
        textAlign: TextAlign.center,
        style: zoneTitle.copyWith(fontSize: 22),
      ),
    ),
    const SizedBox(height: 8),
    Text(l10n.progressEmptyText, textAlign: TextAlign.center, style: zoneText),
  ];

  List<Widget> _practice(
    AppLocalizations l10n,
    String Function(TopicSummary) name,
  ) {
    if (progress.mode == AgeMode.toddler) {
      return [Text(l10n.progressPracticeToddler, style: zoneText)];
    }
    final topics = topicsToPractice(progress);
    if (topics.isEmpty) {
      return [Text(l10n.progressPracticeNone, style: zoneText)];
    }
    return [
      _Rows([
        for (final topic in topics)
          Align(
            key: ValueKey('practice-${topic.id}'),
            alignment: Alignment.centerLeft,
            child: Text(name(topic), style: _rowText),
          ),
      ]),
      const SizedBox(height: 8),
      Text(l10n.progressPracticeHint, style: zoneText),
    ];
  }
}

const _rowText = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w700,
  color: ForestPalette.ink,
);

/// The spoken title as a name on a list.
String topicName(
  TopicSummary topic,
  VoiceLines lines,
  AppLocalizations l10n,
  String lang,
) {
  final key = topic.titleVoiceKey;
  if (key == null) return l10n.albumGroupRivals;
  final text = lines.text(key, lang) ?? '';
  return topic.kind == TopicKind.minigame
      ? text.replaceFirst(RegExp(r'\s*!$'), '')
      : text;
}

/// Two numbers side by side, under each other when a label is too long.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.levels, required this.stars});

  final int levels;
  final int stars;

  static const double _padding = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.progressLevels(levels), l10n.progressStars(stars)];
    Widget tile(int i) => MergeSemantics(
      child: Container(
        key: ValueKey(i == 0 ? 'progress-levels' : 'progress-stars'),
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(_padding),
        decoration: BoxDecoration(
          color: ForestPalette.sage,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (i == 1) ...[
                  const ExcludeSemantics(
                    child: CustomPaint(
                      size: Size.square(26),
                      painter: _StarPainter(),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  '${i == 0 ? levels : stars}',
                  style: zoneTitle.copyWith(fontSize: 28),
                ),
              ],
            ),
            Text(labels[i], textAlign: TextAlign.center, style: zoneSmallText),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, c) {
        final room = (c.maxWidth - 10) / 2 - 2 * _padding;
        final fits = labels.every(
          (label) =>
              longestWordWidth(context, label, zoneSmallText) <= room &&
              _lines(context, label, room) <= 2,
        );
        return fits
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Expanded(child: tile(0)),
                    Expanded(child: tile(1)),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [tile(0), tile(1)],
              );
      },
    );
  }

  static int _lines(BuildContext context, String text, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(zoneSmallText),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = StarPainter.starPath((Offset.zero & size).deflate(1));
    canvas
      ..drawPath(path, Paint()..color = ForestPalette.starFill)
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => false;
}

/// Rows of at least 48 pt with thin lines between them.
class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, row) in rows.indexed)
        Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: i == 0
              ? null
              : const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: ForestPalette.cardEdge),
                  ),
                ),
          child: row,
        ),
    ],
  );
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.name,
    required this.done,
    required this.total,
    super.key,
  });

  final String name;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = l10n.progressTopicCount(done, total);
    return Semantics(
      label: l10n.progressTopicLabel(name, done, total),
      excludeSemantics: true,
      child: _SpreadRow(name: name, value: count),
    );
  }
}

/// A name on the left and a value on the right; the value goes below when
/// there is no room for both.
class _SpreadRow extends StatelessWidget {
  const _SpreadRow({required this.name, required this.value});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final valueWidth = _width(context, value, zoneText);
      final fits =
          longestWordWidth(context, name, _rowText) + valueWidth + 12 <=
          c.maxWidth;
      final children = [
        Text(name, style: _rowText),
        Text(value, style: zoneText),
      ];
      return fits
          ? Row(
              children: [
                Expanded(child: children.first),
                const SizedBox(width: 12),
                children.last,
              ],
            )
          : Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            );
    },
  );
}

/// Width of [text] on one line.
double _width(BuildContext context, String text, TextStyle style) =>
    longestWordWidth(context, text.replaceAll(' ', '\u00A0'), style);

/// Play time of the last seven days.
class _Week extends StatelessWidget {
  const _Week({required this.days});

  final List<DayUsage> days;

  /// A full bar stands for at least this much.
  static const int _leastFullBar = 30 * 60;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = days.fold(0, (sum, d) => sum + d.secondsUsed);
    final longest = days.fold(
      _leastFullBar,
      (most, d) => math.max(most, d.secondsUsed),
    );
    final names = [
      for (final (i, day) in days.indexed)
        i == 0 ? l10n.progressToday : _weekday(context, day.day),
    ];
    final nameWidth = names
        .map((name) => longestWordWidth(context, name, _rowText))
        .reduce(math.max);
    final timeWidth = days
        .map(
          (d) => _width(context, playTimeText(l10n, d.secondsUsed), zoneText),
        )
        .reduce(math.max);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.progressWeekTotal(playTimeText(l10n, total)),
          style: zoneText,
        ),
        LayoutBuilder(
          builder: (context, c) {
            final least = nameWidth + timeWidth + 2;
            // The bars begin at the same place in every language.
            final column = math.max(nameWidth + 1, c.maxWidth * 0.38);
            final rest = c.maxWidth - column - timeWidth - 26;
            return _Rows([
              for (final (i, day) in days.indexed)
                _DayRow(
                  key: ValueKey('day-$i'),
                  name: names[i],
                  seconds: day.secondsUsed,
                  share: day.secondsUsed / longest,
                  nameWidth: rest < 40 ? nameWidth + 1 : column,
                  barWidth: scale > 1.3 || rest < 40
                      ? 0
                      : math.min(rest, c.maxWidth * 0.27),
                  under: scale > 1.3 || least + 12 > c.maxWidth,
                ),
            ]);
          },
        ),
      ],
    );
  }

  /// A capital letter at the start, as at the start of any row.
  static String _weekday(BuildContext context, String day) {
    final lang = Localizations.localeOf(context).languageCode;
    final date = DateTime.fromMillisecondsSinceEpoch(
      calendarDayNumber(day) * Duration.millisecondsPerDay,
      isUtc: true,
    );
    final name = DateFormat.EEEE(lang).format(date);
    final first = name.substring(0, 1);
    final capital = lang == 'az' && first == 'i' ? 'İ' : first.toUpperCase();
    return '$capital${name.substring(1)}';
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.name,
    required this.seconds,
    required this.share,
    required this.nameWidth,
    required this.barWidth,
    required this.under,
    super.key,
  });

  final String name;
  final int seconds;

  /// Part of the full bar.
  final double share;
  final double nameWidth;

  /// 0 = no bar.
  final double barWidth;

  /// The time stands below the day.
  final bool under;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final time = playTimeText(l10n, seconds);
    final shown = seconds == 0 ? '–' : time;
    final nameText = Text(name, style: _rowText);
    final timeText = Text(shown, style: zoneText, textAlign: TextAlign.end);
    return Semantics(
      label: '$name, $time',
      excludeSemantics: true,
      child: under
          ? Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [nameText, timeText],
              ),
            )
          : Row(
              children: [
                SizedBox(width: nameWidth, child: nameText),
                if (barWidth > 0) ...[
                  const SizedBox(width: 12),
                  SizedBox(
                    width: barWidth,
                    child: _Bar(share: share),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(child: timeText),
              ],
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: SizedBox(
      height: 10,
      child: ColoredBox(
        color: ForestPalette.sage,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: share.clamp(0.0, 1.0),
          child: const ColoredBox(color: ForestPalette.playGreen),
        ),
      ),
    ),
  );
}
