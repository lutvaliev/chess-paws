import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Checks `assets/content/voice_lines.json` (LESSON_SCHEMA §9, GLOSSARY):
/// every line is scripted in en, ru and az; lines a 3–5-year-old can hear
/// stay short; no "wrong/mistake" vocabulary reaches the child.
void main() {
  final file =
      jsonDecode(
            File('assets/content/voice_lines.json').readAsStringSync(),
          )
          as Map<String, Object?>;
  final lines = (file['lines']! as Map<String, Object?>).map(
    (k, v) => MapEntry(k, v! as Map<String, Object?>),
  );
  const languages = ['en', 'ru', 'az'];

  /// Junior-only lesson lines (`uhu.lesson.<chapter>.j<n>.*`). Everything
  /// else (toddler lessons, common, map, board) can be heard in 3–5 mode.
  bool isJuniorOnly(String key) => RegExp(r'\.j\d+\.').hasMatch(key);

  int words(String text) =>
      text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  test('file header', () {
    expect(file['schemaVersion'], 1);
    expect(file['sourceLanguage'], 'en');
    expect(lines, isNotEmpty);
  });

  test('keys are uhu.* and sorted', () {
    final keys = lines.keys.toList();
    expect(keys.where((k) => !k.startsWith('uhu.')), isEmpty);
    expect(keys, orderedEquals([...keys]..sort()));
  });

  test('every line has non-empty en, ru, az and notes', () {
    final problems = <String>[
      for (final MapEntry(:key, :value) in lines.entries)
        for (final field in [...languages, 'notes'])
          if ((value[field] as String?)?.trim().isEmpty ?? true) '$key.$field',
    ];
    expect(problems, isEmpty);
  });

  test('lines heard in toddler mode have at most 10 words', () {
    final tooLong = <String>[
      for (final MapEntry(:key, :value) in lines.entries)
        if (!isJuniorOnly(key))
          for (final lang in languages)
            if (words(value[lang]! as String) > 10)
              '$key [$lang]: ${value[lang]}',
    ];
    expect(tooLong, isEmpty);
  });

  test('toddler and shared lines contain no digits or square names', () {
    final withDigits = <String>[
      for (final MapEntry(:key, :value) in lines.entries)
        if (!isJuniorOnly(key))
          for (final lang in languages)
            if (RegExp(r'\d').hasMatch(value[lang]! as String)) '$key [$lang]',
    ];
    expect(withDigits, isEmpty);
  });

  test('no symbols that TTS reads badly', () {
    final bad = <String>[
      for (final MapEntry(:key, :value) in lines.entries)
        for (final lang in languages)
          if (RegExp('[—–&%+/*#@<>…]').hasMatch(value[lang]! as String))
            '$key [$lang]',
    ];
    expect(bad, isEmpty);
  });

  test('no shaming or violent vocabulary (GLOSSARY §4)', () {
    final banned = {
      'en': RegExp(
        r'\b(wrong|mistake|you lost|kill|eat)\b',
        caseSensitive: false,
      ),
      'ru': RegExp(
        '(ошибк|неправильн|проиграл|убить|съесть|съел)',
        caseSensitive: false,
      ),
      'az': RegExp('(səhv|uduzdun|öldür)', caseSensitive: false),
    };
    final hits = <String>[
      for (final MapEntry(:key, :value) in lines.entries)
        for (final lang in languages)
          if (banned[lang]!.hasMatch(value[lang]! as String))
            '$key [$lang]: ${value[lang]}',
    ];
    expect(hits, isEmpty);
  });
}
