import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> pumpApp(
    WidgetTester tester, {
    StoredSettings? boot = StoredSettings.defaults,
    Size size = const Size(375, 667),
  }) async {
    feedback = TestFeedback();
    usePhoneScreen(tester, size: size);
    container = ProviderContainer(
      overrides: [
        ...feedback.overrides,
        bootSettingsProvider.overrideWithValue(boot),
      ],
    );
    addTearDown(container.dispose);
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<StoredSettings> stored() =>
      container.read(settingsRepositoryProvider).load(kDefaultProfileId);

  testWidgets('first launch: language, age and animal are saved, map opens', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(feedback.voice.keys, ['uhu.onboarding.welcome']);

    await tap(tester, find.text('Let’s go!'));
    expect(feedback.voice.keys.last, 'uhu.onboarding.grown_up');
    final next = find.widgetWithText(FilledButton, 'Next');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);

    feedback.voice.said.clear();
    await tap(tester, find.byKey(const ValueKey('language-ru')));
    expect(find.text('Дальше'), findsOneWidget, reason: 'switches at once');
    expect(feedback.voice.keys, ['uhu.onboarding.grown_up']);

    await tap(tester, find.byKey(const ValueKey('age-junior')));
    await tap(tester, find.text('Дальше'));
    expect(find.text('Кем ты будешь в лесу?'), findsOneWidget);

    await tap(tester, find.byKey(const ValueKey('animal-fox')));
    expect((await stored()).onboarded, isFalse);
    await tap(tester, find.text('В лес!'));

    expect(find.byType(MapScreen), findsOneWidget);
    final s = await stored();
    expect(s.onboarded, isTrue);
    expect(s.languageCode, 'ru');
    expect(s.ageMode, AgeMode.junior);
    expect(s.animal, ForestAnimal.fox);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('3-5 mode: the animal step has no text', (tester) async {
    await pumpApp(tester);
    await tap(tester, find.text('Let’s go!'));
    await tap(tester, find.byKey(const ValueKey('age-toddler')));
    await tap(tester, find.text('Next'));
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .where((t) => (t.data ?? '').isNotEmpty);
    expect(texts, isEmpty);
    for (final animal in ForestAnimal.values) {
      final size = tester.getSize(
        find.byKey(ValueKey('animal-${animal.name}')),
      );
      expect(size.shortestSide, greaterThanOrEqualTo(64));
    }
    // No voice for the language: Uhu points instead.
    feedback.voice.audible = false;
    await tap(tester, find.byIcon(Icons.hearing_rounded));
    expect(tester.widget<UhuView>(find.byType(UhuView)).pointing, isTrue);
    await tap(tester, find.byKey(const ValueKey('animal-lion')));
    await tap(tester, find.byKey(const ValueKey('onboarding-finish')));
    expect(find.byType(MapScreen), findsOneWidget);
    expect((await stored()).ageMode, AgeMode.toddler);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('system back goes one step back, choices survive', (
    tester,
  ) async {
    await pumpApp(tester);
    await tap(tester, find.text('Let’s go!'));
    await tap(tester, find.byKey(const ValueKey('age-junior')));
    await tap(tester, find.text('Next'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Child’s age'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNotNull,
    );
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a returning child goes straight to the map, saved language', (
    tester,
  ) async {
    await pumpApp(
      tester,
      boot: const StoredSettings(onboarded: true, languageCode: 'az'),
    );
    expect(find.byType(MapScreen), findsOneWidget);
    final repo = container.read(settingsRepositoryProvider);
    await repo.setLanguage(kDefaultProfileId, 'az');
    await tester.pumpAndSettle();
    expect(container.read(appLocaleProvider), const Locale('az'));
    expect(find.text('Davam et'), findsOneWidget);
    // The ungated setup cannot be reopened by its address.
    await container
        .read(settingsRepositoryProvider)
        .setOnboarded(kDefaultProfileId, done: true);
    await tester.pumpAndSettle();
    container.read(routerProvider).go(AppRoutes.welcome);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('unreadable settings open the map, not the setup', (
    tester,
  ) async {
    await pumpApp(tester, boot: null);
    expect(find.byType(MapScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('small phone with large text: nothing overflows', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, size: const Size(320, 568));
    await tap(tester, find.byType(FilledButton));
    await tap(tester, find.byKey(const ValueKey('age-junior')));
    await tap(tester, find.byType(FilledButton));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 2));
  });
}
