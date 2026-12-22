import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/widgets/promotion_chooser.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  for (final width in [320.0, 351.0, 352.0, 375.0]) {
    testWidgets('the card stays on a screen $width wide', (tester) async {
      usePhoneScreen(tester, size: Size(width, 568));
      PieceType? chosen;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Material(
            child: Center(
              // The board: narrower than the screen.
              child: SizedBox.square(
                dimension: width - 40,
                child: PromotionChooser(
                  side: Side.white,
                  onChoose: (type) => chosen = type,
                  onCancel: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final card = tester.getRect(
        find
            .ancestor(
              of: find.byKey(const ValueKey('promote-back')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(card.left, greaterThanOrEqualTo(6));
      expect(card.right, lessThanOrEqualTo(width - 6));
      for (final letter in ['q', 'r', 'b', 'n']) {
        final portrait = find.byKey(ValueKey('promote-$letter'));
        expect(tester.getSize(portrait), const Size.square(72));
      }
      await tester.tap(find.byKey(const ValueKey('promote-n')));
      expect(chosen, PieceType.knight);
    });
  }
}
