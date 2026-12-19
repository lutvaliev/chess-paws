import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/real_text.dart';

/// Every text of Stage 7 in the app's own font, up to 200 %.
void main() {
  setUpAll(loadRealFont);

  for (final lang in ['az', 'ru', 'en']) {
    for (final size in const [
      Size(320, 568),
      Size(375, 667),
      Size(820, 1180),
    ]) {
      for (final scale in [1.0, 1.5, 2.0]) {
        if (size.width > 320 && scale == 1.5) continue;
        final at = '$lang, ${size.width.round()}, $scale';

        Future<AppHarness> boot(
          WidgetTester tester, {
          AgeMode mode = AgeMode.junior,
          int? limit,
          int played = 65 * 60,
        }) async {
          final app = AppHarness(tester);
          await app.boot(
            mode: mode,
            locale: Locale(lang),
            size: size,
            textScale: scale,
            animal: ForestAnimal.beaver,
            nickname: 'Мшщжюфыъэцйё',
            limit: limit,
            playedSeconds: played,
            done: {
              for (final l in ['bunny', 'beaver', 'board', 'carrots'])
                for (var i = 1; i <= 2; i++)
                  '${l}_${mode == AgeMode.junior ? 'j' : 't'}$i': i,
              if (mode == AgeMode.junior) 'board_t1': 3,
              'play_hedgehog': 3,
            },
          );
          return app;
        }

        /// Looks at the whole scrolling page.
        Future<void> check(WidgetTester tester, String what) async {
          expect(tester.takeException(), isNull, reason: what);
          expect(textProblems(tester), isEmpty, reason: what);
        }

        testWidgets('zone, $at', (tester) async {
          final app = await boot(tester, limit: 60);
          await app.go(AppRoutes.grownUps);
          await check(tester, 'gate');
          await app.openZone();
          await check(tester, 'home');
          for (final route in [
            AppRoutes.grownUpsProgress,
            AppRoutes.grownUpsProfile,
            AppRoutes.grownUpsSettings,
            AppRoutes.grownUpsTime,
            AppRoutes.grownUpsData,
          ]) {
            await app.go(route);
            await check(tester, route);
          }
          await app.tap('data-delete');
          await check(tester, 'delete');
          await app.advance(0.5);
          await app.tap('delete-cancel');
          await app.go(AppRoutes.grownUpsTime);
          await app.tap('time-lift');
          await check(tester, 'lifted');
        });

        testWidgets('zone at 3-5, $at', (tester) async {
          final app = await boot(tester, mode: AgeMode.toddler);
          await app.openZone();
          for (final route in [
            AppRoutes.grownUpsProgress,
            AppRoutes.grownUpsProfile,
            AppRoutes.grownUpsSettings,
          ]) {
            await app.go(route);
            await check(tester, route);
          }
          // "Always on" and its check mark stand on one line.
          final l10n = lookupAppLocalizations(Locale(lang));
          final words = tester.getRect(find.text(l10n.settingsAlwaysOn));
          final icon = tester.getRect(
            find.descendant(
              of: find.byKey(const ValueKey('switch-voice')),
              matching: find.byIcon(Icons.check_rounded),
            ),
          );
          if (lang == 'ru' && size.width == 320 && scale == 2) {
            // Too wide for one line: one above the other.
            expect(icon.center.dx, closeTo(words.center.dx, 1));
          } else {
            expect(icon.center.dy, closeTo(words.center.dy, 1));
            expect(icon.right, lessThanOrEqualTo(words.left));
          }
        });

        testWidgets('bedtime and album, $at', (tester) async {
          final app = await boot(tester, played: 0, limit: 15);
          for (final route in [AppRoutes.album, AppRoutes.wardrobe]) {
            await app.go(route);
            expect(tester.takeException(), isNull, reason: route);
          }
          await app.play(minutes: 16);
          await app.advance(1);
          expect(app.path, AppRoutes.bedtime);
          expect(
            find.byKey(const ValueKey('bedtime-see-you')),
            findsOneWidget,
          );
          await check(tester, 'bedtime');
        });
      }
    }
  }
}
