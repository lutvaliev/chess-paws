// Writes the public privacy page for the stores (docs/RELEASE_CHECKLIST.md).
//
//   dart run tools/privacy_page.dart
//
// The text is the one parents read in the app (`privacy*` in lib/l10n), in
// all three languages, with the contact from lib/core/config/flags.dart. So
// the page can never say something else than the app. Run it again after a
// change of either; a test compares them.

import 'dart:convert';
import 'dart:io';

const privacyPagePath = 'docs/store/privacy/index.html';

/// Language code and its own name.
const _languages = [
  ('en', 'English'),
  ('ru', 'Русский'),
  ('az', 'Azərbaycanca'),
];

const _sections = [
  'Stored',
  'Sent',
  'Permissions',
  'Voice',
  'Backup',
  'Delete',
  'Children',
  'Changes',
  'Contact',
];

/// The page as HTML. [readFile] gives the text of a file of the project.
String privacyPage(String Function(String path) readFile) {
  final flags = readFile('lib/core/config/flags.dart');
  String flag(String name, String missing) {
    // A plain one-line or wrapped string in either kind of quotes.
    final match = RegExp(
      'const String $name ='
      r'''\s*(?:'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)");''',
    ).firstMatch(flags);
    if (match == null) throw FormatException('Cannot read $name');
    final value = (match[1] ?? match[2]!).replaceAllMapped(
      RegExp(r'\\(.)'),
      (m) => m[1]!,
    );
    return value.isEmpty ? missing : value;
  }

  final contact = {
    'developer': flag('kDeveloperName', '[DEVELOPER NAME]'),
    'email': flag('kContactEmail', '[CONTACT EMAIL]'),
    'date': flag('kPrivacyEffectiveDate', '[EFFECTIVE DATE]'),
  };
  const html = HtmlEscape(HtmlEscapeMode.element);

  final articles = StringBuffer();
  for (final (code, _) in _languages) {
    final arb =
        jsonDecode(readFile('lib/l10n/app_$code.arb')) as Map<String, Object?>;
    String text(String key) {
      var result = arb[key]! as String;
      final values = {
        ...contact,
        'screen': arb['zoneData']! as String,
        'button': arb['dataDelete']! as String,
      };
      for (final MapEntry(:key, :value) in values.entries) {
        result = result.replaceAll('{$key}', value);
      }
      if (result.contains('{')) throw FormatException('$code: $key: $result');
      return html.convert(result);
    }

    articles
      ..writeln('<article id="$code" lang="$code">')
      ..writeln('<h1>Chess Paws: ${text('privacyTitle')}</h1>')
      ..writeln('<p>${text('privacyIntro')}</p>');
    for (final section in _sections) {
      articles
        ..writeln('<h2>${text('privacy${section}Title')}</h2>')
        ..writeln('<p>${text('privacy${section}Text')}</p>');
    }
    articles.writeln('</article>');
  }

  final links = [
    for (final (code, name) in _languages)
      '<a href="#$code" lang="$code">$name</a>',
  ].join(' · ');
  return '''
<!DOCTYPE html>
<!-- Written by tools/privacy_page.dart. Do not edit by hand. -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Chess Paws: Privacy</title>
<style>
body { margin: 0; background: #fffbf2; color: #243e30; font: 18px/1.55 system-ui, sans-serif; }
main { max-width: 42rem; margin: 0 auto; padding: 1.5rem 1.25rem 4rem; }
a { color: #195b50; }
h1 { font-size: 1.7rem; line-height: 1.25; }
h2 { font-size: 1.2rem; margin: 1.8rem 0 .3rem; }
p { margin: .3rem 0; }
article + article { margin-top: 3rem; padding-top: 1rem; border-top: 2px solid #d6ddbf; }
</style>
</head>
<body>
<main>
<nav>$links</nav>
$articles</main>
</body>
</html>
''';
}

void main() {
  final page = privacyPage((path) => File(path).readAsStringSync());
  File(privacyPagePath)
    ..createSync(recursive: true)
    ..writeAsStringSync(page);
  stdout.writeln('Written: $privacyPagePath');
  if (page.contains(RegExp(r'\[[A-Z ]+\]'))) {
    stdout.writeln(
      'NOT ready to publish: the name, address and date are still missing '
      '(lib/core/config/flags.dart).',
    );
  }
}
