/// Strict access to JSON content fields, shared by the content parsers. Every
/// problem throws a [ContentException] naming the file and the JSON path.
library;

import 'dart:convert';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart'
    show ContentException, contentSchemaVersion;

final _idPattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// A JSON value that knows its path, so errors name the exact place.
class JsonValue {
  const JsonValue(this.value, this.path, this.source);

  final Object? value;
  final String path;
  final String source;

  Never fail(String rel, String message) {
    final p = rel.isEmpty ? path : (path.isEmpty ? rel : '$path.$rel');
    throw ContentException(source, '$p: $message');
  }

  String _join(String key) => path.isEmpty ? key : '$path.$key';

  JsonFields obj(String key) {
    final v = value;
    if (v is! Map<String, Object?>) fail('', 'must be an object');
    return JsonFields(v, path, source);
  }

  String string(String key) {
    final v = value;
    if (v is! String || v.isEmpty) fail('', 'must be a non-empty string');
    return v;
  }

  List<JsonValue> list(String key) {
    final v = value;
    if (v is! List<Object?>) fail('', 'must be an array');
    return [for (final (i, e) in v.indexed) JsonValue(e, '$path[$i]', source)];
  }

  String voiceKey(String key) {
    final s = string(key);
    if (!s.startsWith('uhu.')) fail('', 'voice key "$s" must start with uhu.');
    return s;
  }

  Square square(String rel, BoardSize size) {
    final v = value;
    final s = v is String ? Square.tryParse(v) : null;
    if (s == null) fail('', '"$v" is not a square');
    if (!size.contains(s)) fail('', '${s.name} is off the $size board');
    return s;
  }
}

/// A JSON object with typed, strict field access.
class JsonFields extends JsonValue {
  const JsonFields(Map<String, Object?> super.value, super.path, super.source);

  factory JsonFields.root(String json, String source) {
    final Object? doc;
    try {
      doc = jsonDecode(json);
    } on FormatException catch (e) {
      throw ContentException(source, 'invalid JSON: ${e.message}');
    }
    if (doc is! Map<String, Object?>) {
      throw ContentException(source, 'top level must be an object');
    }
    return JsonFields(doc, '', source);
  }

  Map<String, Object?> get map => value! as Map<String, Object?>;

  bool has(String key) => map[key] != null;

  JsonValue field(String key) {
    if (!map.containsKey(key) || map[key] == null) {
      fail(key, 'is required');
    }
    return JsonValue(map[key], _join(key), source);
  }

  @override
  JsonFields obj(String key) => field(key).obj('');

  @override
  String string(String key) => field(key).string('');

  @override
  List<JsonValue> list(String key) => field(key).list('');

  @override
  String voiceKey(String key) => field(key).voiceKey('');

  String id(String key) {
    final s = string(key);
    if (!_idPattern.hasMatch(s)) fail(key, '"$s" must be snake_case');
    return s;
  }

  int integer(String key, {int? min, int? max}) {
    final v = map[key];
    if (v is! int) fail(key, 'must be an integer');
    if ((min != null && v < min) || (max != null && v > max)) {
      fail(key, '$v is out of range ${min ?? ''}–${max ?? ''}');
    }
    return v;
  }

  bool boolean(String key) {
    final v = map[key];
    if (v is! bool) fail(key, 'must be true or false');
    return v;
  }

  T enumValue<T extends Enum>(String key, List<T> values) {
    final s = string(key);
    for (final v in values) {
      if (v.name == s) return v;
    }
    return fail(key, '"$s" is not one of ${values.map((v) => v.name)}');
  }

  Set<AgeMode> ageModes(String key) {
    final modes = {
      for (final (i, v) in list(key).indexed)
        () {
          final s = v.string('$key[$i]');
          for (final m in AgeMode.values) {
            if (m.name == s) return m;
          }
          return v.fail('', '"$s" is not an age mode');
        }(),
    };
    if (modes.isEmpty) fail(key, 'must not be empty');
    return Set.unmodifiable(modes);
  }

  void schemaVersion() {
    final v = map['schemaVersion'];
    if (v is! int || v < 1) fail('schemaVersion', 'must be a positive integer');
    if (v > contentSchemaVersion) {
      fail('schemaVersion', 'version $v is newer than this app understands');
    }
  }
}
