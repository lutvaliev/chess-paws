import 'dart:io';

import 'package:test/test.dart';

/// lib/chess/ must stay pure Dart (CLAUDE.md §2), and features must not import
/// each other.
void main() {
  Iterable<File> dartFiles(String dir) => Directory(dir).existsSync()
      ? Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
      : const <File>[];

  test('lib/chess does not import Flutter', () {
    final offenders = [
      for (final file in dartFiles('lib/chess'))
        if (RegExp(
          r'''import\s+['"]package:(flutter|flutter_riverpod|chess_paws/(app|core|features|data))''',
        ).hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('features do not import other features', () {
    final importRe = RegExp(
      r'''import\s+['"]package:chess_paws/features/(\w+)/''',
    );
    final offenders = <String>[];
    for (final file in dartFiles('lib/features')) {
      final own = file.path.split('/')[2];
      for (final m in importRe.allMatches(file.readAsStringSync())) {
        if (m.group(1) != own) offenders.add('${file.path} -> ${m.group(1)}');
      }
    }
    expect(offenders, isEmpty);
  });

  test('core and chess never import features or app', () {
    final re = RegExp(
      r'''import\s+['"]package:chess_paws/(features|app)/''',
    );
    final offenders = [
      for (final dir in ['lib/core', 'lib/chess'])
        for (final file in dartFiles(dir))
          if (re.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(offenders, isEmpty);
  });
}
