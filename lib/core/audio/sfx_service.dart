import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays short sound effects. Fire-and-forget: never throws, never blocks.
// An interface (not a typedef) so tests can provide recording fakes.
// ignore: one_member_abstracts
abstract interface class SfxService {
  /// Plays [sfx] if sounds are enabled. Missing files only log in debug.
  void play(Sfx sfx);
}

/// Low-level playback of one bundled asset; swapped out in tests.
// An interface (not a typedef) so tests can provide recording fakes.
// ignore: one_member_abstracts
abstract interface class SfxBackend {
  /// Plays the bundle asset at [bundlePath] (`assets/...`).
  Future<void> playAsset(String bundlePath);
}

/// [SfxService] that resolves sounds through the asset manifest.
class ManifestSfxService implements SfxService {
  ManifestSfxService({
    required Future<AssetManifest> manifest,
    required SfxBackend backend,
    required bool Function() isEnabled,
    void Function(String message)? warn,
  }) : _manifest = manifest,
       _backend = backend,
       _isEnabled = isEnabled,
       _warn = warn ?? _debugWarn;

  final Future<AssetManifest> _manifest;
  final SfxBackend _backend;
  final bool Function() _isEnabled;
  final void Function(String message) _warn;

  static void _debugWarn(String message) {
    if (kDebugMode) debugPrint(message);
  }

  @override
  void play(Sfx sfx) {
    if (!_isEnabled()) return;
    unawaited(_play(sfx));
  }

  Future<void> _play(Sfx sfx) async {
    try {
      final path = (await _manifest).bundlePathFor(sfx.key);
      if (path == null) {
        _warn('SfxService: no manifest entry for ${sfx.key}');
        return;
      }
      await _backend.playAsset(path);
    } on Object catch (e) {
      _warn('SfxService: could not play ${sfx.key}: $e');
    }
  }
}

/// [SfxBackend] on `audioplayers`: a small round-robin pool so overlapping
/// effects (move + check) do not cut each other off. Players are created
/// lazily on first use.
class AudioplayersSfxBackend implements SfxBackend {
  AudioplayersSfxBackend({this.poolSize = 4});

  final int poolSize;
  final List<AudioPlayer> _players = [];
  final List<Future<void>> _ready = [];
  var _next = 0;
  Future<void>? _contextSet;

  final _cache = AudioCache(prefix: '');

  /// Effects mix with other audio, never take audio focus and respect the
  /// iOS silent switch (ambient category).
  Future<void> _ensureContext() =>
      _contextSet ??= AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );

  @override
  Future<void> playAsset(String bundlePath) async {
    // Pick (or create) the player synchronously, before any await, so
    // overlapping calls can never grow the pool past [poolSize] (R10).
    final int index;
    if (_players.length < poolSize) {
      final player = AudioPlayer()..audioCache = _cache;
      _players.add(player);
      _ready.add(_prepare(player));
      index = _players.length - 1;
    } else {
      index = _next % poolSize;
      _next++;
    }
    final player = _players[index];
    await _ensureContext();
    await _ready[index];
    await player.stop();
    await player.play(AssetSource(bundlePath));
  }

  static Future<void> _prepare(AudioPlayer player) async {
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
  }

  /// Number of players created so far (never above [poolSize]).
  @visibleForTesting
  int get playerCount => _players.length;

  Future<void> dispose() async {
    for (final p in _players) {
      await p.dispose();
    }
    _players.clear();
    _ready.clear();
  }
}

/// The app's sound-effect player. Override with a fake in tests.
final sfxServiceProvider = Provider<SfxService>((ref) {
  final backend = AudioplayersSfxBackend();
  ref.onDispose(backend.dispose);
  return ManifestSfxService(
    manifest: ref.watch(assetManifestProvider.future),
    backend: backend,
    isEnabled: () => ref.read(soundsEnabledProvider),
  );
});
