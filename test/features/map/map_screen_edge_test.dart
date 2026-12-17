// QA edge cases for the forest map: text scale 2.0 in every language,
// landscape, tap spam on stones (current, sleeping), two stones in one
// frame, no route to settings / purchases / links from the map.
import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> advance(WidgetTester tester, double seconds) async {
    for (var t = 0.0; t < seconds; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpMap(
    WidgetTester tester, {
    required AgeMode mode,
    String lang = 'en',
    double textScale = 1,
    Size size = const Size(375, 667),
    Map<String, int> done = const {},
  }) async {
    feedback = TestFeedback();
    usePhoneScreen(tester, size: size);
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(Locale(lang));
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, mode);
    for (final MapEntry(key: id, value: stars) in done.entries) {
      await container
          .read(progressRepositoryProvider)
          .recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: id,
            stars: stars,
          );
    }
    await tester.runAsync(() => container.read(voiceLinesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await advance(tester, 1.5);
    expect(find.byType(MapScreen), findsOneWidget);
  }

  String route() => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .toString();

  group('text scale 2.0 and rotation: no overflow', () {
    for (final (lang, mode, size) in [
      ('az', AgeMode.junior, const Size(375, 667)),
      ('ru', AgeMode.junior, const Size(320, 568)),
      ('az', AgeMode.toddler, const Size(320, 568)),
      ('az', AgeMode.junior, const Size(667, 375)),
      ('en', AgeMode.toddler, const Size(667, 375)),
      ('ru', AgeMode.junior, const Size(1024, 768)),
    ]) {
      testWidgets(
        '$lang ${mode.name} ${size.width.toInt()}×${size.height.toInt()}',
        (tester) async {
          await pumpMap(
            tester,
            mode: mode,
            lang: lang,
            textScale: 2,
            size: size,
            done: mode == AgeMode.toddler
                ? const {'board_t1': 3, 'board_t2': 1}
                : const {'board_j1': 2},
          );
          await advance(tester, 4);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  testWidgets('double tap on the current stone opens the lesson once', (
    tester,
  ) async {
    await pumpMap(tester, mode: AgeMode.toddler);
    final stone = find.byKey(const ValueKey('stone-board_t1'));
    final at = tester.getCenter(stone);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pump();
    await tester.tapAt(at);
    await advance(tester, 1);
    expect(route(), AppRoutes.lesson('board_t1'));
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await advance(tester, 3);
  });

  testWidgets('spamming a sleeping stone: soft sound each time, no lesson, '
      'Uhu explains at most once per 10 s', (tester) async {
    await pumpMap(tester, mode: AgeMode.toddler);
    await advance(tester, 4); // greeting over
    final stone = find.byKey(const ValueKey('stone-board_t3'));
    await tester.ensureVisible(stone);
    await tester.pump();
    final at = tester.getCenter(stone);
    final said = feedback.voice.said.length;
    for (var i = 0; i < 8; i++) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 120));
    }
    await advance(tester, 1);
    expect(find.byType(LessonScreen), findsNothing);
    expect(route(), AppRoutes.map);
    expect(
      feedback.sfx.played.where((s) => s == Sfx.mapSleeping),
      hasLength(8),
    );
    expect(
      feedback.voice.said.length - said,
      lessThanOrEqualTo(1),
      reason: 'locked feedback is throttled',
    );
  });

  testWidgets('two different stones in one frame: one lesson, no crash', (
    tester,
  ) async {
    await pumpMap(
      tester,
      mode: AgeMode.toddler,
      done: const {'board_t1': 3, 'board_t2': 3},
    );
    final a = tester.getCenter(find.byKey(const ValueKey('stone-board_t1')));
    final b = tester.getCenter(find.byKey(const ValueKey('stone-board_t2')));
    await tester.tapAt(a);
    await tester.tapAt(b);
    await advance(tester, 1);
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await advance(tester, 3);
  });
}
