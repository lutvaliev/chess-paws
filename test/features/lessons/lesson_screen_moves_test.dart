// The lesson screen with a move-based lesson (bunny_j1, junior):
// tap-to-move, dragging off the board, wrong moves as gentle hints, the
// carrot basket, stars by the thresholds, saved best stars.
import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/lessons/widgets/carrot_basket.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late TestFeedback feedback;
  late ProviderContainer container;

  Future<void> seconds(WidgetTester tester, double s) async {
    for (var t = 0.0; t < s; t += 0.1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder inLesson(Finder f) =>
      find.descendant(of: find.byType(LessonScreen), matching: f);

  Future<void> open(
    WidgetTester tester, {
    Map<String, int> done = const {},
    double textScale = 1,
  }) async {
    feedback = TestFeedback();
    usePhoneScreen(tester);
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    container = ProviderContainer(overrides: feedback.overrides);
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('en'));
    await container
        .read(settingsRepositoryProvider)
        .setAgeMode(kDefaultProfileId, AgeMode.junior);
    for (final id in ['board_j1', 'board_j2', 'board_j3']) {
      await container
          .read(progressRepositoryProvider)
          .recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: id,
            stars: 3,
          );
    }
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
    await seconds(tester, 1);
    container.read(routerProvider).go(AppRoutes.lesson('bunny_j1'));
    await seconds(tester, 0.6);
    expect(find.byType(LessonScreen), findsOneWidget);
  }

  ChessBoard? board(WidgetTester tester) {
    final b = inLesson(find.byType(ChessBoard)).evaluate();
    return b.isEmpty ? null : b.last.widget as ChessBoard;
  }

  Future<void> waitBoard(WidgetTester tester) async {
    for (
      var i = 0;
      i < 150 &&
          (board(tester)?.enabled != true ||
              board(tester)?.interactiveSides == InteractiveSides.none ||
              feedback.voice.isSpeaking);
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Offset at(WidgetTester tester, String square) =>
      tester.getCenter(inLesson(find.byKey(ValueKey('sem-$square'))));

  Future<void> tapMove(WidgetTester tester, String uci) async {
    await tester.tapAt(at(tester, uci.substring(0, 2)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(at(tester, uci.substring(2, 4)));
    await seconds(tester, 0.5); // move animation
  }

  Future<void> playToReward(
    WidgetTester tester, {
    bool mistakes = false,
  }) async {
    final play = inLesson(find.byKey(const ValueKey('lesson-play')));
    await seconds(tester, 0.4);
    await tester.tap(play);
    await tester.pump();
    // Task 1 (demo) runs on its own.
    await seconds(tester, 3);
    for (final task in [
      ['d4d5', 'd5d6'],
      ['g4g5'],
      ['c3c4', 'f4f5'],
    ]) {
      await waitBoard(tester);
      var moves = task;
      if (mistakes && task.first == 'd4d5') {
        // Two wrong tries: a pawn can't go sideways / backwards. The
        // selection stays on d4 after a wrong tap.
        await tester.tapAt(at(tester, 'd4'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(at(tester, 'c4'));
        await seconds(tester, 0.3);
        await tester.tapAt(at(tester, 'd3'));
        await seconds(tester, 0.3);
        expect(board(tester)?.glowSquares, isNotEmpty, reason: 'glow hint');
        await tester.tapAt(at(tester, 'd5'));
        await seconds(tester, 0.5);
        moves = task.sublist(1);
      }
      if (task.first == 'c3c4') {
        expect(inLesson(find.byType(CarrotBasket)), findsOneWidget);
      }
      for (final m in moves) {
        await tapMove(tester, m);
      }
      await seconds(tester, 1.3);
    }
    await seconds(tester, 3);
    expect(inLesson(find.byKey(const ValueKey('reward-map'))), findsOneWidget);
  }

  testWidgets('clean run: carrots fill the basket, 3 stars saved', (
    tester,
  ) async {
    await open(tester);
    await playToReward(tester);
    expect(
      feedback.sfx.played.where((s) => s == Sfx.lessonCarrot),
      hasLength(2),
    );
    final p = await tester.runAsync(
      () => container.read(progressRepositoryProvider).load(kDefaultProfileId),
    );
    expect(p?['bunny_j1']?.bestStars, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two wrong moves → gentle hints, glow, stars by thresholds; '
      'a replay with fewer stars keeps the best', (tester) async {
    await open(tester, done: const {'bunny_j1': 3});
    await playToReward(tester, mistakes: true);
    // bunny_j1: threeMax 0, twoMax 3 → 2 hint points = 2 stars.
    expect(inLesson(find.bySemanticsLabel('2 stars')), findsOneWidget);
    expect(
      feedback.sfx.played.where(
        (s) =>
            s == Sfx.lessonStar1 ||
            s == Sfx.lessonStar2 ||
            s == Sfx.lessonStar3,
      ),
      hasLength(2),
    );
    final p = await tester.runAsync(
      () => container.read(progressRepositoryProvider).load(kDefaultProfileId),
    );
    expect(p?['bunny_j1']?.bestStars, 3, reason: 'best kept');
    expect(p?['bunny_j1']?.attempts, 2);
  });

  testWidgets('dragging a piece off the board: it goes home, no mistake', (
    tester,
  ) async {
    await open(tester);
    final play = inLesson(find.byKey(const ValueKey('lesson-play')));
    await seconds(tester, 0.4);
    await tester.tap(play);
    await tester.pump();
    await seconds(tester, 3);
    await waitBoard(tester);
    final hints = feedback.voice.said.where(
      (s) => s.keys.any(
        (k) => k.contains('try_again') || k.contains('hint'),
      ),
    );
    final before = hints.length;
    final g = await tester.startGesture(at(tester, 'd4'));
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveBy(const Offset(0, -40));
    await tester.pump();
    await g.moveTo(const Offset(5, 5)); // top-left corner, off the board
    await tester.pump();
    await g.up();
    await seconds(tester, 1);
    expect(hints.length, before, reason: 'no hint line for an off-board drop');
    expect(board(tester)?.glowSquares ?? const {}, isEmpty);
    // The pawn is still on d4 and the task goes on.
    await tapMove(tester, 'd4d5');
    await tapMove(tester, 'd5d6');
    await seconds(tester, 1.3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('text scale 2.0: move lesson + basket + reward fit', (
    tester,
  ) async {
    await open(tester, textScale: 2);
    await playToReward(tester);
    expect(tester.takeException(), isNull);
  });
}
