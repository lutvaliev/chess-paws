// QA: what small hands and real life do to the Stage 6 screens.
import 'dart:ui' show CheckedState;

import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/daily/daily_screen.dart';
import 'package:chess_paws/features/lessons/widgets/reward_view.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/map/widgets/map_actions.dart';
import 'package:chess_paws/features/map/widgets/map_stone.dart';
import 'package:chess_paws/features/map/widgets/map_uhu.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/features/rewards/album_screen.dart';
import 'package:chess_paws/features/rewards/sticker_screen.dart';
import 'package:chess_paws/features/rewards/wardrobe_screen.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tile.dart';
import 'package:chess_paws/features/rewards/widgets/wardrobe_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';
import 'stage6_text_test.dart' show everything;

/// Enough for a sticker, the scarf, the straw hat and the winter board.
const _some = {
  'bunny_j1': 3,
  'bunny_t1': 3,
  'board_j1': 3,
  'board_t1': 3,
  'board_j2': 3,
};

void main() {
  setUpAll(loadRealFont);

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<List<DailyRecord>> records(AppHarness app) =>
      app.container.read(dailyQuestRepositoryProvider).load(kDefaultProfileId);

  Future<StoredSettings> settings(AppHarness app) =>
      app.container.read(settingsRepositoryProvider).load(kDefaultProfileId);

  Future<void> setMode(AppHarness app, AgeMode mode) => app.container
      .read(settingsRepositoryProvider)
      .setAgeMode(kDefaultProfileId, mode);

  /// Two taps before a frame is drawn, one more after it.
  Future<void> hammer(AppHarness app, Finder finder) async {
    final at = app.tester.getCenter(finder.last);
    await app.tester.tapAt(at);
    await app.tester.tapAt(at);
    await app.tester.pump(const Duration(milliseconds: 16));
    await app.tester.tapAt(at);
    await app.advance(1.5);
    expect(app.tester.takeException(), isNull);
  }

  for (final reduced in [true, false]) {
    final motion = reduced ? 'reduced motion' : 'full motion';

    testWidgets('triple taps on the way through the rewards, $motion', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(done: _some, reduced: reduced);
      await hammer(app, key('map-album'));
      expect(app.location, AppRoutes.album);
      expect(find.byType(AlbumScreen), findsOneWidget);
      await hammer(app, key('sticker-bunny'));
      expect(app.location, AppRoutes.sticker('bunny'));
      expect(find.byType(StickerScreen), findsOneWidget);
      await hammer(app, key('sticker-detail'));
      await hammer(app, key('sticker-back'));
      expect(app.location, AppRoutes.album);
      expect(find.byType(StickerScreen), findsNothing);
      await hammer(app, key('tab-wardrobe'));
      expect(app.location, AppRoutes.wardrobe);
      expect(find.byType(WardrobeScreen), findsOneWidget);
      for (final (tile, id) in [
        ('costume-hat_straw', 'hat_straw'),
        ('costume-hat_winter', 'hat_straw'),
        ('costume-none', null),
      ]) {
        await hammer(app, key(tile));
        expect((await settings(app)).costumeId, id, reason: tile);
      }
      await hammer(app, key('preview-3'));
      await hammer(app, key('tab-album'));
      expect(app.location, AppRoutes.album);
      await hammer(app, find.byTooltip('Home'));
      expect(app.location, AppRoutes.map);
      expect(find.byType(AlbumScreen), findsNothing);
    });

    testWidgets('triple taps on the way through the quest, $motion', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(reduced: reduced);
      await hammer(app, key('map-daily'));
      expect(app.location, AppRoutes.daily);
      expect(find.byType(DailyScreen), findsOneWidget);
      await hammer(app, key('daily-play'));
      expect(app.location, AppRoutes.dailyPlay);
      expect(find.byType(DailyPlayScreen), findsOneWidget);
      await app.winDaily();
      await hammer(app, key('daily-sticker'));
      await hammer(app, key('daily-replay'));
      expect(find.byType(DailyReward), findsNothing);
      expect(find.byType(ChessBoard), findsOneWidget);
      await app.winDaily();
      expect(find.byType(DailyReward), findsOneWidget);
      expect(
        tester.widget<DailyReward>(find.byType(DailyReward)).win,
        DailyWin.replay,
      );
      expect(await records(app), hasLength(1));
    });

    testWidgets('triple tap on the album of the daily reward, $motion', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(reduced: reduced);
      await app.go(AppRoutes.dailyPlay);
      await app.winDaily();
      await hammer(app, key('daily-album'));
      expect(app.location, AppRoutes.album);
      expect(app.feedback.voice.keys.last, AlbumScreen.newKey);
    });
  }

  // The second tap of a double tap must not press what appears below.
  for (final gap in [50, 120, 200, 300]) {
    for (final replay in [false, true]) {
      testWidgets('double tap on Map after a quest, $gap ms, replay: $replay', (
        tester,
      ) async {
        final app = AppHarness(tester);
        await app.boot(reduced: false, daysDone: 3);
        await app.go(AppRoutes.dailyPlay);
        await app.winDaily();
        if (replay) {
          await app.tap('daily-replay', wait: 1);
          await app.winDaily();
        }
        final at = tester.getCenter(key('daily-map'));
        await tester.tapAt(at);
        await tester.pump();
        await tester.pump(Duration(milliseconds: gap));
        await tester.tapAt(at);
        await app.advance(1.5);
        expect(tester.takeException(), isNull);
        expect(app.location, AppRoutes.map);
      });
    }
  }

  testWidgets('triple taps on the reward of a mini-game', (tester) async {
    final app = AppHarness(tester);
    await app.boot(mode: AgeMode.toddler, reduced: false);
    final level =
        (await app.container.read(
              minigameContentProvider.future,
            )).levels['carrots_t1']!
            as CollectCarrotsLevel;
    Future<void> win() async {
      await app.advance(3);
      for (final move in level.solutionMoves) {
        tester.widget<ChessBoard>(find.byType(ChessBoard)).onMove!(move);
        await app.advance(0.5);
      }
      await app.advance(2);
      expect(find.byType(MinigameReward), findsOneWidget);
    }

    await app.go(AppRoutes.minigame('carrots_t1'));
    await win();
    await hammer(app, find.bySemanticsLabel('Play again'));
    expect(app.location, AppRoutes.minigame('carrots_t1'));
    expect(find.byType(MinigameReward), findsNothing);
    await win();
    final hub = find.descendant(
      of: find.byType(MinigameReward),
      matching: find.byIcon(Icons.home_rounded),
    );
    final at = tester.getCenter(hub);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await app.advance(1);
    expect(tester.takeException(), isNull);
    expect(app.location, AppRoutes.minigames);
  });

  testWidgets('two costumes at the same time: the last one is worn', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(done: _some);
    await app.go(AppRoutes.wardrobe);
    await tester.tap(key('costume-hat_straw'));
    await tester.tap(key('costume-scarf_red'));
    await app.advance(1);
    final preview = tester.widget<WardrobePreview>(
      find.byType(WardrobePreview),
    );
    expect(preview.costumeId, 'scarf_red');
    expect((await settings(app)).costumeId, 'scarf_red');
  });

  // Two fingers on two buttons of the daily reward.
  for (final (first, second) in [
    ('daily-map', 'daily-replay'),
    ('daily-replay', 'daily-map'),
    ('daily-album', 'daily-replay'),
    ('daily-replay', 'daily-album'),
  ]) {
    testWidgets('$first and $second together: no voice from a closed level', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.dailyPlay);
      await app.winDaily();
      await app.advance(5);
      final a = tester.getCenter(key(first));
      final b = tester.getCenter(key(second));
      final said = app.feedback.voice.keys.length;
      await tester.tapAt(a);
      await tester.tapAt(b);
      await app.advance(8);
      expect(tester.takeException(), isNull);
      if (app.location != AppRoutes.dailyPlay) {
        expect(
          app.feedback.voice.keys
              .skip(said)
              .where(
                (k) => k == 'uhu.i' || k == 'uhu.daily.collect.instruction',
              ),
          isEmpty,
          reason: 'the level is closed (${app.location})',
        );
      }
    });
  }

  group('system back', () {
    Future<void> back(AppHarness app) async {
      await app.tester.binding.handlePopRoute();
      await app.advance(1);
      expect(app.tester.takeException(), isNull);
    }

    testWidgets('during the reward animation: saved, quiet, to /daily', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(reduced: false);
      await app.go(AppRoutes.dailyPlay);
      for (final square in ['a1', 'a4']) {
        await tester.tapAt(tester.getCenter(key('sem-$square').last));
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (var i = 0; i < 60 && key('daily-sticker').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(key('daily-sticker'), findsOneWidget);
      final said = app.feedback.voice.keys.length;
      await back(app);
      expect(app.location, AppRoutes.daily);
      await app.advance(5);
      expect(app.feedback.voice.keys.skip(said), [DailyScreen.againKey]);
      expect((await records(app)).single.isCompleted, isTrue);
      await back(app);
      expect(app.location, AppRoutes.map);
      expect(find.bySemanticsLabel("Today's quest, done"), findsOneWidget);
    });

    testWidgets('in the instant of the win: the win counts', (tester) async {
      final app = AppHarness(tester);
      await app.boot(reduced: false);
      await app.go(AppRoutes.dailyPlay);
      await tester.tapAt(tester.getCenter(key('sem-a1').last));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(tester.getCenter(key('sem-a4').last));
      await tester.binding.handlePopRoute();
      await app.advance(3);
      expect(tester.takeException(), isNull);
      expect(app.location, AppRoutes.daily);
      expect((await records(app)).single.isCompleted, isTrue);
      expect(find.text('Play again'), findsOneWidget);
    });

    testWidgets('one level up from every album screen', (tester) async {
      final app = AppHarness(tester);
      await app.boot(done: _some, reduced: false);
      await app.tap('map-album', wait: 1);
      await app.tap('sticker-bunny', wait: 1);
      await back(app);
      expect(app.location, AppRoutes.album);
      await app.tap('tab-wardrobe', wait: 1);
      await back(app);
      expect(app.location, AppRoutes.map);
      expect(app.feedback.voice.keys.last, isNot(startsWith('uhu.rewards')));
    });
  });

  group('the age mode changes', () {
    testWidgets('while a quest is played: it goes on and counts', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.dailyPlay);
      await setMode(app, AgeMode.toddler);
      await app.advance(1);
      await app.winDaily();
      expect(tester.takeException(), isNull);
      expect(find.byType(DailyReward), findsOneWidget);
      final done = (await records(app)).where((r) => r.isCompleted).single;
      expect(done.levelId, startsWith('d_junior'));
      await app.tap('daily-map', wait: 1);
      expect(find.bySemanticsLabel("Today's quest, done"), findsOneWidget);
    });

    testWidgets('while /daily is open: a quest of the new mode', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.daily);
      await setMode(app, AgeMode.toddler);
      await app.advance(1);
      expect(tester.takeException(), isNull);
      expect(visibleText(tester), isEmpty);
      await app.tap('daily-play', wait: 1);
      await app.winDaily();
      expect(
        (await records(app)).single.levelId,
        startsWith('d_toddler'),
      );
    });

    testWidgets('while the album or the wardrobe is open', (tester) async {
      final app = AppHarness(tester);
      await app.boot(done: _some);
      for (final route in [AppRoutes.album, AppRoutes.wardrobe]) {
        await setMode(app, AgeMode.junior);
        await app.go(route);
        await setMode(app, AgeMode.toddler);
        await app.advance(1);
        expect(tester.takeException(), isNull);
        expect(visibleText(tester), isEmpty, reason: route);
      }
    });
  });

  testWidgets('language changed on every screen', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: _some);
    for (final route in [
      AppRoutes.album,
      AppRoutes.sticker('bunny'),
      AppRoutes.wardrobe,
      AppRoutes.daily,
      AppRoutes.dailyPlay,
    ]) {
      app.container
          .read(localeOverrideProvider.notifier)
          .set(const Locale('en'));
      await app.go(route);
      final english = visibleText(tester).toList();
      expect(english, isNotEmpty, reason: route);
      app.container
          .read(localeOverrideProvider.notifier)
          .set(const Locale('ru'));
      await app.advance(0.5);
      expect(tester.takeException(), isNull);
      expect(visibleText(tester).toList(), isNot(english), reason: route);
    }
  });

  testWidgets('a worn costume and theme that no longer exist', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: _some, costume: 'hat_gone', theme: 'theme_gone');
    expect(tester.takeException(), isNull);
    await app.go(AppRoutes.dailyPlay);
    expect(
      CostumeScope.of(tester.element(find.byType(ChessBoard).last)),
      isNull,
    );
    await app.go(AppRoutes.wardrobe);
    final preview = tester.widget<WardrobePreview>(
      find.byType(WardrobePreview),
    );
    expect(preview.costumeId, isNull);
    expect(preview.themeId, 'meadow');
    RewardTileState state(String tile) => tester
        .widget<CostumeTileArt>(
          find.descendant(
            of: key(tile),
            matching: find.byType(CostumeTileArt),
          ),
        )
        .state;
    expect(state('costume-none'), RewardTileState.chosen);
    await app.tap('costume-none');
    await app.tap('costume-hat_straw');
    expect((await settings(app)).costumeId, 'hat_straw');
    expect(tester.takeException(), isNull);
  });

  testWidgets('strange sticker links lead to the album', (tester) async {
    final app = AppHarness(tester);
    await app.boot(mode: AgeMode.toddler, done: _some);
    for (final id in [
      'bear', // 6-10 only
      'leaf_12',
      'BUNNY',
      'sticker:bunny',
      '%20',
      '1%202',
      'ё',
      'x' * 500,
    ]) {
      await app.go(AppRoutes.map);
      await app.go('/album/sticker/$id');
      expect(tester.takeException(), isNull, reason: id);
      expect(app.location, AppRoutes.album, reason: id);
      expect(find.byType(OopsView), findsNothing, reason: id);
    }
  });

  testWidgets('a link to a sticker found a moment ago', (tester) async {
    final app = AppHarness(tester);
    await app.boot();
    await app.go(AppRoutes.album);
    await app.go(AppRoutes.dailyPlay);
    await app.winDaily();
    await app.go(AppRoutes.sticker('leaf_1'));
    expect(app.location, AppRoutes.sticker('leaf_1'));
  });

  for (final mode in AgeMode.values) {
    testWidgets('first start after the update, everything new, ${mode.name}', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: mode,
        size: const Size(320, 568),
        textScale: 1.5,
        reduced: false,
        done: everything(),
        daysDone: 36,
      );
      expect(tester.takeException(), isNull);
      // Nothing pops up by itself.
      expect(app.location, AppRoutes.map);
      expect(find.byType(RewardReveal), findsNothing);
      expect(
        find.bySemanticsLabel('Sticker album, something new inside'),
        findsOneWidget,
      );
      await app.tap('map-album', wait: 1);
      expect(app.feedback.voice.keys.last, AlbumScreen.newKey);
      for (final s in tester.widgetList<Sticker>(find.byType(Sticker))) {
        expect(s.state, StickerState.isNew);
      }
      await app.tap('tab-wardrobe', wait: 1);
      expect(app.feedback.voice.keys.last, WardrobeScreen.welcomeKey);
      expect(
        tester
            .widgetList<CostumeTileArt>(find.byType(CostumeTileArt))
            .where((t) => t.state == RewardTileState.isNew),
        hasLength(5),
      );
      await tester.tap(find.byTooltip('Home').last);
      await app.advance(1.5);
      expect(find.bySemanticsLabel('Sticker album'), findsOneWidget);
      await app.tap('map-album', wait: 1);
      expect(app.feedback.voice.keys.last, AlbumScreen.welcomeKey);
      for (final s in tester.widgetList<Sticker>(find.byType(Sticker))) {
        expect(s.state, StickerState.earned);
      }
      if (mode == AgeMode.toddler) expect(visibleText(tester), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('after a restart: marks stay gone, the choice stays on', (
    tester,
  ) async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final overrides = [appDatabaseProvider.overrideWithValue(db)];
    final app = AppHarness(tester, feedback: _SharedDatabase());
    await app.boot(done: _some, overrides: overrides);
    await app.go(AppRoutes.album);
    await app.go(AppRoutes.wardrobe);
    // Killed right after the tap: the wardrobe is never left.
    await app.tap('costume-hat_straw', wait: 0.1);
    await tester.pumpWidget(const SizedBox.shrink());
    final again = AppHarness(tester, feedback: _SharedDatabase());
    await again.boot(overrides: overrides);
    expect(again.container.read(wornCostumeProvider)?.id, 'hat_straw');
    await again.go(AppRoutes.album);
    expect(again.feedback.voice.keys.last, AlbumScreen.welcomeKey);
  });

  group('the lesson reward', () {
    for (final mode in AgeMode.values) {
      for (final reduced in [true, false]) {
        testWidgets('buttons come at the same time with 0, 1, 3 and 5 new '
            'rewards, ${mode.name}, reduced: $reduced', (tester) async {
          usePhoneScreen(tester, size: const Size(320, 568));
          if (reduced) useReducedMotion(tester);
          const all = [
            RewardCard.sticker(artKind: 'chapter', id: 'board', nameKey: 'a'),
            RewardCard.costume(id: 'hat_straw', nameKey: 'b'),
            RewardCard.theme(id: 'winter', nameKey: 'c'),
            RewardCard.sticker(artKind: 'leaf', id: 'leaf_1', nameKey: 'd'),
            RewardCard.sticker(artKind: 'leaf', id: 'leaf_2', nameKey: 'e'),
          ];
          final times = <int, int>{};
          for (final count in [0, 1, 3, 5]) {
            var maps = 0;
            await tester.pumpWidget(
              testApp(
                RewardView(
                  key: ValueKey(count),
                  stars: 3,
                  mode: mode,
                  uhu: (size) => SizedBox.square(dimension: size),
                  onStarShown: (_) {},
                  onStarsDone: () {},
                  onMap: () => maps++,
                  onReplay: () {},
                  onNext: () {},
                  replayKick: 0,
                  news: all.sublist(0, count),
                ),
                TestFeedback(),
              ),
            );
            var ms = 0;
            while (key('reward-map').evaluate().isEmpty && ms < 10000) {
              await tester.pump(const Duration(milliseconds: 10));
              ms += 10;
            }
            times[count] = ms;
            expect(key('reward-next'), findsOneWidget);
            expect(key('reward-replay'), findsOneWidget);
            expect(
              find.byType(RewardReveal),
              findsNWidgets(count > 3 ? 3 : count),
              reason: 'the strip starts at the same moment',
            );
            await tester.tap(key('reward-map'));
            expect(maps, 1, reason: 'works during the animation');
            expect(tester.takeException(), isNull);
            await tester.pump(const Duration(seconds: 3));
          }
          expect(times.values.toSet(), hasLength(1), reason: '$times');
        });
      }
    }
  });

  group('map at offset 0', () {
    for (final mode in AgeMode.values) {
      for (final size in const [Size(360, 640), Size(820, 1180)]) {
        testWidgets('${mode.name}, $size: first stone, Uhu, buttons', (
          tester,
        ) async {
          final app = AppHarness(tester);
          await app.boot(mode: mode, size: size, textScale: 1.5);
          await app.advance(1);
          expect(tester.takeException(), isNull);
          final view = tester.getRect(key('map-viewport'));
          final id = mode == AgeMode.toddler ? 'board_t1' : 'board_j1';
          final stone = tester.getRect(key('stone-$id'));
          final uhu = tester.getRect(find.byType(MapUhu));
          final group = Rect.fromLTRB(
            stone.left,
            stone.top - 24,
            stone.right,
            stone.bottom,
          ).expandToInclude(uhu);
          expect(view.expandToInclude(group), view);
          expect(find.byType(MapStone), findsWidgets);
          final buttons = [
            tester.getRect(find.byType(ContinueButton)),
            for (final e in find.byType(MapButton).evaluate())
              tester.getRect(find.byElementPredicate((x) => x == e)),
          ];
          expect(buttons, hasLength(5));
          for (final (i, a) in buttons.indexed) {
            expect((Offset.zero & size).expandToInclude(a), Offset.zero & size);
            for (final b in buttons.skip(i + 1)) {
              expect(a.overlaps(b), isFalse);
            }
          }
        });
      }
    }
  });

  group('screen reader', () {
    testWidgets('order on the map', (tester) async {
      final app = AppHarness(tester);
      await app.boot();
      final labels = [
        // Merged nodes (Home) keep the words of their children in this data.
        for (final data
            in tester.semantics.simulatedAccessibilityTraversal().map(
              (node) => node.getSemanticsData(),
            ))
          '${data.label}|${data.tooltip}',
      ];
      int at(String text) => labels.indexWhere((l) => l.contains(text));
      final order = [
        for (final text in [
          'Home',
          'For grown-ups',
          'Listen again',
          'Lesson 1',
          'Continue',
          'Sticker album',
          "Today's quest",
          'Mini-games',
          'Play against a forest friend',
        ])
          at(text),
      ];
      expect(order, everyElement(greaterThanOrEqualTo(0)), reason: '$labels');
      expect(order, [...order]..sort(), reason: '$labels');
    });

    testWidgets('wardrobe: two single-choice groups, headings in 3-5', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: AgeMode.toddler,
        done: _some,
        costume: 'hat_straw',
      );
      await app.go(AppRoutes.wardrobe);
      for (final (tile, checked) in [
        ('costume-hat_straw', CheckedState.isTrue),
        ('costume-none', CheckedState.isFalse),
        ('theme-meadow', CheckedState.isTrue),
      ]) {
        await tester.ensureVisible(key(tile));
        await app.advance(0.3);
        final data = tester.getSemantics(key(tile)).getSemanticsData();
        expect(data.flagsCollection.isChecked, checked, reason: tile);
        expect(
          data.flagsCollection.isInMutuallyExclusiveGroup,
          isTrue,
          reason: tile,
        );
        expect(data.flagsCollection.isButton, isTrue, reason: tile);
        expect(data.label, isNotEmpty, reason: tile);
      }
      for (final heading in ['Costumes', 'Boards']) {
        final data = tester
            .getSemantics(find.bySemanticsLabel(heading))
            .getSemanticsData();
        expect(data.flagsCollection.isHeader, isTrue, reason: heading);
      }
      expect(
        find.bySemanticsLabel(RegExp('^Animals wearing: Straw hat')),
        findsOneWidget,
      );
    });
  });

  for (final mode in AgeMode.values) {
    final least = mode == AgeMode.toddler ? 64.0 : 48.0;
    testWidgets('every button is named and at least $least, ${mode.name}', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: mode,
        size: const Size(320, 568),
        done: _some,
      );
      final problems = <String>[];
      void check(String where) {
        for (final node in tester.semantics.simulatedAccessibilityTraversal()) {
          final data = node.getSemanticsData();
          if (!data.hasAction(SemanticsAction.tap)) continue;
          // Debug builds only.
          if (data.label.contains('Debug')) continue;
          final size = node.rect.size;
          // Tiles half below the edge of the screen are cut there.
          var bottom = node.rect.bottomCenter;
          for (SemanticsNode? n = node; n != null; n = n.parent) {
            if (n.parent == null) break; // device pixels
            final transform = n.transform;
            if (transform != null) {
              bottom = MatrixUtils.transformPoint(transform, bottom);
            }
          }
          if (bottom.dy > 567.5) continue;
          final name = '${data.label}${data.tooltip}';
          if (name.trim().isEmpty) problems.add('$where: no name, $size');
          if (size.shortestSide < least - 0.1) {
            problems.add('$where: "$name" is only $size');
          }
        }
        if (mode == AgeMode.toddler) {
          problems.addAll(visibleText(tester).map((t) => '$where: text "$t"'));
        }
      }

      for (final route in [
        AppRoutes.album,
        AppRoutes.sticker('bunny'),
        AppRoutes.wardrobe,
        AppRoutes.daily,
      ]) {
        await app.go(route);
        check(route);
        // Every tile once in full view.
        for (final list in ['album-grid', 'wardrobe-tiles']) {
          if (key(list).evaluate().isEmpty) continue;
          for (var i = 0; i < 20; i++) {
            await tester.drag(key(list), const Offset(0, -100));
            await app.advance(0.3);
            for (final tile in find.byType(RewardTile).evaluate()) {
              final size = (tile.renderObject! as RenderBox).size;
              if (size.shortestSide < least) {
                problems.add('$route: ${tile.widget.key} is only $size');
              }
            }
          }
        }
      }
      await app.go(AppRoutes.dailyPlay);
      await app.winDaily();
      check('daily reward');
      await app.tap('daily-replay', wait: 1);
      await app.winDaily();
      check('daily reward, replay');
      await app.go(AppRoutes.daily);
      check('daily, done');
      expect(problems, isEmpty);
    });
  }

  testWidgets('all lessons done: the shelf has no Continue, nothing breaks', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(done: everything(), daysDone: 36);
    expect(find.byType(ContinueButton), findsNothing);
    expect(find.byType(MapScreen), findsOneWidget);
    await app.tap('map-daily');
    expect(app.location, AppRoutes.daily);
  });

  testWidgets('leaving the album before it has loaded marks nothing', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.boot(done: _some);
    await tester.tap(key('map-album'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await app.advance(1);
    expect(tester.takeException(), isNull);
    expect(app.location, AppRoutes.map);
    expect(find.byType(RewardTile), findsNothing);
  });
}

/// Like [TestFeedback], without its own database.
class _SharedDatabase extends TestFeedback {
  // The database override is the last one of the list.
  @override
  List<Override> get overrides =>
      super.overrides.sublist(0, super.overrides.length - 1);
}
