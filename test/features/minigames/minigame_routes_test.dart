import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/minigames/minigame_screen.dart';
import 'package:chess_paws/features/minigames/minigames_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';

void main() {
  late ProviderContainer container;
  late FakeVoice voice;

  Future<void> advance(WidgetTester tester, double seconds) async {
    for (var t = 0; t < seconds * 10; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> boot(
    WidgetTester tester, {
    AgeMode mode = AgeMode.junior,
    bool unlockAll = true,
    Map<String, int> done = const {},
  }) async {
    final feedback = TestFeedback(voice: voice = FakeVoice());
    usePhoneScreen(tester);
    container = ProviderContainer(
      overrides: [
        ...feedback.overrides,
        entitlementServiceProvider.overrideWithValue(
          EntitlementService(unlockAll: unlockAll),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('en'));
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
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChessPawsApp(),
      ),
    );
    await advance(tester, 1);
  }

  Future<void> open(WidgetTester tester, String id) async {
    container.read(routerProvider).go(AppRoutes.minigame(id));
    await advance(tester, 2);
  }

  void expectHub() {
    expect(find.byType(MinigamesHubScreen), findsOneWidget);
    expect(find.byType(MinigameScreen), findsNothing);
  }

  testWidgets('an unknown level id goes back to the hub', (tester) async {
    await boot(tester);
    await open(tester, 'nope_x9');
    expectHub();
  });

  testWidgets('the first level of a free game opens', (tester) async {
    await boot(tester);
    await open(tester, 'carrots_j1');
    expect(find.byType(ChessBoard), findsOneWidget);
  });

  testWidgets('a level after an unfinished one goes back to the hub', (
    tester,
  ) async {
    await boot(tester);
    await open(tester, 'carrots_j3');
    expectHub();
  });

  testWidgets('a level opens once the previous one is done', (tester) async {
    await boot(tester, done: {'carrots_j1': 2, 'carrots_j2': 1});
    await open(tester, 'carrots_j3');
    expect(find.byType(ChessBoard), findsOneWidget);
  });

  testWidgets('a premium game without access goes back to the hub', (
    tester,
  ) async {
    await boot(tester, unlockAll: false);
    for (final id in ['battle_j1', 'mate2_j1']) {
      await open(tester, id);
      expectHub();
    }
  });

  testWidgets('a junior level in toddler mode goes back to the hub', (
    tester,
  ) async {
    await boot(tester, mode: AgeMode.toddler);
    await open(tester, 'mate_j1');
    expectHub();
  });

  testWidgets('toddler hub: pictures speak, no digits or titles', (
    tester,
  ) async {
    await boot(tester, mode: AgeMode.toddler);
    container.read(routerProvider).go(AppRoutes.minigames);
    await advance(tester, 2);
    expect(voice.keys.last, MinigamesHubScreen.welcomeKey);
    final texts = [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(MinigamesHubScreen),
          matching: find.byType(Text),
        ),
      ))
        if ((t.data ?? '').isNotEmpty) t.data,
    ];
    expect(texts, isEmpty);
    expect(tester.getSize(find.byType(GamePicture).first).width, 72);
    await tester.tap(find.byType(GamePicture).first);
    await advance(tester, 1);
    expect(voice.keys.last, 'uhu.minigame.collect_carrots.title');
  });

  testWidgets('a deep link to a level does not start the hub welcome', (
    tester,
  ) async {
    await boot(tester);
    await open(tester, 'carrots_j1');
    expect(find.byType(MinigameScreen), findsOneWidget);
    expect(voice.keys, isNot(contains(MinigamesHubScreen.welcomeKey)));
  });
}
