// The "sounds" toggle gates both sound effects and haptics; a broken or
// missing manifest / file never reaches the child.
import 'dart:convert';

import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:flutter/services.dart' hide AssetManifest;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Backend implements SfxBackend {
  final played = <String>[];
  @override
  Future<void> playAsset(String bundlePath, {double volume = 1}) async =>
      played.add(bundlePath);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> platformCalls;
  late List<MethodCall> audioCalls;

  setUp(() {
    platformCalls = [];
    audioCalls = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
            platformCalls.add(call);
            return null;
          });
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
        audioCalls.add(call);
        return null;
      });
    }
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(SystemChannels.platform, null);
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  Iterable<String?> vibrations() => platformCalls
      .where((c) => c.method == 'HapticFeedback.vibrate')
      .map((c) => c.arguments as String?);

  group('haptics', () {
    test('each strength maps to the matching system feedback', () async {
      final h = SystemHapticsService(isEnabled: () => true)
        ..play(Haptic.selection)
        ..play(Haptic.light)
        ..play(Haptic.medium);
      expect(h, isNotNull);
      await pumpEventQueue();
      expect(vibrations(), [
        'HapticFeedbackType.selectionClick',
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
    });

    test('sounds off → no haptics either (app provider)', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(soundsEnabledProvider.notifier).disable();
      final haptics = container.read(hapticsServiceProvider);
      Haptic.values.forEach(haptics.play);
      await pumpEventQueue();
      expect(vibrations(), isEmpty);

      // Turning sounds back on works without rebuilding the service.
      container.read(soundsEnabledProvider.notifier).enable();
      haptics.play(Haptic.light);
      await pumpEventQueue();
      expect(vibrations(), hasLength(1));
    });
  });

  group('sound effects', () {
    test('sounds off → the real provider never touches the player', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(soundsEnabledProvider.notifier).disable();
      final sfx = container.read(sfxServiceProvider);
      for (final s in Sfx.values) {
        expect(() => sfx.play(s), returnsNormally);
      }
      await pumpEventQueue();
      expect(audioCalls, isEmpty);
    });

    test('the toggle is read on every play (no restart needed)', () async {
      var on = false;
      final backend = _Backend();
      final service = ManifestSfxService(
        manifest: Future.value(
          AssetManifest.parse('''
assets:
  sfx.board.move: {kind: audio, path: audio/sfx/m.m4a}
'''),
        ),
        backend: backend,
        isEnabled: () => on,
        warn: (_) {},
      );
      for (var i = 0; i < 20; i++) {
        service.play(Sfx.move);
      }
      on = true;
      service.play(Sfx.move);
      await pumpEventQueue();
      expect(backend.played, ['assets/audio/sfx/m.m4a']);
    });

    test('a painted (file-less) entry for a sound only warns', () async {
      final warns = <String>[];
      final backend = _Backend();
      ManifestSfxService(
        manifest: Future.value(
          AssetManifest.parse('assets:\n  sfx.board.move: {kind: painted}\n'),
        ),
        backend: backend,
        isEnabled: () => true,
        warn: warns.add,
      ).play(Sfx.move);
      await pumpEventQueue();
      expect(backend.played, isEmpty);
      expect(warns.single, contains('sfx.board.move'));
    });

    test('a slow manifest does not block the caller', () async {
      final backend = _Backend();
      final manifest = Future<AssetManifest>.delayed(
        const Duration(milliseconds: 50),
        () => AssetManifest.parse(
          'assets:\n  sfx.board.move: {kind: audio, path: a.m4a}\n',
        ),
      );
      final service = ManifestSfxService(
        manifest: manifest,
        backend: backend,
        isEnabled: () => true,
      );
      final watch = Stopwatch()..start();
      service.play(Sfx.move);
      expect(watch.elapsedMilliseconds, lessThan(20));
      await manifest;
      await pumpEventQueue();
      expect(backend.played, ['assets/a.m4a']);
    });

    test('sound ids are unique manifest keys', () {
      final keys = Sfx.values.map((s) => s.key).toSet();
      expect(keys, hasLength(Sfx.values.length));
      expect(
        keys,
        everyElement(matches(RegExp(r'^sfx\.(board|lesson|ui|map)\.'))),
      );
    });
  });

  group('manifest garbage', () {
    test('unknown top-level and entry keys are ignored', () {
      final m = AssetManifest.parse('''
version: 99
author: someone
extra: [1, 2, 3]
assets:
  sfx.board.move:
    kind: audio
    path: audio/sfx/move.m4a
    loudness: 11
    tags: [a, b]
''');
      expect(m.bundlePathFor('sfx.board.move'), 'assets/audio/sfx/move.m4a');
    });

    test('odd value types fall back safely', () {
      final m = AssetManifest.parse('''
assets:
  a: {kind: audio, path: 42, status: 7}
  b: {kind: image, path: null}
''');
      expect(m['a']?.status, 'placeholder');
      expect(m.bundlePathFor('a'), isNull);
      expect(m.bundlePathFor('b'), isNull);
    });

    test('documents that are not a manifest are rejected', () {
      for (final source in [
        '',
        '   ',
        'just a string',
        '42',
        'assets: 5',
        'assets:\n  a: 5\n',
        'assets:\n  1: {kind: audio}\n',
        'assets:\n  a: {kind: 5}\n',
        '\u0000\u0001garbage: [',
      ]) {
        expect(
          () => AssetManifest.parse(source),
          throwsFormatException,
          reason: source,
        );
      }
    });

    test('entries are read-only', () {
      final m = AssetManifest.parse('assets:\n  a: {kind: audio, path: x}\n');
      expect(
        () => m.entries['b'] = const AssetEntry(
          kind: 'audio',
          status: 'final',
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('assetManifestProvider', () {
    Future<AssetManifest> loadWith(ByteData? Function() reply) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMessageHandler('flutter/assets', (message) async {
              final key = utf8Decode(message!);
              if (key == AssetManifest.bundleKey) return reply();
              return null;
            });
      addTearDown(
        () => messenger.setMockMessageHandler('flutter/assets', null),
      );
      rootBundle.evict(AssetManifest.bundleKey);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return container.read(assetManifestProvider.future);
    }

    test('a garbage manifest yields an empty one, never a crash', () async {
      final m = await loadWith(() => utf8Encode('assets: [\n  :::'));
      expect(m.entries, isEmpty);
    });

    test('a missing manifest yields an empty one', () async {
      final m = await loadWith(() => null);
      expect(m.entries, isEmpty);
    });

    test('a valid bundled manifest loads', () async {
      final m = await loadWith(
        () => utf8Encode(
          'assets:\n  sfx.board.move: {kind: audio, path: s/m.m4a}\n',
        ),
      );
      expect(m.bundlePathFor('sfx.board.move'), 'assets/s/m.m4a');
    });
  });
}

String utf8Decode(ByteData data) => utf8.decode(
  data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
);

ByteData utf8Encode(String s) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
