import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fakes.dart';

/// Layering and clipping of the Stage 7 screens. Text uses the test font
/// (boxes).
void main() {
  for (final mode in AgeMode.values) {
    final t = mode == AgeMode.toddler ? 't' : 'j';

    Future<AppHarness> boot(
      WidgetTester tester, {
      Size size = const Size(375, 667),
      int played = 65 * 60,
    }) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: mode,
        size: size,
        animal: ForestAnimal.fox,
        nickname: 'Nika',
        limit: 60,
        playedSeconds: played,
        done: {
          for (final l in ['bunny', 'beaver', 'board'])
            for (var i = 1; i <= 2; i++) '${l}_$t$i': i,
        },
      );
      return app;
    }

    Future<void> golden(String name) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/${name}_${mode.name}.png'),
    );

    for (final (name, size) in const [
      ('small', Size(320, 568)),
      ('phone', Size(375, 667)),
      ('tablet', Size(820, 1180)),
    ]) {
      testWidgets('bedtime, $name, ${mode.name}', (tester) async {
        await boot(tester, size: size);
        await golden('bedtime_$name');
      });
    }

    testWidgets('mini-game reward with only the house, ${mode.name}', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: TestFeedback().overrides,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MinigameReward(
                stars: 2,
                mode: mode,
                onHub: () {},
                onReplay: null,
                onRepeat: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await golden('minigame_reward_house');
    });

    testWidgets('zone screens, ${mode.name}', (tester) async {
      final app = await boot(tester);
      await app.openZone();
      await golden('zone_home');
      for (final name in ['progress', 'profile', 'settings', 'time', 'data']) {
        await app.go('${AppRoutes.grownUps}/$name');
        await golden('zone_$name');
        if (name == 'settings' && mode == AgeMode.junior) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('switch-coordinates')),
          );
          await app.advance(0.5);
          await golden('zone_settings_end');
        }
      }
      await app.tap('data-delete');
      await app.advance(1);
      await golden('zone_delete');
    });

    testWidgets('gate pause, ${mode.name}', (tester) async {
      final app = await boot(tester, played: 0);
      await app.go(AppRoutes.grownUps);
      await app.holdGate();
      for (var i = 0; i < 3; i++) {
        await app.typeAtGate(app.gateNumber == 55 ? 66 : 55);
      }
      await golden('gate_pause');
    });

    testWidgets('album with a nickname, ${mode.name}', (tester) async {
      final app = await boot(tester, played: 0);
      await app.go(AppRoutes.album);
      await golden('album_nickname');
    });
  }
}
