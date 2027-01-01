import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Largest difference in one color channel (0–255) that counts as rendering
/// noise. The same Flutter version antialiases edges and shadows slightly
/// differently on different Macs and macOS versions.
const goldenMaxChannelDelta = 48;

/// Largest share of pixels that may differ at all.
const goldenMaxDifferingShare = 0.003;

/// Whether two RGBA images of equal size differ only by rendering noise.
///
/// Both limits must hold: a real change has either a strong color difference
/// (a moved or new shape) or covers many pixels (a changed tint).
bool isRenderingNoise(Uint8List actual, Uint8List expected) {
  if (actual.length != expected.length || actual.isEmpty) return false;
  final allowed = (actual.length ~/ 4) * goldenMaxDifferingShare;
  var differing = 0;
  for (var pixel = 0; pixel < actual.length; pixel += 4) {
    var changed = false;
    for (var i = pixel; i < pixel + 4; i++) {
      final delta = (actual[i] - expected[i]).abs();
      if (delta > goldenMaxChannelDelta) return false;
      if (delta > 0) changed = true;
    }
    if (changed && ++differing > allowed) return false;
  }
  return true;
}

/// [LocalFileComparator] that accepts rendering noise (see [isRenderingNoise]).
class TolerantGoldenComparator extends LocalFileComparator {
  /// Resolves goldens from [basedir], as the comparator it replaces did.
  TolerantGoldenComparator(Uri basedir)
    : super(basedir.resolve('golden_test.dart'));

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final goldenBytes = await getGoldenBytes(golden);
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      goldenBytes,
    );
    if (result.passed) {
      result.dispose();
      return true;
    }
    final actual = await _decode(imageBytes);
    final expected = await _decode(Uint8List.fromList(goldenBytes));
    if (actual.width == expected.width &&
        actual.height == expected.height &&
        isRenderingNoise(actual.rgba, expected.rgba)) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }

  Future<({int width, int height, Uint8List rgba})> _decode(
    Uint8List png,
  ) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    final decoded = (
      width: image.width,
      height: image.height,
      rgba: data!.buffer.asUint8List(),
    );
    image.dispose();
    codec.dispose();
    return decoded;
  }
}
