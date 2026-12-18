import 'dart:convert';

import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/content/minigame_parser.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'content_fixtures.dart';
import 'fakes.dart';

/// Two quests per mode: a rook on a1 collects the carrot on a4.
final DailyContent easyDaily = DailyContent(
  entries: [
    for (final mode in AgeMode.values)
      for (var i = 0; i < 2; i++)
        DailyEntry(levelId: 'd_${mode.name}_$i', ageModes: {mode}),
  ],
  levels: {
    for (final mode in AgeMode.values)
      for (var i = 0; i < 2; i++)
        'd_${mode.name}_$i': parseMinigameLevel(
          jsonEncode({
            ...dailyLevelJson('d_${mode.name}_$i', mode: mode.name),
            'titleVoiceKey': 'uhu.minigame.collect_carrots.name',
            'voice': {'instruction': 'uhu.daily.collect.instruction'},
          }),
          source: 'test',
        ),
  },
);

/// The whole app on fakes, for screen tests.
class AppHarness {
  AppHarness(this.tester, {TestFeedback? feedback})
    : feedback = feedback ?? TestFeedback();

  final WidgetTester tester;
  final TestFeedback feedback;
  late final ProviderContainer container;

  /// The device clock.
  DateTime now = DateTime(2026, 12, 18, 10);

  Future<void> boot({
    AgeMode mode = AgeMode.junior,
    Locale locale = const Locale('en'),
    Size size = const Size(375, 667),
    double textScale = 1,
    bool reduced = true,
    Map<String, int> done = const {},
    int daysDone = 0,
    ForestAnimal? animal,
    String? costume,
    String? theme,
    DailyContent? daily,
    List<Override> overrides = const [],
  }) async {
    usePhoneScreen(tester, size: size);
    if (reduced) useReducedMotion(tester);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    container = ProviderContainer(
      overrides: [
        ...feedback.overrides,
        clockProvider.overrideWithValue(() => now),
        dailyContentProvider.overrideWith((ref) async => daily ?? easyDaily),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    final settings = container.read(settingsRepositoryProvider);
    await settings.setAgeMode(kDefaultProfileId, mode);
    if (animal != null) await settings.setAnimal(kDefaultProfileId, animal);
    if (costume != null) await settings.setCostume(kDefaultProfileId, costume);
    if (theme != null) await settings.setBoardTheme(kDefaultProfileId, theme);
    for (final MapEntry(:key, :value) in done.entries) {
      await container
          .read(progressRepositoryProvider)
          .recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: key,
            stars: value,
          );
    }
    final quests = container.read(dailyQuestRepositoryProvider);
    for (var i = 0; i < daysDone; i++) {
      await quests.markCompleted(
        kDefaultProfileId,
        DailyQuest(
          day: calendarDay(DateTime(2026, 11, 1 + i, 12)),
          level: easyDaily.levels['d_${mode.name}_0']!,
          isCompleted: false,
        ),
      );
    }
    // voice_lines.json is decoded on an isolate, which needs real time. Only
    // this one: a future finished in real time never continues in test time.
    // Nor may an earlier test leave its unfinished load in the cache.
    rootBundle.clear();
    await tester.runAsync(() => container.read(voiceLinesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await advance(1);
  }

  Future<void> advance(double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> go(String location, {double wait = 1}) async {
    container.read(routerProvider).go(location);
    await advance(wait);
  }

  String get location => container.read(routerProvider).state.uri.toString();

  Future<void> tap(String key, {double wait = 0.6}) async {
    await tester.tap(find.byKey(ValueKey(key)).last);
    await advance(wait);
  }

  /// Wins [easyDaily]'s level from its first board on.
  Future<void> winDaily() async {
    for (final square in ['a1', 'a4']) {
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('sem-$square')).last),
      );
      await advance(0.5);
    }
    await advance(1);
  }

  Text? textIn(Finder where) {
    final found = find.descendant(of: where, matching: find.byType(Text));
    return found.evaluate().isEmpty ? null : tester.widget<Text>(found.first);
  }
}

/// Letters or digits a child would see. Icons are text too, but their
/// private-use characters are neither.
Iterable<String> visibleText(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText).hitTestable())
    .map((w) => w.text.toPlainText())
    .where((s) => RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(s))
    .toList();
