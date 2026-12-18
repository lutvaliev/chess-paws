/// Parsing of `rewards.json` (docs/content/REWARDS_SCHEMA.md v1).
library;

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart'
    show ContentException;
import 'package:chess_paws/data/content/json_fields.dart';
import 'package:chess_paws/data/content/reward_models.dart';

/// Parses `rewards.json`. A broken or duplicate entry is skipped and named
/// in [RewardCatalog.problems]; a [ContentException] is thrown only when the
/// file as a whole is unusable.
RewardCatalog parseRewards(String json, {String source = 'rewards.json'}) {
  final root = JsonFields.root(json, source)..schemaVersion();
  final problems = <String>[];

  List<T> section<T extends Reward>(
    String key,
    T Function(JsonFields entry) parse,
  ) {
    final rewards = <T>[];
    final ids = <String>{};
    for (final item in root.list(key)) {
      try {
        final entry = item.obj('');
        final reward = parse(entry);
        if (!ids.add(reward.id)) {
          entry.fail('id', 'duplicate id "${reward.id}"');
        }
        rewards.add(reward);
      } on ContentException catch (e) {
        problems.add(e.toString());
      }
    }
    return rewards;
  }

  return RewardCatalog(
    stickers: section('stickers', _parseSticker),
    costumes: section(
      'costumes',
      (c) => CostumeReward(
        id: c.id('id'),
        nameVoiceKey: c.voiceKey('nameVoiceKey'),
        hintVoiceKey: c.voiceKey('hintVoiceKey'),
        rule: _parseRule(c.obj('rule')),
      ),
    ),
    themes: section(
      'themes',
      (t) => ThemeReward(
        id: t.id('id'),
        nameVoiceKey: t.voiceKey('nameVoiceKey'),
        hintVoiceKey: t.voiceKey('hintVoiceKey'),
        rule: _parseRule(t.obj('rule')),
      ),
    ),
    problems: problems,
  );
}

StickerReward _parseSticker(JsonFields s) {
  final art = s.obj('art');
  return StickerReward(
    id: s.id('id'),
    ageModes: s.ageModes('ageModes'),
    art: StickerArt(
      art.enumValue('kind', StickerArtKind.values),
      art.string('id'),
    ),
    nameVoiceKey: s.voiceKey('nameVoiceKey'),
    factVoiceKey: s.voiceKey('factVoiceKey'),
    hintVoiceKey: s.voiceKey('hintVoiceKey'),
    rule: _parseRule(s.obj('rule')),
  );
}

RewardRule _parseRule(JsonFields r) {
  final type = r.string('type');
  return switch (type) {
    'completed' => CompletedRule(_parseLists(r.obj('lists'))),
    'stars' => StarsRule(r.integer('count', min: 1)),
    'daily' => DailyRule(r.integer('count', min: 1)),
    'always' => const AlwaysRule(),
    _ => r.fail('type', '"$type" is not a rule type'),
  };
}

Map<AgeMode, List<String>> _parseLists(JsonFields l) {
  final modes = AgeMode.values.asNameMap();
  final lists = <AgeMode, List<String>>{};
  for (final key in l.map.keys) {
    final mode = modes[key];
    if (mode == null) l.fail(key, 'is not an age mode');
    final ids = [for (final v in l.list(key)) v.string('')];
    if (ids.isEmpty) l.fail(key, 'must not be empty');
    if (ids.toSet().length != ids.length) l.fail(key, 'duplicate id');
    lists[mode] = List.unmodifiable(ids);
  }
  if (lists.isEmpty) l.fail('', 'needs at least one age mode');
  return Map.unmodifiable(lists);
}
