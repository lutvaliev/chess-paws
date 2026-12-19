// Asset report for artists and sound designers (CLAUDE.md §2).
//
//   dart run tools/check_assets.dart
//
// Fails when a manifest entry points at a missing file, or when content
// (chapters, stickers, costumes, themes) uses a key the manifest lacks.
// Also lists files no entry uses and how many entries are placeholders.
import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// One entry of `assets/manifest.yaml`.
typedef ManifestEntry = ({String kind, String status, String? path});

Map<String, ManifestEntry> readManifest(Directory root) {
  final doc = loadYaml(
    File('${root.path}/assets/manifest.yaml').readAsStringSync(),
  );
  final assets = (doc as YamlMap)['assets'] as YamlMap? ?? YamlMap();
  return {
    for (final MapEntry(:key, :value) in assets.entries)
      key as String: (
        kind: (value as YamlMap)['kind'] as String,
        status: value['status'] as String? ?? 'placeholder',
        path: value['path'] as String?,
      ),
  };
}

/// Manifest keys the content files ask for.
Set<String> contentKeys(Directory root) {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('${root.path}/assets/content/$name').readAsStringSync())
          as Map<String, dynamic>;
  final chapters = read('chapters.json')['chapters'] as List<dynamic>;
  final rewards = read('rewards.json');
  final minigames =
      File('${root.path}/assets/content/minigames.json').existsSync()
      ? read('minigames.json')['games'] as List<dynamic>
      : const <dynamic>[];
  return {
    for (final c in chapters) (c as Map<String, dynamic>)['icon'] as String,
    for (final g in minigames)
      if ((g as Map<String, dynamic>)['icon'] case final String icon) icon,
    for (final s in rewards['stickers'] as List<dynamic>)
      if ((s as Map<String, dynamic>)['art'] case {
        'kind': final String kind,
        'id': final String id,
      })
        'sticker.$kind.$id',
    for (final c in rewards['costumes'] as List<dynamic>)
      'costume.${(c as Map<String, dynamic>)['id']}',
    for (final t in rewards['themes'] as List<dynamic>)
      'theme.${(t as Map<String, dynamic>)['id']}',
  };
}

/// Files under the art and sound folders, relative to `assets/`. Voice lines
/// are checked by tools/voice_lines.dart instead.
Set<String> assetFiles(Directory root) => {
  for (final folder in ['images', 'rive', 'audio/sfx'])
    if (Directory('${root.path}/assets/$folder').existsSync())
      for (final f in Directory(
        '${root.path}/assets/$folder',
      ).listSync(recursive: true).whereType<File>())
        if (!f.uri.pathSegments.last.startsWith('.'))
          f.path.substring('${root.path}/assets/'.length),
};

/// Everything the report says.
typedef AssetReport = ({
  List<String> missingFiles,
  List<String> missingKeys,
  List<String> unusedFiles,
  Map<String, ({int placeholder, int done})> byKind,
});

AssetReport checkAssets(Directory root) {
  final manifest = readManifest(root);
  final used = {
    for (final e in manifest.values)
      if (e.path != null) e.path!,
  };
  final byKind = <String, ({int placeholder, int done})>{};
  for (final e in manifest.values) {
    final c = byKind[e.kind] ?? (placeholder: 0, done: 0);
    byKind[e.kind] = e.status == 'final'
        ? (placeholder: c.placeholder, done: c.done + 1)
        : (placeholder: c.placeholder + 1, done: c.done);
  }
  return (
    missingFiles: [
      for (final MapEntry(:key, :value) in manifest.entries)
        if (value.path != null &&
            !File('${root.path}/assets/${value.path}').existsSync())
          '$key: assets/${value.path}',
    ],
    missingKeys: (contentKeys(root).difference(manifest.keys.toSet()).toList()
      ..sort()),
    unusedFiles: (assetFiles(root).difference(used).toList()..sort()),
    byKind: byKind,
  );
}

void main() {
  final report = checkAssets(Directory.current);
  stdout.writeln('Manifest entries by kind (placeholder / final):');
  for (final MapEntry(:key, :value) in report.byKind.entries) {
    stdout.writeln('  $key: ${value.placeholder} / ${value.done}');
  }
  for (final f in report.unusedFiles) {
    stdout.writeln('warning: no manifest entry uses assets/$f');
  }
  for (final f in report.missingFiles) {
    stdout.writeln('error: file missing for $f');
  }
  for (final k in report.missingKeys) {
    stdout.writeln('error: content uses $k, which the manifest lacks');
  }
  if (report.missingFiles.isNotEmpty || report.missingKeys.isNotEmpty) {
    exitCode = 1;
  } else {
    stdout.writeln('All manifest files exist and every content key is listed.');
  }
}
