// QA: every real daily level on the smallest phone with large text, in the
// real font, and won on the real screen.
import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';

List<MinigameLevel> _levels() {
  final quests =
      (jsonDecode(File('assets/content/daily.json').readAsStringSync())
              as Map<String, Object?>)['quests']!
          as List<Object?>;
  return [
    for (final quest in quests.cast<Map<String, Object?>>())
      parseMinigameLevel(
        File(
          'assets/content/daily/${quest['levelId']}.json',
        ).readAsStringSync(),
        source: '${quest['levelId']}',
      ),
  ];
}

void main() {
  setUpAll(loadRealFont);

  final levels = _levels();
  test('52 levels', () => expect(levels, hasLength(52)));

  for (final level in levels) {
    final mode = level.ageModes.single;
    final toddler = mode == AgeMode.toddler;
    for (final lang in toddler ? ['ru'] : ['az', 'ru', 'en']) {
      testWidgets('${level.id}, $lang: fits 320x568 at 1.5, can be won', (
        tester,
      ) async {
        // The status bar of the smallest iPhone.
        tester.view.padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPadding);
        final app = AppHarness(
          tester,
          feedback: TestFeedback(voice: FakeVoice(texts: voiceTexts(lang))),
        );
        await app.boot(
          mode: mode,
          locale: Locale(lang),
          size: const Size(320, 568),
          textScale: 1.5,
          daily: DailyContent(
            entries: [DailyEntry(levelId: level.id, ageModes: level.ageModes)],
            levels: {level.id: level},
          ),
        );
        final problems = <String>[];
        void check(String where) {
          final error = tester.takeException();
          if (error != null) {
            problems.add('$where: ${'$error'.split('\n').first}');
          }
          problems.addAll(textProblems(tester).map((p) => '$where: $p'));
          if (toddler) {
            problems.addAll(visibleText(tester).map((t) => '$where: text $t'));
          }
        }

        await app.go(AppRoutes.daily);
        check('introduction');
        await app.tap('daily-play');
        check('level intro');
        // Past the intro lines (1 s each).
        await app.advance(level.intro.length + 1.5);
        check('level');

        final board = find.byType(ChessBoard);
        final size = tester.getSize(find.byKey(const ValueKey('sem-a1')));
        // 8 files on 320 pt give 37; below 24 (the WCAG minimum for a
        // target) the animals cannot be told apart or tapped.
        if (size.shortestSide < 24) {
          problems.add('level: squares of only $size');
        }

        if (level is CountThreatsLevel) {
          // The whole label: a screen reader must not say the digit twice.
          final label = switch (lang) {
            'ru' => 'Число 4',
            'az' => 'Rəqəm 4',
            _ => 'Number 4',
          };
          if (find.bySemanticsLabel(label).evaluate().length != 1) {
            problems.add('level: no button read as "$label"');
          }
        }

        ChessBoard widget() => tester.widget<ChessBoard>(board);
        var played = true;
        switch (level) {
          case CollectCarrotsLevel(:final solutionMoves) ||
              HideLionLevel(:final solutionMoves):
            for (final move in solutionMoves) {
              widget().onMove!(move);
              await app.advance(0.5);
            }
          case MateInOneLevel(:final solutionMoves):
            widget().onMove!(solutionMoves.first);
          case MateInTwoLevel(:final solutionMoves):
            for (final move in solutionMoves) {
              widget().onMove!(move);
              // The opponent answers after 0.7 s.
              await app.advance(1);
            }
          case WhereCanGoLevel():
            for (final square in level.solution) {
              await tester.tapAt(
                tester.getCenter(find.byKey(ValueKey('sem-$square'))),
              );
              await app.advance(0.5);
            }
          case CountThreatsLevel(:final answer):
            for (var n = 0; n <= 8; n++) {
              final rect = tester.getRect(find.text('$n').last);
              expect(rect.bottom, lessThanOrEqualTo(568), reason: 'answer $n');
            }
            await tester.tap(find.text('$answer').last);
          case BunnyBattleLevel():
            // The opponent answers freely: its wins are tested elsewhere.
            played = false;
        }
        await app.advance(3);
        if (played) {
          expect(find.byType(DailyReward), findsOneWidget);
          check('reward');
          final map = tester.getRect(find.byKey(const ValueKey('daily-map')));
          expect(map.bottom, lessThanOrEqualTo(568));
        }
        expect(problems, isEmpty);
      });
    }
  }

  // The answer buttons need three rows: what is left for the board?
  for (final level in levels.whereType<CountThreatsLevel>()) {
    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(320, 568), 1.3),
      (Size(360, 640), 1.0),
      (Size(375, 667), 1.0),
      (Size(375, 667), 1.5),
      (Size(390, 844), 1.5),
    ]) {
      testWidgets('${level.id}: the board can be seen, $size, $scale', (
        tester,
      ) async {
        tester.view.padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPadding);
        final app = AppHarness(
          tester,
          feedback: TestFeedback(voice: FakeVoice(texts: voiceTexts('ru'))),
        );
        await app.boot(
          locale: const Locale('ru'),
          size: size,
          textScale: scale,
          daily: DailyContent(
            entries: [DailyEntry(levelId: level.id, ageModes: level.ageModes)],
            levels: {level.id: level},
          ),
        );
        await app.go(AppRoutes.dailyPlay, wait: level.intro.length + 2);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byKey(const ValueKey('sem-a1'))).shortestSide,
          greaterThanOrEqualTo(24),
          reason: 'side of one square',
        );
      });
    }
  }
}
