import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/reward_models.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/rewards/reward_evaluation.dart';
import 'package:flutter_test/flutter_test.dart';

StickerReward _sticker(String id, Set<AgeMode> modes, RewardRule rule) =>
    StickerReward(
      id: id,
      ageModes: modes,
      art: const StickerArt(StickerArtKind.leaf, 'x'),
      nameVoiceKey: 'uhu.n',
      factVoiceKey: 'uhu.f',
      hintVoiceKey: 'uhu.h',
      rule: rule,
    );

RewardProgress _progress(Map<String, int> stars, {int daily = 0}) =>
    RewardProgress(
      results: {
        for (final MapEntry(:key, :value) in stars.entries)
          key: LessonProgress(
            lessonId: key,
            bestStars: value,
            completedAt: DateTime(2026),
            attempts: 1,
          ),
      },
      dailyCompleted: daily,
    );

const _completed = CompletedRule({
  AgeMode.toddler: ['t1', 't2'],
  AgeMode.junior: ['j1'],
});

final _catalog = RewardCatalog(
  stickers: [
    _sticker('both', AgeMode.values.toSet(), _completed),
    _sticker('little', {AgeMode.toddler}, const StarsRule(3)),
    _sticker('big', {AgeMode.junior}, const DailyRule(2)),
  ],
  costumes: const [
    CostumeReward(
      id: 'scarf',
      nameVoiceKey: 'uhu.n',
      hintVoiceKey: 'uhu.h',
      rule: StarsRule(5),
    ),
  ],
  themes: const [
    ThemeReward(
      id: 'meadow',
      nameVoiceKey: 'uhu.n',
      hintVoiceKey: 'uhu.h',
      rule: AlwaysRule(),
    ),
  ],
);

void main() {
  test('completed: every id of any one mode', () {
    expect(isEarned(_completed, _progress({})), isFalse);
    expect(isEarned(_completed, _progress({'t1': 3})), isFalse);
    expect(isEarned(_completed, _progress({'t1': 1, 't2': 1})), isTrue);
    expect(isEarned(_completed, _progress({'j1': 1})), isTrue);
  });

  test('stars add up over all results; daily counts; always', () {
    final p = _progress({'t1': 2, 'play_wolf': 3}, daily: 2);
    expect(isEarned(const StarsRule(5), p), isTrue);
    expect(isEarned(const StarsRule(6), p), isFalse);
    expect(isEarned(const DailyRule(2), p), isTrue);
    expect(isEarned(const DailyRule(3), p), isFalse);
    expect(isEarned(const AlwaysRule(), const RewardProgress()), isTrue);
  });

  RewardOverview evaluate(
    RewardProgress p, {
    Set<String> seen = const {},
    AgeMode mode = AgeMode.toddler,
  }) => evaluateRewards(catalog: _catalog, progress: p, seen: seen, mode: mode);

  Map<String, RewardState> states(List<RewardStatus<Reward>> list) => {
    for (final s in list) s.reward.id: s.state,
  };

  test('the album lists the mode plus anything earned', () {
    expect(states(evaluate(_progress({})).stickers), {
      'both': RewardState.locked,
      'little': RewardState.locked,
    });
    expect(states(evaluate(_progress({}), mode: AgeMode.junior).stickers), {
      'both': RewardState.locked,
      'big': RewardState.locked,
    });
    // Earned as a toddler, kept after the switch to junior.
    expect(
      states(evaluate(_progress({'t1': 3}), mode: AgeMode.junior).stickers),
      {
        'both': RewardState.locked,
        'little': RewardState.fresh,
        'big': RewardState.locked,
      },
    );
  });

  test('new until seen, and only for its own kind', () {
    final p = _progress({'t1': 3, 't2': 3});
    final o = evaluate(p, seen: {'sticker:both', 'sticker:scarf'});
    expect(states(o.stickers), {
      'both': RewardState.earned,
      'little': RewardState.fresh,
    });
    expect(states(o.costumes), {'scarf': RewardState.fresh});
    expect(o.hasNew, isTrue);
  });

  test('what is owned from the start is never new', () {
    final o = evaluate(_progress({}));
    expect(states(o.themes), {'meadow': RewardState.earned});
    expect(o.hasNew, isFalse);
  });

  test('a seen mark does not unlock anything', () {
    final o = evaluate(_progress({}), seen: {'costume:scarf'});
    expect(states(o.costumes), {'scarf': RewardState.locked});
  });

  test('newlyEarned is the difference, in catalog order', () {
    List<String> diff(RewardProgress a, RewardProgress b) => [
      for (final r in newlyEarned(catalog: _catalog, before: a, after: b))
        r.key,
    ];
    final first = _progress({'t1': 3});
    final second = _progress({'t1': 3, 't2': 2});
    expect(diff(_progress({}), first), ['sticker:little']);
    expect(diff(first, second), ['sticker:both', 'costume:scarf']);
    expect(diff(second, second), isEmpty);
    expect(diff(second, first), isEmpty, reason: 'nothing is ever lost');
    expect(diff(second, _progress({'t1': 3, 't2': 2}, daily: 2)), [
      'sticker:big',
    ]);
  });
}
