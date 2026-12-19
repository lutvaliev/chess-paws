// Voice lines for recording (D-008).
//
//   dart run tools/voice_lines.dart export [file.csv]
//       Writes every key with its az, ru and en text, the translator notes
//       and whether each recording exists. Default: build/voice_lines.csv.
//   dart run tools/voice_lines.dart missing [--strict] [az] [ru] [en]
//       Lists keys without assets/audio/{lang}/{key}.m4a. Recordings whose
//       name matches no key always fail; with --strict, missing ones do too.
import 'dart:convert';
import 'dart:io';

const languages = ['az', 'ru', 'en'];

/// Key → language or `notes` → text, from `assets/content/voice_lines.json`.
Map<String, Map<String, String>> readVoiceLines(Directory root) {
  final file = File('${root.path}/assets/content/voice_lines.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final lines = json['lines'] as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in lines.entries)
      key: {
        for (final MapEntry(key: field, value: text)
            in (value as Map<String, dynamic>).entries)
          field: text as String,
      },
  };
}

/// Keys that have a recording in [language].
Set<String> recordedKeys(Directory root, String language) {
  final dir = Directory('${root.path}/assets/audio/$language');
  if (!dir.existsSync()) return {};
  return {
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.m4a'))
        f.uri.pathSegments.last.replaceFirst(RegExp(r'\.m4a$'), ''),
  };
}

/// One CSV field (RFC 4180).
String csvField(String value) => value.contains(RegExp('[",\r\n]'))
    ? '"${value.replaceAll('"', '""')}"'
    : value;

/// The CSV text, keys in file order. Starts with a byte order mark so that
/// spreadsheet apps read the Cyrillic and Azerbaijani letters as UTF-8.
String voiceLinesCsv(
  Map<String, Map<String, String>> lines,
  Map<String, Set<String>> recorded,
) {
  final out = StringBuffer('\uFEFF')
    ..writeln(
      [
        'key',
        ...languages,
        'notes',
        for (final l in languages) 'recorded_$l',
      ].join(','),
    );
  for (final MapEntry(:key, :value) in lines.entries) {
    out.writeln(
      [
        key,
        for (final l in languages) value[l] ?? '',
        value['notes'] ?? '',
        for (final l in languages)
          (recorded[l]?.contains(key) ?? false) ? 'yes' : 'no',
      ].map(csvField).join(','),
    );
  }
  return out.toString();
}

/// Keys of [lines] missing from [recorded] (one language), and recordings
/// that match no key.
({List<String> missing, List<String> orphans}) recordingGaps(
  Map<String, Map<String, String>> lines,
  Set<String> recorded,
) => (
  missing: [
    for (final key in lines.keys)
      if (!recorded.contains(key)) key,
  ],
  orphans: [
    for (final key in recorded.toList()..sort())
      if (!lines.containsKey(key)) key,
  ],
);

void main(List<String> args) {
  final root = Directory.current;
  final command = args.isEmpty ? '' : args.first;
  final lines = readVoiceLines(root);
  switch (command) {
    case 'export':
      final path = args.length > 1 ? args[1] : 'build/voice_lines.csv';
      final recorded = {for (final l in languages) l: recordedKeys(root, l)};
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(voiceLinesCsv(lines, recorded));
      stdout.writeln('${lines.length} voice lines written to $path');
    case 'missing':
      final strict = args.contains('--strict');
      final chosen = args.skip(1).where(languages.contains).toList();
      var failed = false;
      for (final language in chosen.isEmpty ? languages : chosen) {
        final gaps = recordingGaps(lines, recordedKeys(root, language));
        stdout.writeln(
          '$language: ${lines.length - gaps.missing.length} of '
          '${lines.length} recorded, ${gaps.missing.length} missing',
        );
        for (final key in gaps.missing) {
          stdout.writeln('  missing $key');
        }
        for (final key in gaps.orphans) {
          stdout.writeln('  no such key: assets/audio/$language/$key.m4a');
        }
        failed |=
            gaps.orphans.isNotEmpty || (strict && gaps.missing.isNotEmpty);
      }
      if (failed) exitCode = 1;
    default:
      stderr.writeln(
        'usage: dart run tools/voice_lines.dart export [file.csv]\n'
        '       dart run tools/voice_lines.dart missing [--strict] [az] [ru] '
        '[en]',
      );
      exitCode = 64;
  }
}
