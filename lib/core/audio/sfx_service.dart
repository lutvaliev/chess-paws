import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays short sound effects. Fire-and-forget: never throws, never blocks.
abstract interface class SfxService {
  /// Plays [sfx] if sounds are enabled. Missing files only log in debug.
  void play(Sfx sfx);

  /// While [ducked], effects play at [duckedVolume] (Uhu is speaking,
  /// docs/ux/lesson.md §8.3). Effects are never skipped because of voice.
  void setDucked({required bool ducked});
}

/// Volume of sound effects while Uhu speaks (≈ −8 dB).
const double duckedVolume = 0.4;

/// Low-level playback of one bundled asset; swapped out in tests.
// An interface (not a typedef) so tests can provide recording fakes.
// ignore: one_member_abstracts
abstract interface class SfxBackend {
  /// Plays the bundle asset at [bundlePath] (`assets/...`) at [volume]
  /// (0–1).
  Future<void> playAsset(String bundlePath, {double volume = 1});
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
  var _ducked = false;

  /// Whether effects are currently ducked.
  bool get ducked => _ducked;

  @override
  void setDucked({required bool ducked}) => _ducked = ducked;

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
      await _backend.playAsset(path, volume: _ducked ? duckedVolume : 1);
    } on Object catch (e) {
      _warn('SfxService: could not play ${sfx.key}: $e');
    }
  }
}

/// [SfxBackend] on `audioplayers`: a small round-robin pool so overlapping
/// effects (move + check) do not cut each other off. Players are created
/// lazily on first use.
class AudioplayersSfxBackend implements SfxBackend {
  AudioplayersSfxBackend({
    required AudioSessionCoordinator session,
    this.poolSize = 4,
  }) : _session = session;

  final AudioSessionCoordinator _session;
  final int poolSize;
  final List<AudioPlayer> _players = [];
  final List<Future<void>> _ready = [];
  var _next = 0;

  final _cache = AudioCache(prefix: '');

  @override
  Future<void> playAsset(String bundlePath, {double volume = 1}) async {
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
    // The iOS session is owned by [AudioSessionCoordinator] (ambient unless
    // Uhu speaks); this backend never sets it itself.
    await _session.ensureInitialized();
    await _ready[index];
    await player.stop();
    await player.play(AssetSource(bundlePath), volume: volume);
  }

  static Future<void> _prepare(AudioPlayer player) async {
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    // Android: per-player attributes (effects mix in and never take audio
    // focus). iOS has a single session, see [AudioSessionCoordinator].
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await player.setAudioContext(
        AudioContext(android: AudioplayersSessionPlatform.sfxAndroid),
      );
    }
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
  final backend = AudioplayersSfxBackend(
    session: ref.watch(audioSessionProvider),
  );
  ref.onDispose(backend.dispose);
  return ManifestSfxService(
    manifest: ref.watch(assetManifestProvider.future),
    backend: backend,
    isEnabled: () => ref.read(soundsEnabledProvider),
  );
});
