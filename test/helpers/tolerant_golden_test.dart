import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'tolerant_golden.dart';

void main() {
  // 100 × 100 opaque mid-gray: 0.3 % of it is 30 pixels.
  Uint8List image() => Uint8List(100 * 100 * 4)..fillRange(0, 40000, 128);

  Uint8List changed(int pixels, int delta) {
    final bytes = image();
    for (var pixel = 0; pixel < pixels; pixel++) {
      bytes[pixel * 4] += delta;
    }
    return bytes;
  }

  test('equal images are noise', () {
    expect(isRenderingNoise(image(), image()), isTrue);
  });

  test('a few faintly different pixels are noise', () {
    expect(
      isRenderingNoise(changed(30, goldenMaxChannelDelta), image()),
      isTrue,
    );
  });

  test('one strongly different pixel is a change', () {
    expect(
      isRenderingNoise(changed(1, goldenMaxChannelDelta + 1), image()),
      isFalse,
    );
  });

  test('a faint change over many pixels is a change', () {
    expect(isRenderingNoise(changed(31, 1), image()), isFalse);
  });

  test('images of different length are a change', () {
    expect(isRenderingNoise(Uint8List(4), image()), isFalse);
  });

  group('TolerantGoldenComparator', () {
    Future<Uint8List> png(int width, int height, ui.Color color) async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(color, ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      image.dispose();
      return data!.buffer.asUint8List();
    }

    const gray = ui.Color(0xFF808080);
    final golden = Uri.parse('golden.png');
    late Directory dir;
    late TolerantGoldenComparator comparator;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('golden');
      comparator = TolerantGoldenComparator(dir.uri);
      File.fromUri(
        dir.uri.resolveUri(golden),
      ).writeAsBytesSync(await png(10, 20, gray));
    });

    tearDown(() => dir.delete(recursive: true));

    test('accepts the same picture', () async {
      expect(await comparator.compare(await png(10, 20, gray), golden), isTrue);
    });

    test('accepts one faintly different pixel', () async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawColor(gray, ui.BlendMode.src)
        ..drawRect(
          const ui.Rect.fromLTWH(0, 0, 1, 1),
          ui.Paint()..color = const ui.Color(0xFF8A8A8A),
        );
      final picture = recorder.endRecording();
      final image = await picture.toImage(100, 100);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      image.dispose();
      File.fromUri(
        dir.uri.resolveUri(golden),
      ).writeAsBytesSync(await png(100, 100, gray));

      expect(
        await comparator.compare(data!.buffer.asUint8List(), golden),
        isTrue,
      );
    });

    test('rejects a different color', () async {
      final red = await png(10, 20, const ui.Color(0xFFFF0000));
      await expectLater(
        comparator.compare(red, golden),
        throwsA(isA<FlutterError>()),
      );
    });

    test('rejects other dimensions with as many pixels', () async {
      final turned = await png(20, 10, gray);
      await expectLater(
        comparator.compare(turned, golden),
        throwsA(isA<FlutterError>()),
      );
    });
  });
}
