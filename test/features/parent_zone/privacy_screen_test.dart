import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/features/parent_zone/privacy_screen.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/real_text.dart';

/// The privacy page for parents, behind the gate (Apple 5.1.1).
/// In the app's own font: no goldens in this file.
void main() {
  setUpAll(loadRealFont);

  final en = lookupAppLocalizations(const Locale('en'));

  for (final lang in ['en', 'az', 'ru']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('opens from the data screen, $lang, 320, $scale', (
        tester,
      ) async {
        final app = AppHarness(tester);
        await app.boot(
          locale: Locale(lang),
          size: const Size(320, 568),
          textScale: scale,
        );
        await app.openZone(AppRoutes.grownUpsData);
        await app.tap('data-privacy', wait: 1);
        expect(find.byType(PrivacyScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(textProblems(tester), isEmpty);

        final l10n = lookupAppLocalizations(Locale(lang));
        for (final heading in [
          l10n.privacyStoredTitle,
          l10n.privacySentTitle,
          l10n.privacyPermissionsTitle,
          l10n.privacyVoiceTitle,
          l10n.privacyBackupTitle,
          l10n.privacyDeleteTitle,
          l10n.privacyChildrenTitle,
          l10n.privacyChangesTitle,
        ]) {
          final found = find.text(heading);
          await tester.scrollUntilVisible(
            found,
            200,
            scrollable: find.byType(Scrollable).last,
          );
          expect(found, findsOneWidget);
          expect(textProblems(tester), isEmpty, reason: heading);
        }
        // No address set yet: no contact section.
        expect(
          [kDeveloperName, kContactEmail, kPrivacyEffectiveDate],
          contains(isEmpty),
        );
        expect(find.text(l10n.privacyContactTitle), findsNothing);

        // Back to the data screen.
        await app.tap('zone-back');
        expect(find.byType(PrivacyScreen), findsNothing);
        expect(find.byKey(const ValueKey('data-privacy')), findsOneWidget);
      });
    }
  }

  testWidgets('headings are headers for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page(const PrivacyScreen()));
    expect(
      tester.getSemantics(find.text(en.privacySentTitle)),
      isSemantics(isHeader: true, label: en.privacySentTitle),
    );
    handle.dispose();
  });

  testWidgets('the contact needs the name, the address and the date', (
    tester,
  ) async {
    for (final (name, email, date) in [
      ('', 'owl@example.com', '1 March 2027'),
      ('Forest Games', '', '1 March 2027'),
      ('Forest Games', 'owl@example.com', ''),
    ]) {
      await tester.pumpWidget(
        _page(
          PrivacyScreen(
            developerName: name,
            contactEmail: email,
            effectiveDate: date,
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text(en.privacyChangesTitle),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(en.privacyContactTitle), findsNothing);
    }
  });

  testWidgets('the contact shows when all are set, as text only', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        const PrivacyScreen(
          developerName: 'Forest Games',
          contactEmail: 'owl@example.com',
          effectiveDate: '1 March 2027',
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text(en.privacyContactTitle),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.text(
        en.privacyContactText(
          'Forest Games',
          'owl@example.com',
          '1 March 2027',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('privacy-page')),
        matching: find.byType(InkWell),
      ),
      findsNothing,
    );
  });
}

Widget _page(Widget child) => ProviderScope(
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);
