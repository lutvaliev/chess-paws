import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/progress_summary.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentCatalog catalog;
  late MinigameContent minigames;

  setUpAll(() async {
    catalog = await ContentRepository(rootBundle).load();
    minigames = await MinigameRepository(rootBundle).load();
  });

  /// id → (best stars, attempts).
  ProgressSummary summary(
    Map<String, (int, int)> results, {
    AgeMode mode = AgeMode.junior,
  }) => summarizeProgress(
    catalog: catalog,
    minigames: minigames,
    mode: mode,
    results: {
      for (final MapEntry(key: id, value: (stars, attempts)) in results.entries)
        id: LessonProgress(
          lessonId: id,
          bestStars: stars,
          completedAt: DateTime(2026),
          attempts: attempts,
        ),
    },
  );

  List<String> practice(Map<String, (int, int)> results) => [
    for (final t in topicsToPractice(summary(results))) t.id,
  ];

  test('counts the current mode with opponents, not unknown ids', () {
    final s = summary({
      'bunny_j1': (2, 1),
      'carrots_j1': (3, 4),
      'play_wolf': (3, 1),
      'board_t1': (3, 1),
      'gone': (3, 1),
    });
    expect(s.levelsCompleted, 3);
    expect(s.stars, 8);
    expect(s.hasOtherModeResults, isTrue);
    expect(s.topics.last.kind, TopicKind.opponents);
    expect(s.topics.last.levels, hasLength(4));
    final bunny = s.topics.firstWhere((t) => t.id == 'bunny');
    expect((bunny.completedCount, bunny.levels.length), (1, 3));

    final toddler = summary({'board_t1': (3, 1)}, mode: AgeMode.toddler);
    expect(toddler.levelsCompleted, 1);
    expect(toddler.hasOtherModeResults, isFalse);
    expect(
      toddler.topics.map((t) => t.kind),
      everyElement(isNot(TopicKind.opponents)),
    );
    expect(summary({}).levelsCompleted, 0);
  });

  test('points per level', () {
    for (final (stars, attempts, points) in [
      (1, 1, 2),
      (1, 5, 2),
      (2, 2, 1),
      (2, 1, 0),
      (3, 1, 0),
      (3, 20, 0),
    ]) {
      expect(
        LevelSummary(
          id: 'x',
          bestStars: stars,
          attempts: attempts,
        ).practicePoints,
        points,
        reason: '$stars stars, $attempts attempts',
      );
    }
    expect(const LevelSummary(id: 'x').practicePoints, 0);
  });

  test('the example of the spec', () {
    final hide = minigames.levels['hide_j1']!.gameId;
    expect(
      practice({
        'hide_j1': (2, 2),
        'beaver_j1': (2, 1),
        'bunny_j1': (1, 1),
        'bunny_j2': (2, 3),
      }),
      ['bunny', hide],
    );
  });

  test('at most three; equal points in content order', () {
    final carrots = minigames.levels['carrots_j1']!.gameId;
    expect(
      practice({
        carrots: (1, 1),
        'carrots_j1': (1, 1),
        'beaver_j1': (2, 2),
        'bunny_j1': (2, 2),
        'board_j1': (2, 2),
      }),
      [carrots, 'board', 'bunny'],
    );
  });

  test('never in the 3-5 mode', () {
    final s = summary({'bunny_t1': (1, 9)}, mode: AgeMode.toddler);
    expect(topicsToPractice(s), isEmpty);
  });
}
