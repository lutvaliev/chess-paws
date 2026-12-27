// The mate puzzles have the longest hints: the board must stay big enough
// to play on the smallest phone with the largest text, in the real font.
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_voice.dart';
import '../../helpers/fakes.dart';
import '../../helpers/real_text.dart';

void main() {
  setUpAll(loadRealFont);

  final ids = [
    for (var i = 1; i <= 8; i++) 'mate_j$i',
    for (var i = 1; i <= 6; i++) 'mate2_j$i',
  ];
  for (final lang in ['az', 'ru', 'en']) {
    for (final scale in [1.5, 2.0]) {
      testWidgets('$lang, text $scale: the hint leaves room for the board', (
        tester,
      ) async {
        tester.view.padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.resetPadding);
        final app = AppHarness(
          tester,
          feedback: TestFeedback(voice: FakeVoice(texts: voiceTexts(lang))),
        );
        await app.boot(
          locale: Locale(lang),
          size: const Size(320, 568),
          textScale: scale,
          done: {for (final id in ids) id: 3},
        );
        final content = await app.container.read(
          minigameContentProvider.future,
        );
        ChessBoard board() =>
            tester.widget<ChessBoard>(find.byType(ChessBoard).last);
        Future<void> missAndMeasure(String reason) async {
          board().onIllegalAttempt!(const Square(0, 0), const Square(1, 1));
          await app.advance(0.3);
          expect(tester.takeException(), isNull, reason: reason);
          final square = tester.getSize(
            find.byKey(const ValueKey('sem-a1')).last,
          );
          expect(square.width, greaterThanOrEqualTo(24), reason: reason);
        }

        for (final id in ids) {
          await app.go(AppRoutes.minigame(id), wait: 3);
          await missAndMeasure(id);
          if (content.level(id) case MateInTwoLevel(:final solutionMoves)) {
            board().onMove!(solutionMoves.first);
            await app.advance(1);
            await missAndMeasure('$id, step 2');
          }
          await app.go(AppRoutes.minigames);
        }
      });
    }
  }
}
