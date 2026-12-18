// QA: no cut or broken words on the Stage 6 screens, measured with the real
// font on the smallest phone; and nothing in Uhu's lines that puts a child
// under pressure (docs/ux/rewards.md §1, §11).
import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';

List<Map<String, Object?>> _rewards(String kind) =>
    ((jsonDecode(File('assets/content/rewards.json').readAsStringSync())
                as Map<String, Object?>)[kind]!
            as List<Object?>)
        .cast();

/// Results that earn everything in both modes.
Map<String, int> everything() => {
  for (final s in _rewards('stickers'))
    if ((s['rule']! as Map<String, Object?>)['lists']
        case final Map<String, Object?> lists)
      for (final ids in lists.values)
        for (final id in ids! as List<Object?>) id! as String: 3,
};

void main() {
  setUpAll(loadRealFont);

  for (final lang in ['az', 'ru', 'en']) {
    for (final scale in [1.0, 1.3, 1.5]) {
      Future<AppHarness> boot(
        WidgetTester tester, {
        bool all = true,
        Size size = const Size(320, 568),
      }) async {
        tester.view.padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPadding);
        final app = AppHarness(
          tester,
          feedback: TestFeedback(voice: FakeVoice(texts: voiceTexts(lang))),
        );
        await app.boot(
          locale: Locale(lang),
          size: size,
          textScale: scale,
          done: all ? everything() : const {},
          daysDone: all ? 36 : 0,
        );
        return app;
      }

      for (final size in const [Size(320, 568), Size(375, 667)]) {
        testWidgets(
          '$lang, $scale, ${size.width}: album and wardrobe, all found',
          (
            tester,
          ) async {
            final app = await boot(tester, size: size);
            final problems = <String>{...textProblems(tester)};
            for (final (route, list) in [
              (AppRoutes.album, 'album-grid'),
              (AppRoutes.wardrobe, 'wardrobe-tiles'),
            ]) {
              await app.go(route);
              for (var i = 0; i < 25; i++) {
                expect(tester.takeException(), isNull);
                problems.addAll(textProblems(tester));
                await tester.drag(
                  find.byKey(ValueKey(list)),
                  const Offset(0, -150),
                );
                await app.advance(0.3);
              }
            }
            expect(problems, isEmpty);
          },
        );
      }

      testWidgets('$lang, $scale: every hint fits the bubble', (tester) async {
        final app = await boot(tester, all: false);
        final problems = <String>{};
        for (final (route, list) in [
          (AppRoutes.album, 'album-grid'),
          (AppRoutes.wardrobe, 'wardrobe-tiles'),
        ]) {
          await app.go(route);
          for (var i = 0; i < 25; i++) {
            for (final tile in find.byType(RewardTile).evaluate().toList()) {
              if (!(tile.widget as RewardTile).hidden) continue;
              (tile.widget as RewardTile).onTap();
              await tester.pump(const Duration(milliseconds: 50));
              expect(tester.takeException(), isNull);
              final bubble = find.byType(UhuBubble);
              problems.addAll(textProblems(tester, within: bubble));
              final scroll = tester.state<ScrollableState>(
                find.descendant(
                  of: bubble,
                  matching: find.byType(Scrollable),
                ),
              );
              if (scroll.position.maxScrollExtent > 0) {
                problems.add(
                  'has to scroll: ${tester.widget<UhuBubble>(bubble).text}',
                );
              }
            }
            await tester.drag(
              find.byKey(ValueKey(list)),
              const Offset(0, -150),
            );
            await app.advance(0.2);
          }
        }
        expect(problems, isEmpty);
      });

      testWidgets('$lang, $scale: every sticker page', (tester) async {
        final app = await boot(tester);
        final problems = <String>{};
        for (final s in _rewards('stickers')) {
          await app.go(AppRoutes.sticker('${s['id']}'), wait: 0.5);
          expect(tester.takeException(), isNull);
          expect(app.location, AppRoutes.sticker('${s['id']}'));
          problems.addAll(textProblems(tester));
          final back = tester.getRect(
            find.byKey(const ValueKey('sticker-back')).last,
          );
          expect(back.bottom, lessThanOrEqualTo(568));
        }
        expect(problems, isEmpty);
      });

      testWidgets('$lang, $scale: the daily reward with every leaf', (
        tester,
      ) async {
        final app = await boot(tester, all: false);
        final problems = <String>{};
        await app.go(AppRoutes.daily);
        problems.addAll(textProblems(tester));
        await app.go(AppRoutes.dailyPlay);
        await app.winDaily();
        expect(tester.takeException(), isNull);
        problems.addAll(textProblems(tester));
        await app.go(AppRoutes.daily);
        problems.addAll(textProblems(tester));
        expect(problems, isEmpty);
      });
    }
  }

  test('Uhu never speaks of missed days, tomorrow or what is left', () {
    final lines =
        (jsonDecode(File('assets/content/voice_lines.json').readAsStringSync())
                as Map<String, Object?>)['lines']!
            as Map<String, Object?>;
    final ours = lines.entries.where(
      (e) => RegExp(
        r'^uhu\.(daily|rewards|sticker|costume|theme)\.',
      ).hasMatch(e.key),
    );
    expect(ours.length, greaterThan(50));
    final forbidden = {
      'en': RegExp(
        r'\b(tomorrow|yesterday|missed|miss|last chance|hurry|only \w+ left|'
        r'in a row|streak|every day|buy|price)\b',
        caseSensitive: false,
      ),
      'ru': RegExp(
        'завтра|вчера|пропусти|последн|скорее|торопись|осталось|подряд|'
        'каждый день|купи|цена',
        caseSensitive: false,
      ),
      'az': RegExp(
        'sabah|dünən|buraxdın|son şans|tələs|qalıb|ardıcıl|hər gün|satın|'
        'qiymət',
        caseSensitive: false,
      ),
    };
    expect([
      for (final MapEntry(:key, :value) in ours)
        for (final MapEntry(key: lang, value: words) in forbidden.entries)
          if (words.hasMatch('${(value! as Map<String, Object?>)[lang]}'))
            '$key ($lang): ${(value as Map<String, Object?>)[lang]}',
    ], isEmpty);
  });

  test('everything() really is everything', () {
    expect(everything().length * 3, greaterThanOrEqualTo(38));
    expect(AgeMode.values, hasLength(2));
  });
}
