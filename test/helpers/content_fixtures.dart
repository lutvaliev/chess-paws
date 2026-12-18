import 'dart:convert';

import 'package:flutter/services.dart';

/// An [AssetBundle] over in-memory strings.
class StringBundle extends CachingAssetBundle {
  StringBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw StateError('missing $key');
    return ByteData.sublistView(utf8.encode(s));
  }
}

/// A small valid daily level (a rook collects one carrot).
Map<String, Object?> dailyLevelJson(String id, {String mode = 'toddler'}) => {
  'schemaVersion': 1,
  'id': id,
  'gameId': 'daily',
  'type': 'collectCarrots',
  'ageModes': [mode],
  'titleVoiceKey': 'uhu.t',
  'intro': ['uhu.i'],
  'voice': {'instruction': 'uhu.x'},
  'stars': {'threeMaxHintPoints': 0, 'twoMaxHintPoints': 2},
  'outro': 'uhu.o',
  'position': {'placement': '4/4/4/R3'},
  'carrots': ['a4'],
  'par': 1,
  'solution': ['a1a4'],
};
