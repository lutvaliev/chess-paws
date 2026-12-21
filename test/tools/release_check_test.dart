import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/release_check.dart';

void main() {
  String flags({
    String name = "'Forest Games'",
    String email = "'owl@example.com'",
    String date = "'1 March 2027'",
    String playground = 'kDebugMode',
    String unlock = 'true',
  }) =>
      '''
const bool kShowPlayground = $playground;
const bool kUnlockAll = $unlock;
const String kDeveloperName = $name;
const String kContactEmail = $email;
const String kPrivacyEffectiveDate = $date;
''';

  test('ready flags pass', () {
    expect(releaseProblems(flags()), isEmpty);
  });

  test('every empty contact value is reported', () {
    final problems = releaseProblems(
      flags(name: "''", email: '""', date: "' '"),
    );
    expect(problems, hasLength(3));
    expect(problems.join(), contains('kDeveloperName'));
    expect(problems.join(), contains('kContactEmail'));
    expect(problems.join(), contains('kPrivacyEffectiveDate'));
  });

  test('a missing flag and a broken address are reported', () {
    expect(
      releaseProblems(flags().replaceAll('kPrivacyEffectiveDate', 'kOther')),
      [contains('kPrivacyEffectiveDate is missing')],
    );
    expect(releaseProblems(flags(email: "'owl'")), [contains('email')]);
  });

  test('the playground must follow kDebugMode', () {
    expect(releaseProblems(flags(playground: 'true')), [
      contains('kShowPlayground'),
    ]);
  });

  test('kUnlockAll must match the release', () {
    expect(releaseProblems(flags(unlock: 'false')), [contains('kUnlockAll')]);
    expect(
      releaseProblems(flags(unlock: 'false'), unlockAll: false),
      isEmpty,
    );
  });

  test('the real flags file: only the owner values may be missing', () {
    final problems = releaseProblems(
      File('lib/core/config/flags.dart').readAsStringSync(),
    );
    expect(problems.where((p) => !p.contains('is empty')), isEmpty);
  });
}
