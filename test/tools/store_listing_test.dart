import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Store texts keep to the length the stores accept (docs/store/listing).
void main() {
  final field = RegExp(
    r'^## (.+) \(max (\d+)\)\n\n```\n([\s\S]*?)\n```',
    multiLine: true,
  );

  for (final (lang, fields) in [('en', 7), ('ru', 7), ('az', 4)]) {
    test('$lang fits the stores', () {
      final found = field
          .allMatches(File('docs/store/listing/$lang.md').readAsStringSync())
          .toList();
      expect(found, hasLength(fields));
      for (final f in found) {
        expect(f[3]!.trim(), isNotEmpty, reason: f[1]);
        expect(
          f[3]!.runes.length,
          lessThanOrEqualTo(int.parse(f[2]!)),
          reason: f[1],
        );
      }
    });
  }
}
