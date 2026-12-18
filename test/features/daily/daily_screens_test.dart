import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/daily/daily_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

/// Counting a win takes [delay].
class _SlowDaily extends DailyQuestRepository {
  _SlowDaily(super._db, {super.now});

  Duration delay = Duration.zero;

  @override
  Future<bool> markCompleted(String profileId, DailyQuest quest) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return super.markCompleted(profileId, quest);
  }
}

void main() {
  Future<List<DailyRecord>> records(AppHarness app) =>
      app.container.read(dailyQuestRepositoryProvider).load(kDefaultProfileId);

  testWidgets('available, first win, done, replay', (tester) async {
    final app = AppHarness(tester);
    final voice = app.feedback.voice;
    await app.boot();
    expect(find.bySemanticsLabel("Today's quest"), findsOneWidget);

    await app.tap('map-daily');
    expect(app.location, AppRoutes.daily);
    expect(voice.keys.last, DailyScreen.welcomeKey);
    expect(find.text("Let's go"), findsOneWidget);

    await app.tap('daily-play', wait: 1);
    expect(app.location, AppRoutes.dailyPlay);
    await app.winDaily();
    final reward = tester.widget<DailyReward>(find.byType(DailyReward));
    expect(reward.win, DailyWin.first);
    expect((await records(app)).single.isCompleted, isTrue);
    // A quest never becomes a result with stars.
    expect(
      await app.container
          .read(progressRepositoryProvider)
          .load(kDefaultProfileId),
      isEmpty,
    );
    await app.advance(5);
    expect(
      voice.keys.sublist(voice.keys.indexOf('uhu.o')),
      ['uhu.o', 'uhu.rewards.new.sticker', 'uhu.sticker.leaf_1.name'],
    );

    // Again from the reward: no second sticker, no new day.
    await app.tap('daily-replay', wait: 1);
    expect(find.byType(DailyReward), findsNothing);
    await app.winDaily();
    final again = tester.widget<DailyReward>(find.byType(DailyReward));
    expect(again.win, DailyWin.replay);
    expect(again.news, isEmpty);
    expect(find.byKey(const ValueKey('daily-sticker')), findsNothing);
    expect(find.byKey(const ValueKey('daily-leaf')), findsNothing);
    expect(await records(app), hasLength(1));

    await app.tap('daily-map', wait: 1);
    expect(app.location, AppRoutes.map);
    expect(find.bySemanticsLabel("Today's quest, done"), findsOneWidget);
    await app.tap('map-daily');
    expect(voice.keys.last, DailyScreen.againKey);
    expect(find.text('Play again'), findsOneWidget);
  });

  testWidgets('a win between two leaf stickers shows the plain leaf', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(daysDone: 3); // Leaf stickers at 1, 2, 3 and 5 days.
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    expect(find.byKey(const ValueKey('daily-leaf')), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-sticker')), findsNothing);
    expect(find.byKey(const ValueKey('daily-album')), findsNothing);
    expect(find.text("Today's quest is done!"), findsOneWidget);
  });

  testWidgets('the exact sticker of this win, and on to the album', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(daysDone: 4);
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    final reward = tester.widget<DailyReward>(find.byType(DailyReward));
    expect(reward.news.single.nameKey, 'uhu.sticker.leaf_4.name');
    expect(app.feedback.sfx.played, contains(Sfx.promote));
    await app.tap('daily-album', wait: 1);
    expect(app.location, AppRoutes.album);
    expect(app.feedback.voice.keys.last, 'uhu.rewards.album.new');
  });

  testWidgets('the next day brings a new quest', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    await app.tap('daily-map', wait: 1);
    expect(find.bySemanticsLabel("Today's quest, done"), findsOneWidget);

    app.now = DateTime(2026, 12, 19, 8);
    await app.go(AppRoutes.album);
    await app.go(AppRoutes.map);
    expect(find.bySemanticsLabel("Today's quest"), findsOneWidget);
  });

  testWidgets('midnight during play: the opened quest counts for its day', (
    tester,
  ) async {
    final app = AppHarness(tester)..now = DateTime(2026, 12, 18, 23, 59);
    await app.boot();
    await app.go(AppRoutes.dailyPlay);
    app.now = DateTime(2026, 12, 19, 0, 1);
    // What the app does when it comes to the front.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await app.advance(0.5);
    await app.winDaily();
    final all = await records(app);
    expect(
      [
        for (final r in all)
          if (r.isCompleted) r.day,
      ],
      ['2026-12-18'],
    );
    await app.tap('daily-map', wait: 1);
    expect(find.bySemanticsLabel("Today's quest"), findsOneWidget);
  });

  testWidgets('leaving silences Uhu at once and nothing follows', (
    tester,
  ) async {
    final app = AppHarness(tester);
    final voice = app.feedback.voice;
    await app.boot();
    await app.go(AppRoutes.dailyPlay, wait: 0.5);
    expect(voice.isSpeaking, isTrue);
    await tester.tap(find.byTooltip('Home').last);
    expect(voice.isSpeaking, isFalse);
    await app.advance(1);
    expect(app.location, AppRoutes.map);
    expect((await records(app)).any((r) => r.isCompleted), isFalse);

    // Leaving the reward at once loses nothing and says nothing late.
    await app.go(AppRoutes.dailyPlay);
    for (final square in ['a1', 'a4']) {
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('sem-$square')).last),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 30 && find.byType(DailyReward).evaluate().isEmpty;) {
      await tester.pump(const Duration(milliseconds: 50));
      i++;
    }
    await tester.tap(find.byKey(const ValueKey('daily-map')));
    final said = voice.keys.length;
    await app.advance(4);
    expect((await records(app)).single.isCompleted, isTrue);
    expect(
      voice.keys.skip(said).where((k) => k.startsWith('uhu.rewards')),
      isEmpty,
    );
  });

  testWidgets('the line is repeated once when nothing happens', (tester) async {
    final app = AppHarness(tester);
    final voice = app.feedback.voice;
    await app.boot();
    await app.go(AppRoutes.daily);
    int welcomes() =>
        voice.keys.where((k) => k == DailyScreen.welcomeKey).length;
    expect(welcomes(), 1);
    await app.advance(17);
    expect(welcomes(), 2);
    await app.advance(40);
    expect(welcomes(), 2);
  });

  testWidgets('a finished quest is not advertised again', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    await app.go(AppRoutes.daily);
    await app.advance(40);
    expect(
      app.feedback.voice.keys.where((k) => k == DailyScreen.againKey),
      hasLength(1),
    );
  });

  testWidgets('a new day while /daily is open: welcomed again', (tester) async {
    final app = AppHarness(tester);
    final voice = app.feedback.voice;
    await app.boot();
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    await app.go(AppRoutes.daily);
    expect(voice.keys.last, DailyScreen.againKey);
    app.now = DateTime(2026, 12, 19, 8);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await app.advance(1);
    int welcomes() =>
        voice.keys.where((k) => k == DailyScreen.welcomeKey).length;
    expect(welcomes(), 1);
    expect(find.text("Let's go"), findsOneWidget);
    await app.advance(40);
    expect(welcomes(), 2, reason: 'one welcome and one reminder');
  });

  for (final replay in [false, true]) {
    testWidgets('while saving nothing is claimed (replay: $replay)', (
      tester,
    ) async {
      final app = AppHarness(tester);
      late _SlowDaily slow;
      await app.boot(
        daysDone: 3,
        overrides: [
          dailyQuestRepositoryProvider.overrideWith(
            (ref) => slow = _SlowDaily(
              ref.watch(appDatabaseProvider),
              now: () => app.now,
            ),
          ),
        ],
      );
      await app.go(AppRoutes.dailyPlay);
      if (replay) {
        await app.winDaily();
        await app.tap('daily-replay', wait: 1);
      }
      slow.delay = const Duration(seconds: 3);
      await app.winDaily();
      expect(find.byKey(const ValueKey('daily-leaf')), findsNothing);
      expect(
        find.text("Today's quest is done!").hitTestable(),
        findsNothing,
      );
      final stars = tester.getRect(find.byType(StarSlot).first);
      expect(
        find.text('Level complete!'),
        replay ? findsOneWidget : findsNothing,
      );
      await app.advance(4);
      expect(
        find.byKey(const ValueKey('daily-leaf')),
        replay ? findsNothing : findsOneWidget,
      );
      expect(
        tester.getRect(find.byType(StarSlot).first),
        stars,
        reason: 'nothing moves',
      );
    });
  }

  testWidgets('no content: the button sleeps, the screen says oops', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(daily: const DailyContent());
    await app.tap('map-daily');
    expect(app.location, AppRoutes.map);
    expect(app.feedback.voice.keys.last, 'uhu.daily.sleeping');
    expect(app.feedback.sfx.played.last, Sfx.mapSleeping);
    for (final route in [AppRoutes.daily, AppRoutes.dailyPlay]) {
      await app.go(route);
      expect(find.byType(OopsView), findsOneWidget);
      expect(app.feedback.voice.keys.last, OopsView.voiceKey);
      await app.tap('oops-map', wait: 1);
      expect(app.location, AppRoutes.map);
    }
  });

  testWidgets('3-5: no text, big buttons', (tester) async {
    final app = AppHarness(tester);
    await app.boot(mode: AgeMode.toddler, size: const Size(320, 568));
    await app.go(AppRoutes.daily);
    expect(visibleText(tester), isEmpty);
    expect(
      tester.getSize(find.byKey(const ValueKey('daily-play'))).height,
      greaterThanOrEqualTo(64),
    );
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    expect(visibleText(tester), isEmpty);
    for (final key in ['daily-map', 'daily-replay', 'daily-album']) {
      final rect = tester.getRect(find.byKey(ValueKey(key)));
      expect(rect.shortestSide, greaterThanOrEqualTo(64), reason: key);
      expect(rect.bottom, lessThanOrEqualTo(568), reason: key);
      expect(rect.left, greaterThanOrEqualTo(0), reason: key);
      expect(rect.right, lessThanOrEqualTo(320), reason: key);
    }
  });

  for (final lang in ['az', 'ru', 'en']) {
    testWidgets('$lang fits a small phone with large text', (tester) async {
      final app = AppHarness(tester);
      await app.boot(
        locale: Locale(lang),
        size: const Size(320, 568),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
      await app.go(AppRoutes.daily);
      expect(tester.takeException(), isNull);
      final play = tester.getRect(find.byKey(const ValueKey('daily-play')));
      expect(play.bottom, lessThanOrEqualTo(568));
      await app.go(AppRoutes.dailyPlay);
      await app.winDaily();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('daily-album')), findsOneWidget);
    });
  }
}
