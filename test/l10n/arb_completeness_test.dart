import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Every user-facing key must exist, non-empty, in az, ru and en
/// (CLAUDE.md §4) — gen-l10n alone would silently fall back to English.
void main() {
  Map<String, Object?> load(String lang) =>
      jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
          as Map<String, Object?>;

  Set<String> messageKeys(Map<String, Object?> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();

  final template = load('en');
  final templateKeys = messageKeys(template);

  test('every English key has a description', () {
    final missing = templateKeys.where((k) => !template.containsKey('@$k'));
    expect(missing, isEmpty, reason: 'Add "@key": {"description": …}');
  });

  for (final lang in ['ru', 'az']) {
    test('$lang has exactly the English keys, all non-empty', () {
      final arb = load(lang);
      final keys = messageKeys(arb);
      expect(templateKeys.difference(keys), isEmpty, reason: 'missing');
      expect(keys.difference(templateKeys), isEmpty, reason: 'unexpected');
      final empty = keys.where((k) => (arb[k] as String?)?.trim() == '');
      expect(empty, isEmpty, reason: 'empty translations');
    });
  }
}
