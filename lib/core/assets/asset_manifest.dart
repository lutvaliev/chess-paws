import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yaml/yaml.dart';

/// One entry of `assets/manifest.yaml`.
@immutable
class AssetEntry {
  const AssetEntry({required this.kind, required this.status, this.path});

  /// `image`, `rive`, `lottie`, `audio` or `painted` (drawn in code).
  final String kind;

  /// `placeholder` or `final`.
  final String status;

  /// Path relative to `assets/`, or `null` for `painted` entries.
  final String? path;

  /// Full bundle path (`assets/...`), or `null` when there is no file.
  String? get bundlePath => path == null ? null : 'assets/$path';
}

/// Logical asset keys → asset files (CLAUDE.md §2: code never hardcodes an
/// asset path, so placeholders can be swapped without code changes).
@immutable
class AssetManifest {
  const AssetManifest(this.entries);

  /// Parses the YAML text of `assets/manifest.yaml`.
  ///
  /// Throws [FormatException] if the document is not a map with an `assets`
  /// map, or an entry lacks `kind`.
  factory AssetManifest.parse(String source) {
    final Object? doc;
    try {
      doc = loadYaml(source);
    } on YamlException catch (e) {
      throw FormatException('Invalid manifest YAML: ${e.message}');
    }
    if (doc is! YamlMap) {
      throw const FormatException('Manifest must be a map');
    }
    final assets = doc['assets'];
    if (assets == null) return empty;
    if (assets is! YamlMap) {
      throw const FormatException('"assets" must be a map');
    }
    final entries = <String, AssetEntry>{};
    for (final MapEntry(:key, :value) in assets.entries) {
      if (key is! String || value is! YamlMap) {
        throw FormatException('Invalid manifest entry: $key');
      }
      final kind = value['kind'];
      if (kind is! String) {
        throw FormatException('Manifest entry $key has no kind');
      }
      final path = value['path'];
      entries[key] = AssetEntry(
        kind: kind,
        status: value['status'] is String
            ? value['status'] as String
            : 'placeholder',
        path: path is String ? path : null,
      );
    }
    return AssetManifest(Map.unmodifiable(entries));
  }

  /// An empty manifest (nothing resolves).
  static const empty = AssetManifest({});

  /// Bundle location of the manifest.
  static const bundleKey = 'assets/manifest.yaml';

  final Map<String, AssetEntry> entries;

  /// The entry for [key], or `null`.
  AssetEntry? operator [](String key) => entries[key];

  /// Bundle path (`assets/...`) for [key], or `null` if unknown or painted.
  String? bundlePathFor(String key) => entries[key]?.bundlePath;
}

/// Loads and caches the asset manifest from the app bundle.
///
/// Never fails: a missing or broken manifest yields [AssetManifest.empty]
/// and a debug warning, so a bad asset can never crash the child's game.
final assetManifestProvider = FutureProvider<AssetManifest>((ref) async {
  try {
    final text = await rootBundle.loadString(AssetManifest.bundleKey);
    return AssetManifest.parse(text);
  } on Object catch (e) {
    debugPrint('AssetManifest: could not load ${AssetManifest.bundleKey}: $e');
    return AssetManifest.empty;
  }
});
