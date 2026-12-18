import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/daily/daily_choice.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/daily/daily_choice.dart';

/// The quest of one day, ready to play.
@immutable
class DailyQuest {
  const DailyQuest({
    required this.day,
    required this.level,
    required this.isCompleted,
  });

  /// Local calendar day the quest belongs to, `YYYY-MM-DD`.
  final String day;
  final MinigameLevel level;

  /// The day already counts; the quest may still be replayed.
  final bool isCompleted;

  @override
  bool operator ==(Object other) =>
      other is DailyQuest &&
      other.day == day &&
      other.level.id == level.id &&
      other.isCompleted == isCompleted;

  @override
  int get hashCode => Object.hash(day, level.id, isCompleted);
}

/// Daily quests per profile. Daily levels give no stars: nothing here
/// touches `LessonResults`.
class DailyQuestRepository {
  DailyQuestRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// All stored days, oldest first; emits on every change.
  Stream<List<DailyRecord>> watch(String profileId) =>
      _query(profileId).watch().map(_toRecords);

  /// One-shot read (a plain query, no stream).
  Future<List<DailyRecord>> load(String profileId) async =>
      _toRecords(await _query(profileId).get());

  /// The quest of [day]: the stored one if its level still exists and fits
  /// [mode], else a new choice, which is stored. `null` if no level fits.
  ///
  /// A day already completed keeps its row as it is: the new choice is only
  /// returned (as completed), so the history stays true.
  Future<DailyQuest?> questFor({
    required String profileId,
    required String day,
    required AgeMode mode,
    required DailyContent content,
    required Set<String> completedLessons,
  }) => _db.transaction(() async {
    final history = await load(profileId);
    final stored = history.where((r) => r.day == day).firstOrNull;
    final isCompleted = stored?.isCompleted ?? false;
    final storedLevel = stored == null
        ? null
        : content.levelFor(stored.levelId, mode);
    if (storedLevel != null) {
      return DailyQuest(day: day, level: storedLevel, isCompleted: isCompleted);
    }
    final choice = chooseDailyQuest(
      day: day,
      mode: mode,
      entries: content.entries,
      completedLessons: completedLessons,
      history: history,
    );
    if (choice == null) return null;
    if (!isCompleted) {
      await _db
          .into(_db.dailyQuests)
          .insertOnConflictUpdate(
            DailyQuestsCompanion.insert(
              profileId: profileId,
              day: day,
              levelId: choice.levelId,
              updatedAt: _now(),
            ),
          );
    }
    return DailyQuest(
      day: day,
      level: content.levels[choice.levelId]!,
      isCompleted: isCompleted,
    );
  });

  /// Counts [quest] for its own day, even if midnight has passed since it
  /// was opened. Only the first completion of a day is stored; returns
  /// whether this was it.
  Future<bool> markCompleted(String profileId, DailyQuest quest) =>
      _db.transaction(() async {
        final history = await load(profileId);
        if (history.any((r) => r.day == quest.day && r.isCompleted)) {
          return false;
        }
        final now = _now();
        await _db
            .into(_db.dailyQuests)
            .insertOnConflictUpdate(
              DailyQuestsCompanion.insert(
                profileId: profileId,
                day: quest.day,
                levelId: quest.level.id,
                completedAt: Value(now),
                updatedAt: now,
              ),
            );
        return true;
      });

  /// Debug: deletes all daily quests of [profileId].
  Future<void> reset(String profileId) => (_db.delete(
    _db.dailyQuests,
  )..where((q) => q.profileId.equals(profileId))).go();

  SimpleSelectStatement<$DailyQuestsTable, DailyQuestRow> _query(
    String profileId,
  ) => _db.select(_db.dailyQuests)
    ..where((q) => q.profileId.equals(profileId))
    ..orderBy([(q) => OrderingTerm.asc(q.day)]);

  static List<DailyRecord> _toRecords(List<DailyQuestRow> rows) => [
    for (final r in rows)
      DailyRecord(day: r.day, levelId: r.levelId, completedAt: r.completedAt),
  ];
}

final dailyQuestRepositoryProvider = Provider<DailyQuestRepository>(
  (ref) => DailyQuestRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Stored daily quests of the default profile.
final dailyRecordsProvider = StreamProvider<List<DailyRecord>>(
  (ref) => ref.watch(dailyQuestRepositoryProvider).watch(kDefaultProfileId),
);

/// Today's quest of the default profile; `null` = nothing to offer yet.
///
/// Changes to the new day when the app resumes or when a screen calls
/// `ref.read(currentDayProvider.notifier).refresh()`.
final dailyQuestProvider = FutureProvider<DailyQuest?>((ref) async {
  final day = ref.watch(currentDayProvider);
  final repository = ref.watch(dailyQuestRepositoryProvider);
  final content = await ref.watch(dailyContentProvider.future);
  final results = await ref.watch(lessonProgressProvider.future);
  // Read again when a quest is completed or the progress is erased.
  await ref.watch(dailyRecordsProvider.future);
  final mode = await ref.watch(
    storedSettingsProvider.selectAsync((s) => s.ageMode),
  );
  return repository.questFor(
    profileId: kDefaultProfileId,
    day: day,
    mode: mode,
    content: content,
    completedLessons: results.keys.toSet(),
  );
});
