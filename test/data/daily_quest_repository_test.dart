import 'dart:convert';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/content_fixtures.dart';

DailyContent _content(Map<String, AgeMode> levels) => DailyContent(
  entries: [
    for (final MapEntry(:key, :value) in levels.entries)
      DailyEntry(levelId: key, ageModes: {value}),
  ],
  levels: {
    for (final MapEntry(:key, :value) in levels.entries)
      key: parseMinigameLevel(
        jsonEncode(dailyLevelJson(key, mode: value.name)),
        source: key,
      ),
  },
);

final DailyContent _all = _content({
  't1': AgeMode.toddler,
  't2': AgeMode.toddler,
  'j1': AgeMode.junior,
  'j2': AgeMode.junior,
});

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late DateTime clock;
  late DailyQuestRepository repo;

  setUp(() {
    db = AppDatabase.inMemory();
    clock = DateTime(2026, 12, 18, 10);
    repo = DailyQuestRepository(db, now: () => clock);
  });
  tearDown(() => db.close());

  Future<DailyQuest?> quest({
    String day = '2026-12-18',
    AgeMode mode = AgeMode.toddler,
    DailyContent? content,
    String profileId = 'p',
  }) => repo.questFor(
    profileId: profileId,
    day: day,
    mode: mode,
    content: content ?? _all,
    completedLessons: const {},
  );

  test('the choice is stored and stays the same all day', () async {
    final first = (await quest())!;
    expect((await repo.load('p')).single.levelId, first.level.id);
    // New content would change a fresh choice, not the stored one.
    final more = _content({
      for (var i = 0; i < 5; i++) 'x$i': AgeMode.toddler,
      't1': AgeMode.toddler,
      't2': AgeMode.toddler,
    });
    expect(await quest(content: more), first);
    expect(await repo.load('p'), hasLength(1));
    expect(await repo.load('other'), isEmpty);
  });

  test('skipping every day goes through the whole pool', () async {
    final content = _content({
      for (var i = 0; i < 5; i++) 'x$i': AgeMode.toddler,
    });
    final offered = [
      for (var i = 10; i < 20; i++)
        (await quest(day: '2026-12-$i', content: content))!.level.id,
    ];
    expect(offered.take(5).toSet(), hasLength(5));
    expect(offered.skip(5), offered.take(5));
    expect((await repo.load('p')).completedCount, 0);
  });

  test('completed once; a replay changes nothing; no stars', () async {
    final q = (await quest())!;
    expect(q.isCompleted, isFalse);
    expect(await repo.markCompleted('p', q), isTrue);
    clock = clock.add(const Duration(hours: 1));
    expect(await repo.markCompleted('p', q), isFalse);
    final record = (await repo.load('p')).single;
    expect(record.completedAt, DateTime(2026, 12, 18, 10));
    expect((await quest())!.isCompleted, isTrue);
    expect((await repo.load('p')).completedCount, 1);
    expect(await ProgressRepository(db).load('p'), isEmpty);
  });

  test('a level that is gone is replaced', () async {
    final first = (await quest())!;
    final rest = first.level.id == 't1' ? 't2' : 't1';
    final content = _content({rest: AgeMode.toddler});
    expect((await quest(content: content))!.level.id, rest);
    expect((await repo.load('p')).single.levelId, rest);
  });

  test('nothing fits: null, and the stored day stays', () async {
    expect(await quest(content: const DailyContent()), isNull);
    expect(await repo.load('p'), isEmpty);
    final q = (await quest())!;
    await repo.markCompleted('p', q);
    expect(await quest(content: const DailyContent()), isNull);
    expect((await repo.load('p')).completedCount, 1);
  });

  test('age mode switch before completion chooses again', () async {
    await quest();
    final junior = (await quest(mode: AgeMode.junior))!;
    expect(junior.level.ageModes, {AgeMode.junior});
    expect((await repo.load('p')).single.levelId, junior.level.id);
  });

  test('age mode switch after completion keeps the completion', () async {
    final q = (await quest())!;
    await repo.markCompleted('p', q);
    final junior = (await quest(mode: AgeMode.junior))!;
    expect(junior.level.ageModes, {AgeMode.junior});
    expect(junior.isCompleted, isTrue, reason: 'the day already counts');
    expect(await quest(mode: AgeMode.junior), junior);
    expect(await repo.markCompleted('p', junior), isFalse);
    final record = (await repo.load('p')).single;
    expect(record.levelId, q.level.id, reason: 'what was really played');
    expect((await quest())!.level.id, q.level.id);
  });

  test('finished after midnight counts for the day it was opened', () async {
    final q = (await quest())!;
    clock = DateTime(2026, 12, 19, 0, 1);
    await quest(day: '2026-12-19');
    expect(await repo.markCompleted('p', q), isTrue);
    final records = await repo.load('p');
    expect(records.map((r) => (r.day, r.isCompleted)), [
      ('2026-12-18', true),
      ('2026-12-19', false),
    ]);
  });

  test('clock moved back: nothing is removed, old days come back', () async {
    final q = (await quest())!;
    await repo.markCompleted('p', q);
    await quest(day: '2026-12-10');
    expect((await repo.load('p')).completedCount, 1);
    expect(await quest(), isA<DailyQuest>());
    expect((await quest())!.isCompleted, isTrue);
  });

  test('reset clears one profile', () async {
    await quest();
    await quest(profileId: 'other');
    await repo.reset('p');
    expect(await repo.load('p'), isEmpty);
    expect(await repo.load('other'), hasLength(1));
  });

  group('dailyQuestProvider', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => clock),
          dailyContentProvider.overrideWith((ref) async => _all),
        ],
      )..listen(dailyQuestProvider, (_, _) {});
      addTearDown(container.dispose);
    });

    Future<DailyQuest> settled() async {
      await pumpEventQueue();
      final quest = await container.read(dailyQuestProvider.future);
      return quest!;
    }

    test('refresh after midnight gives the new day', () async {
      clock = DateTime(2026, 12, 18, 23, 59);
      final before = await settled();
      expect(before.day, '2026-12-18');
      clock = DateTime(2026, 12, 19);
      expect((await settled()).day, '2026-12-18', reason: 'no change midway');
      container.read(currentDayProvider.notifier).refresh();
      final after = await settled();
      expect(after.day, '2026-12-19');
      expect(after.level.id, isNot(before.level.id));
    });

    test('resuming the app gives the new day', () async {
      await settled();
      clock = DateTime(2026, 12, 20, 8);
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect((await settled()).day, '2026-12-20');
    });

    test('follows completion, age mode and reset', () async {
      final repository = container.read(dailyQuestRepositoryProvider);
      final q = await settled();
      expect(q.level.ageModes, {AgeMode.junior});
      await repository.markCompleted(kDefaultProfileId, q);
      expect((await settled()).isCompleted, isTrue);
      await repository.reset(kDefaultProfileId);
      expect((await settled()).isCompleted, isFalse);
      await container
          .read(settingsRepositoryProvider)
          .setAgeMode(kDefaultProfileId, AgeMode.toddler);
      expect((await settled()).level.ageModes, {AgeMode.toddler});
    });
  });
}
