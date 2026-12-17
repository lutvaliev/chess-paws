import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpApp(WidgetTester tester, Locale locale) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('Uhu greets in Russian', (tester) async {
    await pumpApp(tester, const Locale('ru'));
    expect(find.textContaining('совёнок Уху'), findsOneWidget);
  });

  testWidgets('Uhu greets in Azerbaijani', (tester) async {
    await pumpApp(tester, const Locale('az'));
    expect(find.textContaining('Uhuyam'), findsOneWidget);
  });

  testWidgets('Uhu greets in English', (tester) async {
    await pumpApp(tester, const Locale('en'));
    expect(find.textContaining('Uhu the owl'), findsOneWidget);
  });

  testWidgets('unknown route shows a way back home', (tester) async {
    final container = await pumpApp(tester, const Locale('en'));
    container.read(routerProvider).go('/no-such-glade');
    await tester.pumpAndSettle();
    expect(find.textContaining('lost in the forest'), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Uhu the owl'), findsOneWidget);
  });
}
