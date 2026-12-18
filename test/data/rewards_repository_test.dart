import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/map/debug_menu.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _scarf = CostumeReward(
  id: 'scarf',
  nameVoiceKey: 'uhu.n',
  hintVoiceKey: 'uhu.h',
  rule: StarsRule(2),
);
const _winter = ThemeReward(
  id: 'winter',
  nameVoiceKey: 'uhu.n',
  hintVoiceKey: 'uhu.h',
  rule: DailyRule(1),
);

Future<void> _addDaily(AppDatabase db, String day, {bool done = true}) => db
    .into(db.dailyQuests)
    .insert(
      DailyQuestRow(
        profileId: kDefaultProfileId,
        day: day,
        levelId: 'x',
        completedAt: done ? DateTime(2026) : null,
        updatedAt: DateTime(2026),
      ),
    );

Future<void> _addResult(AppDatabase db) => ProgressRepository(
  db,
).recordCompletion(profileId: kDefaultProfileId, lessonId: 'a', stars: 2);

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.inMemory();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        rewardCatalogProvider.overrideWith(
          (ref) async => RewardCatalog(
            costumes: const [_scarf],
            themes: const [_winter],
          ),
        ),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('seen marks are kept per profile and can repeat', () async {
    final repo = RewardsRepository(db);
    await repo.markSeen('p', [_scarf, _winter]);
    await repo.markSeen('p', [_scarf]);
    await repo.markSeen('p', []);
    await repo.markSeen('q', [_scarf]);
    expect(await repo.watchSeen('p').first, {'costume:scarf', 'theme:winter'});
    await repo.reset('p');
    expect(await repo.watchSeen('p').first, isEmpty);
    expect(await repo.watchSeen('q').first, {'costume:scarf'});
  });

  test('loadProgress counts results and completed days only', () async {
    final repo = RewardsRepository(db);
    final before = await repo.loadProgress(kDefaultProfileId);
    await _addResult(db);
    await _addDaily(db, '2026-12-01');
    await _addDaily(db, '2026-12-02', done: false);
    final after = await repo.loadProgress(kDefaultProfileId);
    expect((after.stars, after.dailyCompleted), (2, 1));
    expect(
      newlyEarned(
        catalog: RewardCatalog(costumes: const [_scarf], themes: [_winter]),
        before: before,
        after: after,
      ),
      [_scarf, _winter],
    );
  });

  test('the overview goes locked → new → earned', () async {
    container.listen(rewardOverviewProvider, (_, _) {});
    Future<RewardState> state() async {
      await pumpEventQueue();
      final o = await container.read(rewardOverviewProvider.future);
      return o.costumes.single.state;
    }

    expect(await state(), RewardState.locked);
    await _addResult(db);
    expect(await state(), RewardState.fresh);
    await container.read(rewardsRepositoryProvider).markSeen(
      kDefaultProfileId,
      [_scarf],
    );
    expect(await state(), RewardState.earned);
  });

  test('worn costume and theme; unknown stored ids fall back', () async {
    container
      ..listen(wornCostumeProvider, (_, _) {})
      ..listen(boardThemeProvider, (_, _) {});
    (String?, String) look() => (
      container.read(wornCostumeProvider)?.id,
      container.read(boardThemeProvider),
    );
    final settings = container.read(settingsRepositoryProvider);
    expect(look(), (null, 'meadow'));
    for (final (costume, theme, expected) in [
      ('scarf', 'winter', ('scarf', 'winter')),
      ('gone', 'gone', (null, 'meadow')),
      (null, null, (null, 'meadow')),
    ]) {
      await settings.setCostume(kDefaultProfileId, costume);
      await settings.setBoardTheme(kDefaultProfileId, theme);
      await pumpEventQueue();
      expect(look(), expected);
    }
  });

  testWidgets('the debug reset clears rewards but not other settings', (
    tester,
  ) async {
    late WidgetRef ref;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, r, _) {
            ref = r;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.runAsync(() async {
      final settings = SettingsRepository(db);
      await settings.setAgeMode(kDefaultProfileId, AgeMode.toddler);
      await settings.setCostume(kDefaultProfileId, 'scarf');
      await settings.setBoardTheme(kDefaultProfileId, 'winter');
      await _addResult(db);
      await _addDaily(db, '2026-12-01');
      await RewardsRepository(db).markSeen(kDefaultProfileId, [_scarf]);

      await DebugActions(ref).resetProgress();

      expect(await db.select(db.lessonResults).get(), isEmpty);
      expect(await db.select(db.dailyQuests).get(), isEmpty);
      expect(await db.select(db.seenRewards).get(), isEmpty);
      expect(
        await settings.load(kDefaultProfileId),
        const StoredSettings(ageMode: AgeMode.toddler),
      );
    });
  });
}
