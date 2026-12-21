// Release guard for the build-time flags (docs/RELEASE_CHECKLIST.md).
//
//   dart run tools/release_check.dart
//
// Not part of tools/ci.sh: the privacy contact stays empty until the owner
// fills it in, and normal CI must stay green. Run it before every store
// build; it exits with 1 and lists what is missing.

import 'dart:io';

/// What release v1 needs: everything unlocked, because no purchase code
/// ships yet (D-005, D-028). Change to `false` when purchases arrive.
const bool releaseUnlockAll = true;

/// Problems in the text of `lib/core/config/flags.dart`; empty when it is
/// ready for a release.
List<String> releaseProblems(
  String flags, {
  bool unlockAll = releaseUnlockAll,
}) {
  final problems = <String>[];

  String? valueOf(String name) => RegExp(
    r'const\s+\w+\s+' + name + r'\s*=\s*([^;]*);',
  ).firstMatch(flags)?.group(1)?.trim();

  for (final name in [
    'kDeveloperName',
    'kContactEmail',
    'kPrivacyEffectiveDate',
  ]) {
    final value = valueOf(name);
    if (value == null) {
      problems.add('$name is missing');
    } else if (RegExp(r'''^(['"])\s*\1$''').hasMatch(value)) {
      problems.add('$name is empty: fill it in before release');
    }
  }

  final email = valueOf('kContactEmail');
  if (email != null &&
      email.length > 2 &&
      !RegExp(r'''^(['"])[^@\s]+@[^@\s]+\.[^@\s]+\1$''').hasMatch(email)) {
    problems.add('kContactEmail does not look like an email address');
  }

  final playground = valueOf('kShowPlayground');
  if (playground != 'kDebugMode') {
    problems.add('kShowPlayground must be kDebugMode, found: $playground');
  }

  final unlock = valueOf('kUnlockAll');
  if (unlock != '$unlockAll') {
    problems.add(
      'kUnlockAll must be $unlockAll for this release, '
      'found: $unlock',
    );
  }
  return problems;
}

void main() {
  final problems = releaseProblems(
    File('lib/core/config/flags.dart').readAsStringSync(),
  );
  if (problems.isEmpty) {
    stdout.writeln('Release flags: OK');
    return;
  }
  stderr
    ..writeln('Release flags are not ready:')
    ..writeAll(problems.map((p) => '  - $p\n'));
  exitCode = 1;
}
