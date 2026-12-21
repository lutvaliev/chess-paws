import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => debugDisableIdleLoops = false);
  tearDown(() => debugDisableIdleLoops = true);

  double lift(WidgetTester tester) => -tester
      .widget<Transform>(
        find.descendant(
          of: find.byType(IdleBounce),
          matching: find.byType(Transform),
        ),
      )
      .transform
      .getTranslation()
      .y;

  Future<void> show(
    WidgetTester tester, {
    bool reduced = false,
    bool enabled = true,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: IdleBounce(
          enabled: enabled,
          child: const SizedBox.square(dimension: 40),
        ),
      ),
    ),
  );

  testWidgets('hops, then rests without asking for frames', (tester) async {
    await show(tester);
    await tester.pump(const Duration(milliseconds: 450));
    expect(lift(tester), closeTo(10, 0.01));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    // Resting: still, and no frame is scheduled.
    expect(lift(tester), 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // The next hop comes after the rest.
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump(const Duration(milliseconds: 450));
    expect(lift(tester), greaterThan(5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion: nothing moves', (tester) async {
    await show(tester, reduced: true);
    await tester.pump(const Duration(milliseconds: 450));
    expect(lift(tester), 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('disposed while resting leaves no timer behind', (tester) async {
    await show(tester);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(lift(tester), 0);
    await tester.pumpWidget(const SizedBox());
    // flutter_test fails the test if the rest timer were still pending.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('switched off and on again, it hops again', (tester) async {
    await show(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await show(tester, enabled: false);
    expect(lift(tester), 0);
    await tester.pump(const Duration(seconds: 3));
    expect(lift(tester), 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(tester);
    await tester.pump(const Duration(milliseconds: 450));
    expect(lift(tester), closeTo(10, 0.01));
    await tester.pumpWidget(const SizedBox());
  });
}
