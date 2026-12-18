import 'dart:convert';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/content_fixtures.dart';

Map<String, Object?> _quest(String id, {String mode = 'toddler'}) => {
  'levelId': id,
  'ageModes': [mode],
  'requires': ['board_t1'],
};

String _catalog(List<Object?> quests) =>
    jsonEncode({'schemaVersion': 1, 'quests': quests});

void main() {
  test('broken entries are skipped with a problem each', () {
    final problems = <String>[];
    final entries = parseDailyEntries(
      _catalog([
        _quest('a'),
        {..._quest('b')}..remove('requires'),
        {..._quest('c'), 'ageModes': <String>[]},
        {..._quest('../d')},
        _quest('a'),
        7,
        {..._quest('e'), 'requires': <String>[]},
      ]),
      problems: problems,
    );
    expect(entries.map((e) => e.levelId), ['a', 'e']);
    expect(entries.first.requires, {'board_t1'});
    expect(entries.last.requires, isEmpty);
    expect(problems, hasLength(5));
    expect(problems.first, contains('quests[1].requires'));
  });

  test('an unusable catalog throws from the parser', () {
    for (final text in ['', '[]', '{"schemaVersion":1}']) {
      expect(
        () => parseDailyEntries(text, problems: []),
        throwsA(isA<ContentException>()),
      );
    }
  });

  group('loader', () {
    final warnings = <String>[];
    setUp(warnings.clear);

    Future<DailyContent> load(Map<String, String> files) =>
        DailyContentRepository(StringBundle(files), warn: warnings.add).load();

    test('keeps only entries with a playable matching level', () async {
      final content = await load({
        DailyContentRepository.catalogKey: _catalog([
          for (final id in [
            'good',
            'missing',
            'broken',
            'other_id',
            'other_game',
            'other_mode',
          ])
            _quest(id),
        ]),
        for (final (id, level) in [
          ('good', dailyLevelJson('good')),
          ('broken', dailyLevelJson('broken')..remove('carrots')),
          ('other_id', dailyLevelJson('good')),
          ('other_game', dailyLevelJson('other_game')..['gameId'] = 'hide'),
          ('other_mode', dailyLevelJson('other_mode', mode: 'junior')),
        ])
          DailyContentRepository.levelKey(id): jsonEncode(level),
      });
      expect(content.entries.map((e) => e.levelId), ['good']);
      expect(content.levels.keys, ['good']);
      expect(content.problems, hasLength(5));
      expect(warnings, hasLength(5));
      expect(content.levelFor('good', AgeMode.toddler)!.id, 'good');
      expect(content.levelFor('good', AgeMode.junior), isNull);
      expect(content.levelFor('missing', AgeMode.toddler), isNull);
    });

    test('a missing or unreadable catalog gives no quests', () async {
      for (final files in <Map<String, String>>[
        {},
        {DailyContentRepository.catalogKey: '{'},
      ]) {
        warnings.clear();
        expect((await load(files)).entries, isEmpty);
        expect(warnings, hasLength(1));
      }
    });
  });
}
