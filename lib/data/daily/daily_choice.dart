/// Which daily quest a day gets (D-026). Pure and deterministic.
library;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:flutter/foundation.dart';

/// The stored quest of one day.
@immutable
class DailyRecord {
  const DailyRecord({
    required this.day,
    required this.levelId,
    this.completedAt,
  });

  /// Local calendar day, `YYYY-MM-DD`.
  final String day;
  final String levelId;

  /// First completion on that day, if any.
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;
}

extension DailyRecords on Iterable<DailyRecord> {
  /// Number of completed daily quests.
  int get completedCount => where((r) => r.isCompleted).length;
}

/// Picks the entry for [day], or `null` if none fits yet.
///
/// Only entries of [mode] whose required lessons are in [completedLessons]
/// count. Levels never offered come first, rotated by the day; then the
/// level offered longest ago. Whether the child played or skipped a quest
/// makes no difference, so a skipped one waits for its turn too. The row of
/// [day] itself is ignored: choosing again on one day gives the same level.
DailyEntry? chooseDailyQuest({
  required String day,
  required AgeMode mode,
  required List<DailyEntry> entries,
  required Set<String> completedLessons,
  required Iterable<DailyRecord> history,
}) {
  final pool = [
    for (final e in entries)
      if (e.ageModes.contains(mode) && completedLessons.containsAll(e.requires))
        e,
  ];
  if (pool.isEmpty) return null;

  // Last day each level was offered. Days after today (the clock was moved
  // back) count as long ago, so they cannot hold a level back for years.
  final lastOffered = <String, String>{};
  for (final r in history) {
    if (r.day == day) continue;
    final offered = r.day.compareTo(day) > 0 ? '' : r.day;
    final known = lastOffered[r.levelId];
    if (known == null || offered.compareTo(known) > 0) {
      lastOffered[r.levelId] = offered;
    }
  }

  final neverOffered = [
    for (final e in pool)
      if (!lastOffered.containsKey(e.levelId)) e,
  ];
  if (neverOffered.isNotEmpty) {
    return neverOffered[calendarDayNumber(day) % neverOffered.length];
  }
  return pool.reduce(
    (a, b) =>
        lastOffered[b.levelId]!.compareTo(lastOffered[a.levelId]!) < 0 ? b : a,
  );
}
