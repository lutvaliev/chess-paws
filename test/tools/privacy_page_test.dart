import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/privacy_page.dart';

/// The public privacy page says what the app says.
void main() {
  String read(String path) => File(path).readAsStringSync();

  test('the page in docs/store is up to date', () {
    expect(
      read(privacyPagePath),
      privacyPage(read),
      reason: 'Run: dart run tools/privacy_page.dart',
    );
  });

  test('reads any plain string from the flags, or says that it cannot', () {
    String page(String name) => privacyPage((path) {
      final text = read(path);
      if (!path.endsWith('flags.dart')) return text;
      return text.replaceAll(RegExp("kDeveloperName = '.*';"), name);
    });
    for (final name in [
      '''kDeveloperName = "Children's Apps";''',
      r'''kDeveloperName = 'Children\'s Apps';''',
      '''kDeveloperName =\n    "Children's Apps";''',
    ]) {
      expect(page(name), contains("Children's Apps"), reason: name);
    }
    expect(() => page('kDeveloperName = _name;'), throwsFormatException);
  });

  test('the contact comes from the flags, escaped', () {
    final page = privacyPage((path) {
      final text = read(path);
      if (!path.endsWith('flags.dart')) return text;
      return text
          .replaceAll(
            RegExp("kDeveloperName = '.*'"),
            "kDeveloperName = 'Owl & Co'",
          )
          .replaceAll(
            RegExp("kContactEmail = '.*'"),
            "kContactEmail = 'owl@example.com'",
          )
          .replaceAll(
            RegExp("kPrivacyEffectiveDate = '.*'"),
            "kPrivacyEffectiveDate = '1 March 2027'",
          );
    });
    expect('Owl &amp; Co'.allMatches(page), hasLength(3));
    expect('owl@example.com'.allMatches(page), hasLength(3));
    expect('1 March 2027'.allMatches(page), hasLength(3));
    expect(page, isNot(contains('[')));
  });
}
