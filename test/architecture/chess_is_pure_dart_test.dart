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

  test('data never imports features or app; core never imports data', () {
    final re = RegExp(r'''import\s+['"]package:chess_paws/(features|app)/''');
    final offenders = [
      for (final file in dartFiles('lib/data'))
        if (re.hasMatch(file.readAsStringSync())) file.path,
      for (final file in dartFiles('lib/core'))
        if (RegExp(
          r'''import\s+['"]package:chess_paws/data/''',
        ).hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('data does not import widgets', () {
    final re = RegExp(
      r'''(import|export)\s+['"]package:chess_paws/core/widgets/''',
    );
    final offenders = [
      for (final file in dartFiles('lib/data'))
        if (re.hasMatch(file.readAsStringSync())) file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('the lesson engine is pure Dart (transitively, no Flutter)', () {
    final importRe = RegExp(r'''import\s+['"]package:([\w_]+)/([^'"]+)['"]''');
    final seen = <String>{};
    final offenders = <String>[];
    void visit(String path) {
      if (!seen.add(path)) return;
      for (final m in importRe.allMatches(File(path).readAsStringSync())) {
        final pkg = m.group(1)!;
        if (pkg == 'flutter' || pkg == 'flutter_riverpod') {
          offenders.add('$path -> $pkg');
        } else if (pkg == 'chess_paws') {
          visit('lib/${m.group(2)}');
        }
      }
    }

    for (final file in dartFiles('lib/features/lessons/engine')) {
      visit(file.path);
    }
    expect(seen, isNotEmpty);
    expect(offenders, isEmpty);
  });
}
