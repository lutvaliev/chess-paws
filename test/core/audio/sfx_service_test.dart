import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingBackend implements SfxBackend {
  _RecordingBackend({this.fail = false});

  final bool fail;
  final played = <String>[];
  final volumes = <double>[];

  @override
  Future<void> playAsset(String bundlePath, {double volume = 1}) async {
    if (fail) throw Exception('decoder exploded');
    played.add(bundlePath);
    volumes.add(volume);
  }
}

void main() {
  final manifest = AssetManifest.parse('''
assets:
  sfx.board.move:
    kind: audio
    path: audio/sfx/sfx.board.move.m4a
''');

  ({ManifestSfxService service, _RecordingBackend backend, List<String> warns})
  make({bool enabled = true, bool fail = false}) {
    final backend = _RecordingBackend(fail: fail);
    final warns = <String>[];
    final service = ManifestSfxService(
      manifest: Future.value(manifest),
      backend: backend,
      isEnabled: () => enabled,
      warn: warns.add,
    );
    return (service: service, backend: backend, warns: warns);
  }

  test('plays the manifest path', () async {
    final m = make();
    m.service.play(Sfx.move);
    await pumpEventQueue();
    expect(m.backend.played, ['assets/audio/sfx/sfx.board.move.m4a']);
    expect(m.warns, isEmpty);
  });

  test('a missing manifest entry only warns', () async {
    final m = make();
    expect(() => m.service.play(Sfx.win), returnsNormally);
    await pumpEventQueue();
    expect(m.backend.played, isEmpty);
    expect(m.warns.single, contains('sfx.board.win'));
  });

  test('a failing player (missing file) only warns', () async {
    final m = make(fail: true);
    expect(() => m.service.play(Sfx.move), returnsNormally);
    await pumpEventQueue();
    expect(m.warns.single, contains('could not play'));
  });

  test('a failing manifest only warns', () async {
    final warns = <String>[];
    ManifestSfxService(
      manifest: Future.error(StateError('no manifest')),
      backend: _RecordingBackend(),
      isEnabled: () => true,
      warn: warns.add,
    ).play(Sfx.move);
    await pumpEventQueue();
    expect(warns, hasLength(1));
  });

  test('disabled sounds are silent', () async {
    final m = make(enabled: false);
    m.service.play(Sfx.move);
    await pumpEventQueue();
    expect(m.backend.played, isEmpty);
  });

  test('ducked effects play at 40 % and are never skipped', () async {
    final m = make();
    m.service.play(Sfx.move);
    await pumpEventQueue();
    m.service.setDucked(ducked: true);
    m.service.play(Sfx.move);
    await pumpEventQueue();
    m.service.setDucked(ducked: false);
    m.service.play(Sfx.move);
    await pumpEventQueue();
    expect(m.backend.volumes, [1, duckedVolume, 1]);
  });
}
