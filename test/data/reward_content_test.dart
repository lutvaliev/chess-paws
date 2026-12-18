import 'dart:convert';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/data/content/reward_parser.dart';
import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/content_fixtures.dart';

Map<String, Object?> _sticker(String id) => {
  'id': id,
  'ageModes': ['toddler', 'junior'],
  'art': {'kind': 'animal', 'id': 'beaver'},
  'nameVoiceKey': 'uhu.n',
  'factVoiceKey': 'uhu.f',
  'hintVoiceKey': 'uhu.h',
  'rule': {
    'type': 'completed',
    'lists': {
      'toddler': ['a_t1', 'a_t2'],
    },
  },
};

Map<String, Object?> _look(String id, Map<String, Object?> rule) => {
  'id': id,
  'nameVoiceKey': 'uhu.n',
  'hintVoiceKey': 'uhu.h',
  'rule': rule,
};

String _file({
  List<Object?>? stickers,
  List<Object?>? costumes,
  List<Object?>? themes,
}) => jsonEncode({
  'schemaVersion': 1,
  'stickers': stickers ?? [_sticker('beaver')],
  'costumes':
      costumes ??
      [
        _look('scarf', {'type': 'stars', 'count': 10}),
      ],
  'themes':
      themes ??
      [
        _look('meadow', {'type': 'always'}),
        _look('winter', {'type': 'daily', 'count': 3}),
      ],
});

void main() {
  test('parses every reward kind and rule type', () {
    final c = parseRewards(_file());
    expect(c.problems, isEmpty);
    final s = c.stickers.single;
    expect(s.key, 'sticker:beaver');
    expect(s.ageModes, AgeMode.values.toSet());
    expect(s.art.kind, StickerArtKind.animal);
    expect(s.art.id, 'beaver');
    expect(s.voiceKeys, {'uhu.n', 'uhu.f', 'uhu.h'});
    expect((s.rule as CompletedRule).lists, {
      AgeMode.toddler: ['a_t1', 'a_t2'],
    });
    expect(c.costumes.single.key, 'costume:scarf');
    expect((c.costumes.single.rule as StarsRule).count, 10);
    expect(c.themes.map((t) => t.key), ['theme:meadow', 'theme:winter']);
    expect(c.themes.first.rule, isA<AlwaysRule>());
    expect((c.themes.last.rule as DailyRule).count, 3);
  });

  group('a broken entry is skipped, the rest stays:', () {
    void Function(Map<String, Object?>) rule(Map<String, Object?> r) =>
        (s) => s['rule'] = r;
    final cases = <String, (void Function(Map<String, Object?>), String)>{
      'no id': ((s) => s.remove('id'), 'id: is required'),
      'bad id': ((s) => s['id'] = 'Big Bear', 'snake_case'),
      'duplicate id': ((s) => s['id'] = 'good', 'duplicate id "good"'),
      'no modes': ((s) => s['ageModes'] = <String>[], 'must not be empty'),
      'unknown mode': ((s) => s['ageModes'] = ['teen'], 'not an age mode'),
      'unknown art': (
        (s) => s['art'] = {'kind': 'car', 'id': 'x'},
        'art.kind: "car" is not one of',
      ),
      'bad voice key': ((s) => s['factVoiceKey'] = 'Fact!', 'uhu.'),
      'no rule': ((s) => s.remove('rule'), 'rule: is required'),
      'unknown rule': (rule({'type': 'random'}), '"random" is not a rule'),
      'zero stars': (rule({'type': 'stars', 'count': 0}), 'out of range'),
      'text count': (
        rule({'type': 'daily', 'count': '3'}),
        'must be an integer',
      ),
      'no lists': (rule({'type': 'completed'}), 'lists: is required'),
      'no mode in lists': (
        rule({'type': 'completed', 'lists': <String, Object?>{}}),
        'at least one age mode',
      ),
      'empty list': (
        rule({
          'type': 'completed',
          'lists': {
            'toddler': ['a'],
            'junior': <String>[],
          },
        }),
        'junior: must not be empty',
      ),
      'list of an unknown mode': (
        rule({
          'type': 'completed',
          'lists': {
            'teen': ['a'],
          },
        }),
        'teen: is not an age mode',
      ),
    };
    for (final MapEntry(key: name, value: (edit, message)) in cases.entries) {
      test(name, () {
        final bad = _sticker('bad');
        edit(bad);
        final c = parseRewards(
          _file(stickers: [_sticker('good'), bad, 'text', _sticker('last')]),
        );
        expect(c.stickers.map((s) => s.id), ['good', 'last']);
        expect(c.problems, hasLength(2));
        expect(
          c.problems.first,
          allOf(contains('stickers[1]'), contains(message)),
        );
        expect(c.costumes, hasLength(1));
      });
    }
  });

  test('an unusable file throws', () {
    for (final text in ['{', '[]', '{"schemaVersion":2}']) {
      expect(() => parseRewards(text), throwsA(isA<ContentException>()));
    }
  });

  test('the loader warns and never throws', () async {
    final warnings = <String>[];
    Future<RewardCatalog> load(Map<String, String> files) {
      warnings.clear();
      return RewardContentRepository(
        StringBundle(files),
        warn: warnings.add,
      ).load();
    }

    const key = RewardContentRepository.rewardsKey;
    expect((await load({key: _file()})).all, hasLength(4));
    expect(warnings, isEmpty);
    expect(
      (await load({
        key: _file(costumes: [1]),
      })).costumes,
      isEmpty,
    );
    expect(warnings, hasLength(1));
    expect((await load({key: '{'})).all, isEmpty);
    expect(warnings, hasLength(1));
    expect((await load({})).all, isEmpty);
    expect(warnings, hasLength(1));
  });

  test('unknown costume and theme ids fall back to none and meadow', () {
    final c = parseRewards(_file());
    expect(c.costume('scarf')!.id, 'scarf');
    expect(c.costume('gone'), isNull);
    expect(c.costume(null), isNull);
    expect(c.themeIdOrDefault('winter'), 'winter');
    expect(c.themeIdOrDefault('gone'), 'meadow');
    expect(c.themeIdOrDefault(null), 'meadow');
    expect(RewardCatalog().themeIdOrDefault('winter'), 'meadow');
  });
}
