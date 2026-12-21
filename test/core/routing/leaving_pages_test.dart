import 'dart:async';

import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('disposing a wrapped page keeps the shared pause', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final pages = container.read(leavingPagesProvider);
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navKey,
          navigatorObservers: [pages],
          home: const Scaffold(body: Text('home')),
        ),
      ),
    );

    unawaited(
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const CalmAfterLeaving(
            child: Scaffold(body: Text('child')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('child'), findsOneWidget);

    navKey.currentState!.pop();
    // Let the page animate out and be disposed, well inside 400 ms.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // Remove the route completely so its CalmAfterLeaving is disposed.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SizedBox()),
      ),
    );
    expect(find.byType(CalmAfterLeaving), findsNothing);
    expect(pages.isLeaving, isTrue);

    await tester.pump(LeavingPages.shortest);
    expect(pages.isLeaving, isFalse);
  });
}
