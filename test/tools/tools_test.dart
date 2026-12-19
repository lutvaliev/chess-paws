import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/check_assets.dart' as assets;
import '../../tools/voice_lines.dart' as voice;

void main() {
  late Directory root;

  void write(String path, String text) => File('${root.path}/$path')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    root = Directory.systemTemp.createTempSync('chess_paws_tools');
    write(
      'assets/content/voice_lines.json',
      jsonEncode({
        'schemaVersion': 1,
        'lines': {
          'uhu.a': {'en': 'Hi, "friend"', 'ru': 'Привет', 'az': 'Salam'},
          'uhu.b': {'en': 'One,\ntwo', 'notes': 'kind'},
        },
      }),
    );
    write('assets/audio/ru/uhu.a.m4a', '');
    write('assets/audio/ru/uhu.typo.m4a', '');
    write('assets/audio/ru/.gitkeep', '');
  });

  tearDown(() => root.deleteSync(recursive: true));

  group('voice_lines', () {
    test('CSV quotes what needs quoting and marks recordings', () {
      final csv = voice.voiceLinesCsv(voice.readVoiceLines(root), {
        'ru': voice.recordedKeys(root, 'ru'),
      });
      expect(csv, startsWith('\uFEFFkey,az,ru,en,notes,'));
      expect(
        csv,
        contains('uhu.a,Salam,Привет,"Hi, ""friend""",,no,yes,no'),
      );
      expect(csv, contains('uhu.b,,,"One,\ntwo",kind,no,no,no'));
    });

    test('missing recordings and recordings with no key', () {
      final gaps = voice.recordingGaps(
        voice.readVoiceLines(root),
        voice.recordedKeys(root, 'ru'),
      );
      expect(gaps.missing, ['uhu.b']);
      expect(gaps.orphans, ['uhu.typo']);
      expect(voice.recordedKeys(root, 'az'), isEmpty);
    });
  });

  group('check_assets', () {
    setUp(() {
      write('assets/manifest.yaml', '''
version: 1
assets:
  sfx.ok:
    kind: audio
    path: audio/sfx/ok.m4a
    status: final
  sfx.gone:
    kind: audio
    path: audio/sfx/gone.m4a
    status: placeholder
  chapter.board:
    kind: painted
    status: placeholder
''');
      write('assets/audio/sfx/ok.m4a', '');
      write('assets/audio/sfx/extra.m4a', '');
      write(
        'assets/content/chapters.json',
        jsonEncode({
          'chapters': [
            {'icon': 'chapter.board'},
            {'icon': 'chapter.bunny'},
          ],
        }),
      );
      write(
        'assets/content/rewards.json',
        jsonEncode({
          'stickers': [
            {
              'art': {'kind': 'chapter', 'id': 'board'},
            },
          ],
          'costumes': <Object>[],
          'themes': [
            {'id': 'meadow'},
          ],
        }),
      );
    });

    test('reports missing files, unknown keys and unused files', () {
      final report = assets.checkAssets(root);
      expect(report.missingFiles, ['sfx.gone: assets/audio/sfx/gone.m4a']);
      expect(report.missingKeys, [
        'chapter.bunny',
        'sticker.chapter.board',
        'theme.meadow',
      ]);
      expect(report.unusedFiles, ['audio/sfx/extra.m4a']);
      expect(report.byKind['audio'], (placeholder: 1, done: 1));
      expect(report.byKind['painted'], (placeholder: 1, done: 0));
    });
  });

  test('the shipped assets pass', () {
    final report = assets.checkAssets(Directory.current);
    expect(report.missingFiles, isEmpty);
    expect(report.missingKeys, isEmpty);
  });
}
