import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;

  Future<ProviderContainer> pumpApp(WidgetTester tester, Locale locale) async {
    feedback = TestFeedback();
    usePhoneScreen(tester);
    final container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await tester.pumpAndSettle();
    // First open: the greeting comes 700 ms after the map is visible.
    await tester.pump(MapScreen.firstGreetingDelay);
    await tester.pumpAndSettle();
    return container;
  }

  for (final (code, label) in const [
    ('ru', 'Карта леса'),
    ('az', 'Meşə xəritəsi'),
    ('en', 'Forest map'),
  ]) {
    testWidgets('the forest map opens in $code and Uhu greets', (
      tester,
    ) async {
      await pumpApp(tester, Locale(code));
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsWidgets);
      expect(feedback.voice.keys, contains('uhu.map.greeting.first'));
    });
  }

  testWidgets('unknown route shows a way back home', (tester) async {
    final container = await pumpApp(tester, const Locale('en'));
    container.read(routerProvider).go('/no-such-glade');
    await tester.pumpAndSettle();
    expect(find.textContaining('lost in the forest'), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsOneWidget);
  });
}
