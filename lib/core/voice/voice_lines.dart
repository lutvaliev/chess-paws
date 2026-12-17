import 'dart:convert';

/// Highest `schemaVersion` of `voice_lines.json` this build understands.
const int voiceLinesSchemaVersion = 1;

/// `assets/content/voice_lines.json`: every `uhu.*` key → text per
/// language (LESSON_SCHEMA §9). Translator `notes` are dropped on load:
/// they are never shown in the app.
class VoiceLines {
  const VoiceLines(this._lines);

  /// Parses the JSON text. Throws [FormatException] with a clear message
  /// if the document is not a valid v1 voice-lines file.
  factory VoiceLines.parse(String source) {
    final Object? doc;
    try {
      doc = jsonDecode(source);
    } on FormatException catch (e) {
      throw FormatException('voice_lines.json: invalid JSON: ${e.message}');
    }
    if (doc is! Map<String, Object?>) {
      throw const FormatException(
        'voice_lines.json: top level must be an object',
      );
    }
    final version = doc['schemaVersion'];
    if (version is! int || version < 1 || version > voiceLinesSchemaVersion) {
      throw FormatException(
        'voice_lines.json: unsupported schemaVersion $version',
      );
    }
    final lines = doc['lines'];
    if (lines is! Map<String, Object?>) {
      throw const FormatException(
        'voice_lines.json: "lines" must be an object',
      );
    }
    final out = <String, Map<String, String>>{};
    for (final MapEntry(:key, :value) in lines.entries) {
      if (!key.startsWith('uhu.')) {
        throw FormatException(
          'voice_lines.json: key "$key" must start with uhu.',
        );
      }
      if (value is! Map<String, Object?>) {
        throw FormatException('voice_lines.json: "$key" must be an object');
      }
      final texts = <String, String>{};
      for (final MapEntry(key: lang, value: text) in value.entries) {
        if (lang == 'notes') continue;
        if (text is! String) {
          throw FormatException('voice_lines.json: "$key".$lang must be text');
        }
        if (text.trim().isNotEmpty) texts[lang] = text;
      }
      out[key] = Map.unmodifiable(texts);
    }
    return VoiceLines(Map.unmodifiable(out));
  }

  /// No lines (content failed to load): everything is silent.
  static const empty = VoiceLines({});

  /// Bundle location.
  static const bundleKey = 'assets/content/voice_lines.json';

  final Map<String, Map<String, String>> _lines;

  /// All keys.
  Iterable<String> get keys => _lines.keys;

  /// Whether [key] exists (in any language).
  bool contains(String key) => _lines.containsKey(key);

  /// Text of [key] in [language], or `null`. Never falls back to another
  /// language (D-017): a missing translation means "no voice".
  String? text(String key, String language) => _lines[key]?[language];
}
