import 'package:chess_paws/app/locale.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveAppLocale', () {
    test('picks a supported device language', () {
      expect(resolveAppLocale(const [Locale('ru', 'RU')]), const Locale('ru'));
      expect(resolveAppLocale(const [Locale('az', 'AZ')]), const Locale('az'));
    });

    test('respects the order of preferred languages', () {
      expect(
        resolveAppLocale(const [Locale('de'), Locale('az'), Locale('ru')]),
        const Locale('az'),
      );
    });

    test('falls back to English when nothing matches', () {
      expect(resolveAppLocale(const [Locale('ja')]), fallbackAppLocale);
      expect(resolveAppLocale(const []), fallbackAppLocale);
      expect(resolveAppLocale(null), fallbackAppLocale);
    });

    test('maps close related languages', () {
      expect(resolveAppLocale(const [Locale('tr')]), const Locale('az'));
      expect(resolveAppLocale(const [Locale('kk')]), const Locale('ru'));
      expect(resolveAppLocale(const [Locale('uk')]), fallbackAppLocale);
    });

    test('an exact match anywhere beats a related-language guess', () {
      // Whatever related-language mapping exists, an explicitly listed
      // supported language must win.
      expect(
        resolveAppLocale(const [Locale('tr'), Locale('uk'), Locale('en')]),
        const Locale('en'),
      );
    });
  });
}
