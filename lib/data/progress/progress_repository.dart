import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Best result of one lesson.
@immutable
class LessonProgress {
  const LessonProgress({
    required this.lessonId,
    required this.bestStars,
    required this.completedAt,
    required this.attempts,
  });

  final String lessonId;

  /// 1–3.
  final int bestStars;
  final DateTime completedAt;

  /// Completions so far.
  final int attempts;

  @override
  bool operator ==(Object other) =>
      other is LessonProgress &&
      other.lessonId == lessonId &&
      other.bestStars == bestStars &&
      other.completedAt == completedAt &&
      other.attempts == attempts;

  @override
  int get hashCode => Object.hash(lessonId, bestStars, completedAt, attempts);
}

/// Lesson results per profile.
class ProgressRepository {
  ProgressRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Results of [profileId] by lesson id; emits on every change.
  Stream<Map<String, LessonProgress>> watch(String profileId) {
    final query = _db.select(_db.lessonResults)
      ..where((r) => r.profileId.equals(profileId));
    return query.watch().map(
      (rows) => {for (final r in rows) r.lessonId: _toProgress(r)},
    );
  }

  /// One-shot read (a plain query, no stream).
  Future<Map<String, LessonProgress>> load(String profileId) async {
    final query = _db.select(_db.lessonResults)
      ..where((r) => r.profileId.equals(profileId));
    final rows = await query.get();
    return {for (final r in rows) r.lessonId: _toProgress(r)};
  }

  /// Records a completion: keeps the best stars, updates `completedAt`,
  /// counts the attempt. [stars] is clamped to 1–3.
  Future<void> recordCompletion({
    required String profileId,
    required String lessonId,
    required int stars,
  }) {
    final s = stars.clamp(1, 3);
    final now = _now();
    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.lessonResults)..where(
                (r) =>
                    r.profileId.equals(profileId) & r.lessonId.equals(lessonId),
              ))
              .getSingleOrNull();
      await _db
          .into(_db.lessonResults)
          .insertOnConflictUpdate(
            LessonResultsCompanion.insert(
              profileId: profileId,
              lessonId: lessonId,
              bestStars: existing == null || s > existing.bestStars
                  ? s
                  : existing.bestStars,
              completedAt: now,
              attempts: Value((existing?.attempts ?? 0) + 1),
              updatedAt: now,
            ),
          );
    });
  }

  /// Debug: marks [lessonIds] completed with 3 stars.
  Future<void> completeAll(String profileId, Iterable<String> lessonIds) =>
      _db.transaction(() async {
        for (final id in lessonIds) {
          await recordCompletion(profileId: profileId, lessonId: id, stars: 3);
        }
      });

  /// Debug: deletes all results of [profileId].
  Future<void> reset(String profileId) => (_db.delete(
    _db.lessonResults,
  )..where((r) => r.profileId.equals(profileId))).go();

  static LessonProgress _toProgress(LessonResultRow r) => LessonProgress(
    lessonId: r.lessonId,
    bestStars: r.bestStars,
    completedAt: r.completedAt,
    attempts: r.attempts,
  );
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(appDatabaseProvider)),
);

/// Results of the default profile (until profiles exist, Stage 7).
final lessonProgressProvider = StreamProvider<Map<String, LessonProgress>>(
  (ref) => ref.watch(progressRepositoryProvider).watch(kDefaultProfileId),
);
