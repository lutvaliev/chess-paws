import 'dart:async';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/features/parent_zone/licenses_screen.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/real_text.dart';

/// The open-source licenses, behind the gate.
/// In the app's own font: no goldens in this file.
void main() {
  setUpAll(loadRealFont);
  setUp(LicenseRegistry.reset);
  tearDown(LicenseRegistry.reset);

  Finder key(String value) => find.byKey(ValueKey(value));

  void add(List<String> packages, String text) => LicenseRegistry.addLicense(
    () => Stream.value(LicenseEntryWithLineBreaks(packages, text)),
  );

  /// The longest names among the real packages.
  const longNames = [
    'audioplayers_platform_interface',
    'fallback_root_certificates',
    'vulkan-validation-layers',
    'flutter_localizations',
  ];

  Future<AppHarness> open(
    WidgetTester tester, {
    String lang = 'en',
    Size size = const Size(320, 568),
    double scale = 1,
  }) async {
    final app = AppHarness(tester);
    await app.boot(locale: Locale(lang), size: size, textScale: scale);
    await app.openZone(AppRoutes.grownUpsData);
    await app.tap('data-licenses', wait: 1);
    expect(find.byType(LicensesScreen), findsOneWidget);
    return app;
  }

  for (final lang in ['az', 'ru', 'en']) {
    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(320, 568), 2.0),
      (Size(820, 1180), 1.0),
    ]) {
      testWidgets('fits, $lang, ${size.width.round()}, $scale', (tester) async {
        for (final name in longNames) {
          add([name], 'Copyright the authors\n\n    (a) An indented part.');
        }
        final app = await open(tester, lang: lang, size: size, scale: scale);
        final l10n = lookupAppLocalizations(Locale(lang));
        for (final name in [...longNames]..sort()) {
          await tester.scrollUntilVisible(
            key('license-$name'),
            100,
            scrollable: find.byType(Scrollable).last,
          );
          expect(tester.takeException(), isNull);
          expect(textProblems(tester), isEmpty, reason: name);
          expect(find.text(l10n.dataLicenses), findsOneWidget);
          await app.tap('license-$name', wait: 1);
          expect(key('license-package'), findsOneWidget);
          expect(find.text('(a) An indented part.'), findsOneWidget);
          expect(textProblems(tester), isEmpty, reason: '$name, its page');
          await app.tap('zone-back', wait: 1);
        }
        await app.tap('zone-back', wait: 1);
        expect(key('data-licenses'), findsOneWidget);
      });
    }
  }

  testWidgets('packages by name, each with all its licenses', (tester) async {
    add(['zebra', 'Apple'], 'Shared text');
    add(['mango', 'mango'], 'Mango text');
    add(['Apple'], 'Apple text');
    final app = await open(tester, size: const Size(375, 900));
    double top(String name) => tester.getTopLeft(key('license-$name')).dy;
    expect(top('Apple'), lessThan(top('mango')));
    expect(top('mango'), lessThan(top('zebra')));
    expect(find.text('2 licenses'), findsOneWidget);
    expect(find.text('1 license'), findsNWidgets(2));

    await app.tap('license-Apple', wait: 1);
    expect(find.text('Shared text'), findsOneWidget);
    expect(find.text('Apple text'), findsOneWidget);
    expect(find.text('Mango text'), findsNothing);
  });

  testWidgets('screen readers hear the plain names', (tester) async {
    final handle = tester.ensureSemantics();
    add(['path_provider'], 'Text');
    final app = await open(tester);
    expect(
      tester.getSemantics(key('license-path_provider')),
      isSemantics(
        label: 'path_provider, 1 license',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await app.tap('license-path_provider', wait: 1);
    expect(
      tester.getSemantics(key('license-package')),
      isSemantics(label: 'path_provider', isHeader: true),
    );
    handle.dispose();
  });

  testWidgets('21 licenses in Russian', (tester) async {
    for (var i = 0; i < 21; i++) {
      add(['vulkan-tools'], 'Text');
    }
    await open(tester, lang: 'ru');
    expect(find.text('21 лицензия'), findsOneWidget);
  });

  testWidgets('screen readers go paragraph by paragraph', (tester) async {
    final handle = tester.ensureSemantics();
    add(['path'], 'First part\n\nSecond part');
    final app = await open(tester);
    await app.tap('license-path', wait: 1);
    for (final text in ['First part', 'Second part']) {
      expect(tester.getSemantics(find.text(text)), isSemantics(label: text));
    }
    handle.dispose();
  });

  testWidgets('a name in triple size wraps before it shrinks', (tester) async {
    const name = 'audioplayers_platform_interface';
    add([name], 'Text');
    await open(tester, scale: 3);
    final title = find.descendant(
      of: key('license-$name'),
      matching: find.textContaining('platform'),
    );
    // Three lines; on one line it would be about 23 high.
    expect(tester.getRect(title).height, greaterThan(120));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a load that never ends is given up', (tester) async {
    LicenseRegistry.addLicense(
      () => Stream.fromFuture(Completer<Never>().future),
    );
    final app = await open(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.zoneLoadError), findsNothing);
    await app.advance(21);
    expect(find.text(l10n.zoneLoadError), findsOneWidget);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    var broken = true;
    LicenseRegistry.addLicense(
      () => broken
          ? Stream.error(StateError('no file'))
          : Stream.value(const LicenseEntryWithLineBreaks(['path'], 'Text')),
    );
    final app = await open(tester);
    // The end of a broken stream is told outside the test's own time.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await app.advance(0.5);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.zoneLoadError), findsOneWidget);
    broken = false;
    await app.tap('zone-retry', wait: 1);
    expect(find.text(l10n.zoneLoadError), findsNothing);
    expect(key('license-path'), findsOneWidget);
  });

  testWidgets('a long page builds only what is on the screen', (tester) async {
    for (var i = 0; i < 500; i++) {
      add(['icu'], 'License number $i');
    }
    final app = await open(tester);
    await app.tap('license-icu', wait: 1);
    expect(find.text('License number 0'), findsOneWidget);
    expect(find.text('License number 499'), findsNothing);
  });

  testWidgets('leaving the app from a license closes the gate', (tester) async {
    add(['path'], 'Text');
    final app = await open(tester);
    await app.tap('license-path', wait: 1);
    await app.hideAndReturn();
    await tester.pump();
    expect(key('license-package'), findsNothing);
    expect(find.byType(LicensesScreen), findsNothing);
    expect(key('gate-hold'), findsOneWidget);
    await app.advance(1);
  });
}
