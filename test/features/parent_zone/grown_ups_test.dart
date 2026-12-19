import 'dart:math' as math;

import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/monotonic_clock.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/parent_zone/gate_challenge.dart';
import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:chess_paws/features/parent_zone/parental_gate.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  group('GateChallenge', () {
    test('numbers are 21-99 without round tens and change every time', () {
      final gate = GateChallenge(random: math.Random(1));
      for (var i = 0; i < 500; i++) {
        final before = gate.number;
        expect(before, inInclusiveRange(21, 99));
        expect(before % 10, isNot(0));
        expect(gate.accepts('$before'), isTrue);
        expect(gate.accepts('${before + 1}'), isFalse);
        gate.next();
        expect(gate.number, isNot(before));
      }
      expect(gate.accepts(''), isFalse);
    });

    test('every number has words in every language', () {
      for (final lang in ['az', 'ru', 'en']) {
        final l10n = lookupAppLocalizations(Locale(lang));
        final seen = <String>{};
        for (var t = 2; t <= 9; t++) {
          expect(l10n.numberTens('n$t'), isNotEmpty);
          seen.add(l10n.numberTens('n$t'));
        }
        for (var o = 1; o <= 9; o++) {
          expect(l10n.numberOnes('n$o'), isNotEmpty);
          seen.add(l10n.numberOnes('n$o'));
        }
        expect(seen, hasLength(17), reason: lang);
      }
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(
        ru.numberTwoDigit(ru.numberTens('n4'), ru.numberOnes('n7')),
        'сорок семь',
      );
    });
  });

  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> pumpApp(
    WidgetTester tester, {
    AgeMode mode = AgeMode.junior,
  }) async {
    feedback = TestFeedback();
    usePhoneScreen(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    container = ProviderContainer(
      overrides: [
        ...feedback.overrides,
        monotonicClockProvider.overrideWithValue(
          () => tester.binding.clock.now().difference(DateTime(2020)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, mode);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
  }

  Future<void> hold(WidgetTester tester, Duration time) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('gate-hold'))),
    );
    await tester.pump();
    await tester.pump(time);
    await gesture.up();
    await tester.pump();
  }

  /// The number on screen, read from its words.
  int shown(WidgetTester tester) {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final words = tester
        .widget<Text>(find.byKey(const ValueKey('gate-words')))
        .data;
    for (var t = 2; t <= 9; t++) {
      for (var o = 1; o <= 9; o++) {
        if (l10n.numberTwoDigit(
              l10n.numberTens('n$t'),
              l10n.numberOnes('n$o'),
            ) ==
            words) {
          return t * 10 + o;
        }
      }
    }
    fail('unknown words: $words');
  }

  Future<void> type(WidgetTester tester, int number) async {
    for (final digit in '$number'.split('')) {
      final key = find.byKey(ValueKey('gate-$digit'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('gate: short hold fails, wrong number re-asks, right opens', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('map-grown-ups')));
    await tester.pumpAndSettle();
    expect(feedback.voice.keys.last, ParentalGate.voiceKey);
    expect(find.byKey(const ValueKey('language-az')), findsNothing);

    await hold(tester, const Duration(seconds: 2));
    expect(find.byKey(const ValueKey('gate-words')), findsNothing);
    await hold(tester, const Duration(milliseconds: 3100));
    expect(find.byKey(const ValueKey('gate-words')), findsOneWidget);

    final first = shown(tester);
    await type(tester, first == 99 ? 98 : first + 1);
    expect(find.byKey(const ValueKey('language-az')), findsNothing);
    expect(shown(tester), isNot(first));

    await type(tester, shown(tester));
    await tester.tap(find.byKey(const ValueKey('zone-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-az')), findsOneWidget);

    // Language changes at once and is saved.
    await tester.tap(find.byKey(const ValueKey('language-az')));
    await tester.pumpAndSettle();
    expect(find.text('Dil və səs'), findsOneWidget);
    final s = await container
        .read(settingsRepositoryProvider)
        .load(kDefaultProfileId);
    expect(s.languageCode, 'az');
    expect(container.read(appLocaleProvider), const Locale('az'));

    // Leaving the app closes the gate again.
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-az')), findsNothing);
    expect(find.byKey(const ValueKey('gate-hold')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('gate: own language links, three misses bring a pause', (
    tester,
  ) async {
    await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.grownUps);
    await tester.pumpAndSettle();
    final ru = find.byKey(const ValueKey('gate-language-ru'));
    await tester.tap(ru);
    await tester.pumpAndSettle();
    expect(find.textContaining('Эта дверь для взрослых'), findsOneWidget);
    expect(container.read(appLocaleProvider), isNull, reason: 'gate only');
    final en = find.byKey(const ValueKey('gate-language-en'));
    await tester.tap(en);
    await tester.pumpAndSettle();

    await hold(tester, const Duration(milliseconds: 3100));
    for (var i = 0; i < GateGuard.missesUntilPause; i++) {
      final n = shown(tester);
      await type(tester, n == 99 ? 98 : n + 1);
    }
    expect(find.byKey(const ValueKey('gate-words')), findsNothing);
    expect(find.byKey(const ValueKey('gate-pause')), findsOneWidget);
    expect(find.byKey(const ValueKey('gate-hold')), findsNothing);
    await tester.pump(GateGuard.pause);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gate-pause')), findsNothing);
    expect(find.byKey(const ValueKey('gate-hold')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('"reduce motion" does not shorten the hold', (tester) async {
    useReducedMotion(tester);
    await pumpApp(tester);
    container.read(routerProvider).go(AppRoutes.grownUps);
    await tester.pumpAndSettle();
    await hold(tester, const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('gate-words')), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  for (final mode in AgeMode.values) {
    testWidgets('map: Continue opens the current lesson (${mode.name})', (
      tester,
    ) async {
      await pumpApp(tester, mode: mode);
      expect(
        find.text('Continue'),
        mode == AgeMode.junior ? findsOneWidget : findsNothing,
      );
      final size = tester.getSize(find.byKey(const ValueKey('map-continue')));
      expect(size.shortestSide, greaterThanOrEqualTo(mode.minTapTarget));
      if (mode == AgeMode.junior) {
        // Test font glyphs are square, so even 19 pt needs no shrinking.
        final text = tester.getRect(find.text('Continue'));
        expect(text.height, greaterThanOrEqualTo(19));
      }
      await tester.tap(find.byKey(const ValueKey('map-continue')));
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsNothing);
      expect(find.byType(LessonScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
