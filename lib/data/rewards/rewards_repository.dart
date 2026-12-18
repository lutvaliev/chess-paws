import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_evaluation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/content/reward_models.dart';
export 'package:chess_paws/data/rewards/reward_evaluation.dart';

/// Seen marks per profile, and the progress the reward rules need.
class RewardsRepository {
  RewardsRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// `Reward.key`s already looked at; emits on every change.
  Stream<Set<String>> watchSeen(String profileId) {
    final query = _db.select(_db.seenRewards)
      ..where((r) => r.profileId.equals(profileId));
    return query.watch().map((rows) => {for (final r in rows) r.rewardId});
  }

  /// Marks [rewards] as looked at (removes the "new" mark).
  Future<void> markSeen(String profileId, Iterable<Reward> rewards) {
    final now = _now();
    return _db.batch(
      (b) => b.insertAllOnConflictUpdate(_db.seenRewards, [
        for (final r in rewards)
          SeenRewardsCompanion.insert(
            profileId: profileId,
            rewardId: r.key,
            updatedAt: now,
          ),
      ]),
    );
  }

  /// Progress as stored right now. For the reveal, load it before and after
  /// the result is recorded and compare with [newlyEarned].
  Future<RewardProgress> loadProgress(String profileId) async => RewardProgress(
    results: await ProgressRepository(_db).load(profileId),
    dailyCompleted: (await DailyQuestRepository(
      _db,
    ).load(profileId)).completedCount,
  );

  /// Debug: every earned reward is "new" again.
  Future<void> reset(String profileId) => (_db.delete(
    _db.seenRewards,
  )..where((r) => r.profileId.equals(profileId))).go();
}

final rewardsRepositoryProvider = Provider<RewardsRepository>(
  (ref) => RewardsRepository(ref.watch(appDatabaseProvider)),
);

/// Seen reward keys of the default profile.
final seenRewardsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(rewardsRepositoryProvider).watchSeen(kDefaultProfileId),
);

/// Stickers, costumes and themes of the default profile with their states.
final rewardOverviewProvider = FutureProvider<RewardOverview>((ref) async {
  final catalog = await ref.watch(rewardCatalogProvider.future);
  final results = await ref.watch(lessonProgressProvider.future);
  final daily = await ref.watch(dailyRecordsProvider.future);
  final seen = await ref.watch(seenRewardsProvider.future);
  final mode = await ref.watch(
    storedSettingsProvider.selectAsync((s) => s.ageMode),
  );
  return evaluateRewards(
    catalog: catalog,
    progress: RewardProgress(
      results: results,
      dailyCompleted: daily.completedCount,
    ),
    seen: seen,
    mode: mode,
  );
});

/// The costume being worn; `null` = none (also while loading, or when the
/// stored id is unknown).
final wornCostumeProvider = Provider<CostumeReward?>((ref) {
  final id = ref.watch(
    storedSettingsProvider.select((s) => s.value?.costumeId),
  );
  return ref.watch(rewardCatalogProvider).value?.costume(id);
});

/// Id of the board theme; [kDefaultBoardTheme] while loading or when the
/// stored id is unknown.
final boardThemeProvider = Provider<String>((ref) {
  final id = ref.watch(
    storedSettingsProvider.select((s) => s.value?.boardThemeId),
  );
  return ref.watch(rewardCatalogProvider).value?.themeIdOrDefault(id) ??
      kDefaultBoardTheme;
});
