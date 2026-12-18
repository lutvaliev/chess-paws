import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

/// Layering and clipping of the Stage 6 screens in both modes. Text uses the
/// test font (boxes).
void main() {
  for (final mode in AgeMode.values) {
    final t = mode == AgeMode.toddler ? 't' : 'j';

    Future<AppHarness> boot(
      WidgetTester tester, {
      int daysDone = 2,
      String? costume,
      String? theme,
      Map<String, int>? done,
      Size size = const Size(375, 667),
    }) async {
      final app = AppHarness(
        tester,
        feedback: TestFeedback(
          voice: FakeVoice(lineDuration: const Duration(milliseconds: 100)),
        ),
      );
      await app.boot(
        mode: mode,
        size: size,
        daysDone: daysDone,
        animal: ForestAnimal.fox,
        costume: costume,
        theme: theme,
        done:
            done ??
            {
              for (final l in ['bunny', 'beaver', 'board'])
                for (var i = 1; i <= 2; i++) '${l}_$t$i': 3,
            },
      );
      return app;
    }

    Future<void> golden(String name) => expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('goldens/${name}_${mode.name}.png'),
    );

    testWidgets('map bottom, ${mode.name}', (tester) async {
      await boot(tester, costume: 'hat_straw', done: {'board_${t}1': 3});
      await golden('map_bottom');
    });

    testWidgets('map bottom on a small phone, ${mode.name}', (tester) async {
      await boot(tester, size: const Size(320, 568), done: {});
      await golden('map_bottom_small');
    });

    testWidgets('daily introduction, ${mode.name}', (tester) async {
      final app = await boot(tester);
      await app.go(AppRoutes.daily);
      await golden('daily_intro');
    });

    testWidgets('daily reward, ${mode.name}', (tester) async {
      final app = await boot(tester);
      await app.go(AppRoutes.dailyPlay);
      await app.winDaily();
      await golden('daily_reward');
    });

    testWidgets('album, ${mode.name}', (tester) async {
      final app = await boot(tester);
      // The bunny was looked at before.
      await app.go(AppRoutes.sticker('bunny'));
      await app.go(AppRoutes.album);
      await app.tap('sticker-lion');
      await golden('album');
    });

    testWidgets('sticker detail, ${mode.name}', (tester) async {
      final app = await boot(tester);
      await app.go(AppRoutes.sticker('beaver'));
      await golden('sticker');
    });

    testWidgets('wardrobe, ${mode.name}', (tester) async {
      final app = await boot(tester, costume: 'hat_straw', theme: 'winter');
      await app.go(AppRoutes.wardrobe);
      await golden('wardrobe');
    });

    testWidgets('wardrobe on a tablet, ${mode.name}', (tester) async {
      final app = await boot(
        tester,
        costume: 'hat_straw',
        size: const Size(820, 1180),
      );
      await app.go(AppRoutes.wardrobe);
      await golden('wardrobe_tablet');
    });
  }
}
