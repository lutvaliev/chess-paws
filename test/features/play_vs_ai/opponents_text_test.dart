import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/features/play_vs_ai/opponents_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/real_text.dart';

/// The opponents list in the app's own font at 200 % on the smallest phone.
/// (A file of its own: the real font must not reach the goldens.)
void main() {
  setUpAll(loadRealFont);

  for (final lang in ['az', 'en', 'ru']) {
    testWidgets('opponents, $lang, 320, 2.0: no broken words', (tester) async {
      final app = AppHarness(tester);
      await app.boot(
        locale: Locale(lang),
        size: const Size(320, 568),
        textScale: 2,
      );
      await app.go(AppRoutes.play);
      expect(find.byType(OpponentsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(textProblems(tester), isEmpty);
    });
  }
}
