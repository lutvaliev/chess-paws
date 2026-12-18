import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/oops_view.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/rewards/album_screen.dart';
import 'package:chess_paws/features/rewards/sticker_screen.dart';
import 'package:chess_paws/features/rewards/wardrobe_screen.dart';
import 'package:chess_paws/features/rewards/widgets/reward_tile.dart';
import 'package:chess_paws/features/rewards/widgets/wardrobe_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';

/// Saving a costume or theme fails.
class _FullDisk extends SettingsRepository {
  _FullDisk(super._db);

  bool full = false;

  /// Saving a costume takes this long.
  Duration delay = Duration.zero;

  @override
  Future<void> setCostume(String profileId, String? costumeId) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (full) throw StateError('disk full');
    await super.setCostume(profileId, costumeId);
  }
}

void main() {
  // Columns depend on how wide the names are.
  setUpAll(loadRealFont);

  StickerState sticker(WidgetTester tester, String id) => tester
      .widget<Sticker>(
        find
            .descendant(
              of: find.byKey(ValueKey('sticker-$id')),
              matching: find.byType(Sticker),
            )
            .first,
      )
      .state;

  RewardTileState costume(WidgetTester tester, String id) => tester
      .widget<CostumeTileArt>(
        find.descendant(
          of: find.byKey(ValueKey('costume-$id')),
          matching: find.byType(CostumeTileArt),
        ),
      )
      .state;

  Future<StoredSettings> settings(AppHarness app) =>
      app.container.read(settingsRepositoryProvider).load(kDefaultProfileId);

  group('album', () {
    testWidgets('new marks stay during the visit and are gone at the next', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(done: {'bunny_j1': 1, 'beaver_j1': 1});
      expect(
        find.bySemanticsLabel('Sticker album, something new inside'),
        findsOneWidget,
      );
      await app.tap('map-album', wait: 1);
      expect(app.feedback.voice.keys.last, AlbumScreen.newKey);
      expect(sticker(tester, 'bunny'), StickerState.isNew);
      expect(sticker(tester, 'beaver'), StickerState.isNew);
      expect(sticker(tester, 'lion'), StickerState.undiscovered);

      // A look at one ends its own mark only.
      await app.tap('sticker-bunny', wait: 1);
      expect(app.location, AppRoutes.sticker('bunny'));
      expect(app.feedback.voice.keys.reversed.take(2), [
        'uhu.sticker.bunny.fact',
        'uhu.sticker.bunny.name',
      ]);
      expect(app.container.read(seenRewardsProvider).value, {
        'sticker:bunny',
      });
      await app.tap('sticker-back', wait: 1);
      expect(app.location, AppRoutes.album);
      expect(sticker(tester, 'bunny'), StickerState.earned);
      expect(sticker(tester, 'beaver'), StickerState.isNew);

      await app.go(AppRoutes.map);
      expect(find.bySemanticsLabel('Sticker album'), findsOneWidget);
      await app.tap('map-album', wait: 1);
      expect(app.feedback.voice.keys.last, AlbumScreen.welcomeKey);
      expect(sticker(tester, 'beaver'), StickerState.earned);
    });

    testWidgets('going to the wardrobe also ends the marks', (tester) async {
      final app = AppHarness(tester);
      await app.boot(done: {'bunny_j1': 3});
      await app.go(AppRoutes.album);
      await app.tap('tab-wardrobe', wait: 1);
      expect(app.location, AppRoutes.wardrobe);
      expect(costume(tester, 'scarf_red'), RewardTileState.isNew);
      await app.tap('tab-album', wait: 1);
      expect(sticker(tester, 'bunny'), StickerState.earned);
      expect(app.feedback.voice.keys.last, AlbumScreen.welcomeKey);
    });

    testWidgets('a hidden sticker gives a hint and stays here', (tester) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.album);
      expect(app.feedback.voice.keys.last, AlbumScreen.emptyKey);
      await app.tap('sticker-lion');
      expect(app.location, AppRoutes.album);
      expect(app.feedback.sfx.played.last, Sfx.mapSleeping);
      final hint = app.feedback.voice.keys.last;
      expect(hint, startsWith('uhu.sticker'));
      expect(hint, endsWith('hint'));
      // Again and again.
      await app.tap('sticker-lion');
      expect(app.feedback.voice.keys.last, hint);
    });

    testWidgets('opens at the first new sticker', (tester) async {
      final app = AppHarness(tester);
      await app.boot(daysDone: 1);
      await app.go(AppRoutes.album);
      final leaf = tester.getRect(find.byKey(const ValueKey('sticker-leaf_1')));
      expect(leaf.bottom, lessThanOrEqualTo(667 - BottomFade.height));
      expect(leaf.top, greaterThan(140));
    });

    testWidgets('no catalog: oops, nothing marked', (tester) async {
      final app = AppHarness(tester);
      await app.boot(
        overrides: [
          rewardCatalogProvider.overrideWith((ref) async => RewardCatalog()),
        ],
      );
      for (final route in [AppRoutes.album, AppRoutes.wardrobe]) {
        await app.go(route);
        expect(find.byType(OopsView), findsOneWidget);
        expect(app.feedback.voice.keys.last, OopsView.voiceKey);
      }
      await app.tap('oops-map', wait: 1);
      expect(app.location, AppRoutes.map);
    });

    testWidgets('links to hidden or unknown stickers lead to the album', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(done: {'bunny_j1': 1});
      for (final id in ['lion', 'nobody']) {
        await app.go(AppRoutes.sticker(id));
        expect(app.location, AppRoutes.album, reason: id);
        expect(find.byType(StickerScreen), findsNothing);
      }
    });
  });

  group('wardrobe', () {
    testWidgets('a choice is worn and saved at once', (tester) async {
      final app = AppHarness(tester);
      await app.boot(done: {'board_j1': 3, 'board_j2': 3, 'board_j3': 3});
      await app.go(AppRoutes.wardrobe);
      expect(app.feedback.voice.keys.last, WardrobeScreen.welcomeKey);
      expect(costume(tester, 'none'), RewardTileState.chosen);
      await app.tap('costume-hat_straw', wait: 0.1);
      expect(costume(tester, 'hat_straw'), RewardTileState.chosen);
      expect((await settings(app)).costumeId, 'hat_straw');
      expect(app.feedback.sfx.played.last, Sfx.lessonFound);
      expect(app.feedback.voice.keys.last, 'uhu.costume.hat_straw.name');
      // Again: stays on.
      await app.tap('costume-hat_straw');
      expect((await settings(app)).costumeId, 'hat_straw');
      expect(app.feedback.sfx.played.last, Sfx.select);
      await app.tap('costume-none');
      expect((await settings(app)).costumeId, isNull);
      expect(app.feedback.voice.keys.last, WardrobeScreen.noneKey);
      expect(app.feedback.sfx.played.last, Sfx.returnHome);
    });

    testWidgets('hidden things cannot be worn', (tester) async {
      final app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.wardrobe);
      expect(app.feedback.voice.keys.last, WardrobeScreen.emptyKey);
      await app.tap('costume-hat_wizard');
      await tester.ensureVisible(find.byKey(const ValueKey('theme-winter')));
      await app.tap('theme-winter');
      final saved = await settings(app);
      expect(saved.costumeId, isNull);
      expect(saved.boardThemeId, isNull);
      expect(costume(tester, 'hat_wizard'), RewardTileState.undiscovered);
      expect(app.feedback.voice.keys.last, 'uhu.theme.common.hint');
    });

    testWidgets('a failed save goes back to the saved choice', (tester) async {
      final app = AppHarness(tester);
      late _FullDisk disk;
      await app.boot(
        done: {'board_j1': 3, 'board_j2': 3, 'board_j3': 3},
        costume: 'scarf_red',
        overrides: [
          settingsRepositoryProvider.overrideWith(
            (ref) => disk = _FullDisk(ref.watch(appDatabaseProvider)),
          ),
        ],
      );
      await app.go(AppRoutes.wardrobe);
      disk.full = true;
      await app.tap('costume-hat_straw');
      expect(costume(tester, 'scarf_red'), RewardTileState.chosen);
      expect(costume(tester, 'hat_straw'), isNot(RewardTileState.chosen));
      expect(app.feedback.voice.keys.last, OopsView.voiceKey);
    });
  });

  for (final mode in AgeMode.values) {
    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(820, 1180),
    ]) {
      testWidgets('map buttons, ${mode.name}, $size: big, no overlap', (
        tester,
      ) async {
        final app = AppHarness(tester);
        await app.boot(mode: mode, size: size, textScale: 1.5);
        expect(tester.takeException(), isNull);
        final rects = [
          for (final f in [
            find.byKey(const ValueKey('map-continue')),
            find.byKey(const ValueKey('map-album')),
            find.byKey(const ValueKey('map-daily')),
            find.bySemanticsLabel('Mini-games'),
            if (mode == AgeMode.junior)
              find.bySemanticsLabel('Play against a forest friend'),
          ])
            tester.getRect(f.last),
        ];
        for (final (i, a) in rects.indexed) {
          expect(
            a.shortestSide,
            greaterThanOrEqualTo(mode == AgeMode.toddler ? 64 : 48),
          );
          expect((Offset.zero & size).expandToInclude(a), Offset.zero & size);
          for (final b in rects.skip(i + 1)) {
            expect(a.overlaps(b), isFalse, reason: '$a $b');
          }
        }
      });
    }
  }

  for (final id in [null, for (final c in Costume.values) c.id]) {
    for (final square in const [76.0, 88.0]) {
      testWidgets('preview: $id keeps clear of the frame, $square', (
        tester,
      ) async {
        final key = GlobalKey();
        await tester.pumpWidget(
          testApp(
            Center(
              child: RepaintBoundary(
                key: key,
                child: WardrobePreview(
                  costumeId: id,
                  themeId: 'meadow',
                  square: square,
                  label: '',
                  hops: 0,
                ),
              ),
            ),
            TestFeedback(),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        late ByteData pixels;
        late int width;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          width = image.width;
          pixels = (await image.toByteData())!;
        });
        final colors = ChessPawsColors.boardTheme('meadow');
        final board = {
          for (final c in [colors.lightSquare, colors.darkSquare])
            c.toARGB32() & 0xFFFFFF,
        };
        int at(int x, int y) => pixels.getUint32((y * width + x) * 4) >> 8;
        // Just inside the frame there is nothing but the squares. (The
        // rounded corners and the line between two squares are left out.)
        const f = WardrobePreview.frame;
        final right = (f + square * 3).round();
        final bottom = (f + square * 2).round();
        for (var d = 1; d <= 2; d++) {
          for (var x = f.round() + 8; x < right - 8; x++) {
            if ((x - f) % square < 2 || (x - f) % square > square - 2) continue;
            expect(board, contains(at(x, f.round() + d)), reason: 'top $x');
            expect(board, contains(at(x, bottom - 1 - d)), reason: 'foot $x');
          }
          for (var y = f.round() + 8; y < bottom - 8; y++) {
            if ((y - f) % square < 2 || (y - f) % square > square - 2) continue;
            expect(board, contains(at(f.round() + d, y)), reason: 'left $y');
            expect(board, contains(at(right - 1 - d, y)), reason: 'right $y');
          }
        }
      });
    }
  }

  testWidgets('a failed costume leaves a later theme alone', (tester) async {
    final app = AppHarness(tester);
    late _FullDisk disk;
    await app.boot(
      done: {for (var i = 0; i < 5; i++) 'r$i': 3},
      overrides: [
        settingsRepositoryProvider.overrideWith(
          (ref) => disk = _FullDisk(ref.watch(appDatabaseProvider)),
        ),
      ],
    );
    await app.go(AppRoutes.wardrobe);
    disk
      ..full = true
      ..delay = const Duration(seconds: 2);
    await app.tap('costume-hat_straw', wait: 0.2);
    expect(costume(tester, 'hat_straw'), RewardTileState.chosen);
    await tester.ensureVisible(find.byKey(const ValueKey('theme-winter')));
    await app.tap('theme-winter', wait: 3);
    final preview = tester.widget<WardrobePreview>(
      find.byType(WardrobePreview),
    );
    expect(preview.costumeId, isNull, reason: 'only the costume goes back');
    expect(preview.themeId, 'winter');
    expect((await settings(app)).boardThemeId, 'winter');
  });

  for (final mode in AgeMode.values) {
    for (final route in [AppRoutes.album, AppRoutes.wardrobe]) {
      testWidgets('no voice, ${mode.name}, $route: the welcome is shown', (
        tester,
      ) async {
        final app = AppHarness(
          tester,
          feedback: TestFeedback(
            voice: FakeVoice(
              audible: false,
              lineDuration: const Duration(seconds: 4),
            ),
          ),
        );
        await app.boot(
          mode: mode,
          locale: const Locale('az'),
          done: {if (mode == AgeMode.toddler) 'bunny_t1': 3 else 'bunny_j1': 3},
        );
        await app.go(route);
        final bubble = tester.widget<UhuBubble>(find.byType(UhuBubble));
        if (mode == AgeMode.toddler) {
          expect(bubble.picture, isNotNull);
          expect(visibleText(tester), isEmpty);
        } else {
          expect(bubble.text, app.feedback.voice.keys.last);
        }
      });
    }
  }

  for (final size in const [Size(320, 568), Size(375, 667)]) {
    testWidgets('3-5 without a voice, $size: the bubble covers nothing', (
      tester,
    ) async {
      final app = AppHarness(
        tester,
        feedback: TestFeedback(
          voice: FakeVoice(
            audible: false,
            lineDuration: const Duration(seconds: 2),
          ),
        ),
      );
      await app.boot(
        mode: AgeMode.toddler,
        size: size,
        done: {'board_t1': 3},
      );
      final voice = app.feedback.voice..audible = true;
      await app.go(AppRoutes.wardrobe);
      expect(find.byType(UhuBubble), findsNothing);
      final preview = find.byType(WardrobePreview);
      final place = tester.getRect(preview);
      voice.audible = false;

      void expectClear(String when) {
        final bubble = tester.getRect(find.byType(UhuBubble));
        expect(tester.getRect(preview), place, reason: '$when: no jump');
        for (final f in [
          preview,
          find.byKey(const ValueKey('wardrobe-tiles')),
          find.byKey(const ValueKey('tab-album')),
          find.byKey(const ValueKey('tab-wardrobe')),
          find.byType(IconButton).first,
          find.byType(IconButton).last,
        ]) {
          expect(
            bubble.overlaps(tester.getRect(f)),
            isFalse,
            reason: '$when: $f',
          );
        }
      }

      // Repeat, trying things on, and a hint.
      await tester.tap(find.byType(IconButton).last);
      await app.advance(0.3);
      expectClear('welcome');
      await app.tap('costume-scarf_red');
      expectClear('worn');
      await app.tap('costume-hat_wizard');
      expectClear('hint');
      // The whole preview is in view, and tiles below it.
      expect((Offset.zero & size).expandToInclude(place), Offset.zero & size);
      expect(size.height - place.bottom, greaterThan(150));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('new costumes and boards are read out as new', (tester) async {
    final app = AppHarness(tester);
    await app.boot(done: {for (var i = 0; i < 5; i++) 'r$i': 3});
    await app.go(AppRoutes.wardrobe);
    String label(String key) =>
        tester.widget<RewardTile>(find.byKey(ValueKey(key))).label;
    expect(label('costume-hat_straw'), endsWith(', new'));
    expect(label('theme-winter'), endsWith(', new'));
    expect(label('costume-none'), isNot(endsWith(', new')));
    expect(label('theme-meadow'), isNot(endsWith(', new')));
    expect(label('costume-hat_winter'), contains('not found yet'));
    await app.go(AppRoutes.map);
    await app.go(AppRoutes.wardrobe);
    expect(label('costume-hat_straw'), isNot(endsWith(', new')));
    expect(label('theme-winter'), isNot(endsWith(', new')));
  });

  group('costume and theme on the boards', () {
    Color dark(WidgetTester tester) => ChessPawsColors.of(
      tester.element(find.byType(ChessBoard).last),
    ).darkSquare;
    Costume? worn(WidgetTester tester) =>
        CostumeScope.of(tester.element(find.byType(ChessBoard).last));

    testWidgets('every board; meadow in the lessons of chapter "board"', (
      tester,
    ) async {
      final app = AppHarness(tester);
      final winter = ChessPawsColors.boardTheme('winter').darkSquare;
      final meadow = ChessPawsColors.boardTheme('meadow').darkSquare;
      expect(winter, isNot(meadow));
      await app.boot(
        done: {
          for (final l in ['board_j1', 'board_j2', 'board_j3', 'bunny_j1'])
            l: 3,
        },
        costume: 'hat_straw',
        theme: 'winter',
      );
      for (final (route, color) in [
        (AppRoutes.dailyPlay, winter),
        (AppRoutes.minigame('carrots_j1'), winter),
        (AppRoutes.playAgainst('hedgehog'), winter),
        (AppRoutes.lesson('bunny_j1'), winter),
        (AppRoutes.lesson('board_j1'), meadow),
      ]) {
        await app.go(route, wait: 3);
        final start = find.byKey(const ValueKey('lesson-play'));
        if (start.evaluate().isNotEmpty) {
          await app.tap('lesson-play', wait: 2);
        }
        expect(dark(tester), color, reason: route);
        expect(worn(tester), Costume.hatStraw, reason: route);
      }
    });
  });

  for (final route in [
    AppRoutes.album,
    AppRoutes.wardrobe,
    AppRoutes.sticker('bunny'),
  ]) {
    testWidgets('3-5, $route: no text, targets of 64', (tester) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: AgeMode.toddler,
        size: const Size(320, 568),
        done: {'bunny_t1': 3},
      );
      // Uhu cannot be heard: pictures only.
      app.feedback.voice.audible = false;
      await app.go(route);
      expect(tester.takeException(), isNull);
      expect(visibleText(tester), isEmpty);
      final hidden = find.byKey(const ValueKey('sticker-lion'));
      if (route == AppRoutes.album) {
        await tester.tap(hidden);
        await app.advance(0.5);
        expect(visibleText(tester), isEmpty);
        expect(tester.takeException(), isNull);
      }
      for (final tile in find.byType(RewardTile).evaluate()) {
        expect(
          (tile.renderObject! as RenderBox).size.shortestSide,
          greaterThanOrEqualTo(64),
        );
      }
      for (final key in [
        'tab-album',
        'tab-wardrobe',
        'preview-0',
        'sticker-back',
      ]) {
        final f = find.byKey(ValueKey(key));
        if (f.evaluate().isEmpty) continue;
        expect(
          tester.getSize(f.last).shortestSide,
          greaterThanOrEqualTo(64),
          reason: key,
        );
      }
    });

    for (final lang in ['az', 'ru', 'en']) {
      testWidgets('$lang, $route: fits a small phone with large text', (
        tester,
      ) async {
        final app = AppHarness(tester);
        await app.boot(
          locale: Locale(lang),
          size: const Size(320, 568),
          textScale: 1.5,
          done: {'bunny_j1': 3, 'beaver_j1': 3, 'board_j1': 3},
        );
        await app.go(route);
        expect(tester.takeException(), isNull);
        expect(visibleText(tester), isNotEmpty);
        // The longest way down.
        for (final list in ['album-grid', 'wardrobe-tiles']) {
          final f = find.byKey(ValueKey(list));
          if (f.evaluate().isEmpty) continue;
          await tester.drag(f, const Offset(0, -3000));
          await app.advance(1);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
