import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plays recorded voice files.
abstract interface class VoiceAudioBackend {
  /// Plays the bundle asset [bundlePath]; completes `true` when it played
  /// to the end, `false` if stopped or failed.
  Future<bool> play(String bundlePath);

  /// Stops playback (short fade-out); a pending [play] completes `false`.
  Future<void> stop();
}

/// Text-to-speech fallback (D-008).
abstract interface class TtsBackend {
  /// Whether a voice for [language] (`az`, `ru`, `en`) is installed.
  Future<bool> isLanguageAvailable(String language);

  /// Speaks [text] in [language]; completes `true` when finished, `false`
  /// if stopped or failed. Must never use another language's voice.
  Future<bool> speak(String text, String language);

  /// Stops speaking; a pending [speak] completes `false`.
  Future<void> stop();
}

/// Which voice files exist in the bundle (`assets/audio/{lang}/…`).
typedef BundledAssets = Future<Set<String>> Function();

/// Lists the bundle's assets once (Flutter's asset manifest).
Future<Set<String>> loadBundledAssets() async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest.listAssets().toSet();
  } on Object catch (e) {
    if (kDebugMode) debugPrint('Voice: could not list assets: $e');
    return const {};
  }
}

/// The few player calls the voice backend needs; a seam for tests.
abstract interface class VoicePlayer {
  Future<void> prepare();
  Future<void> setVolume(double volume);
  Future<void> play(String bundlePath);
  Future<void> stop();

  /// Fires when a file played to its end.
  Stream<void> get onComplete;
  Future<void> dispose();
}

/// [VoicePlayer] on an `audioplayers` [AudioPlayer].
class AudioplayersVoicePlayer implements VoicePlayer {
  final AudioPlayer _player = AudioPlayer()
    ..audioCache = AudioCache(prefix: '');

  @override
  Future<void> prepare() async {
    await _player.setReleaseMode(ReleaseMode.stop);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _player.setAudioContext(
        AudioContext(android: AudioplayersSessionPlatform.voiceAndroid),
      );
    }
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> play(String bundlePath) => _player.play(AssetSource(bundlePath));

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> dispose() => _player.dispose();
}

/// [VoiceAudioBackend] on one player.
///
/// Every [play] / [stop] takes a new generation: a slow fade-out of an
/// older [stop] never lowers or stops a newer line, and a [play] whose
/// setup was overtaken never starts.
class AudioplayersVoiceBackend implements VoiceAudioBackend {
  AudioplayersVoiceBackend({
    required AudioSessionCoordinator session,
    VoicePlayer Function()? createPlayer,
    Duration fadeStep = const Duration(milliseconds: 40),
  }) : _session = session,
       _createPlayer = createPlayer ?? AudioplayersVoicePlayer.new,
       _fadeStep = fadeStep;

  final AudioSessionCoordinator _session;
  final VoicePlayer Function() _createPlayer;
  final Duration _fadeStep;
  VoicePlayer? _player;
  Completer<bool>? _pending;
  StreamSubscription<void>? _done;
  var _gen = 0;

  Future<VoicePlayer> _ensurePlayer() async {
    final existing = _player;
    if (existing != null) return existing;
    final player = _player = _createPlayer();
    await player.prepare();
    _done = player.onComplete.listen((_) => _finish(result: true));
    return player;
  }

  void _finish({required bool result}) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete(result);
  }

  @override
  Future<bool> play(String bundlePath) async {
    _finish(result: false);
    final gen = ++_gen;
    final completer = _pending = Completer<bool>();
    try {
      final player = await _ensurePlayer();
      await _session.ensureInitialized();
      if (gen != _gen) {
        _finishIf(completer);
        return completer.future;
      }
      await player.setVolume(1);
      if (gen != _gen) {
        _finishIf(completer);
        return completer.future;
      }
      await player.play(bundlePath);
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Voice: could not play $bundlePath: $e');
      _finishIf(completer);
    }
    return completer.future;
  }

  void _finishIf(Completer<bool> c) {
    if (identical(_pending, c)) _pending = null;
    if (!c.isCompleted) c.complete(false);
  }

  @override
  Future<void> stop() async {
    _finish(result: false);
    final gen = ++_gen;
    final player = _player;
    if (player == null) return;
    try {
      // ~80 ms fade-out so the cut does not click (lesson.md §8.1).
      for (final v in const [0.6, 0.3]) {
        if (gen != _gen) return;
        await player.setVolume(v);
        await Future<void>.delayed(_fadeStep);
      }
      if (gen != _gen) return;
      await player.stop();
    } on Object catch (_) {
      // Stopping must never fail the child's game.
    }
  }

  Future<void> dispose() async {
    _gen++;
    _finish(result: false);
    await _done?.cancel();
    await _player?.dispose();
    _player = null;
  }
}

/// [TtsBackend] over the app's own platform channel `chess_paws/tts`
/// (`ios/Runner/AppDelegate.swift`: `AVSpeechSynthesizer`;
/// `android/.../MainActivity.kt`: `TextToSpeech`). No third-party plugin:
/// `flutter_tts` has no Swift Package Manager support (D-015).
///
/// Native side never configures the iOS audio session; the Dart
/// [AudioSessionCoordinator] owns it.
class MethodChannelTtsBackend implements TtsBackend {
  MethodChannelTtsBackend({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('chess_paws/tts');

  final MethodChannel _channel;
  final Map<String, Future<bool>> _available = {};

  @override
  Future<bool> isLanguageAvailable(String language) =>
      _available[language] ??= _call<bool>('isLanguageAvailable', {
        'language': language,
      }).then((v) => v ?? false);

  @override
  Future<bool> speak(String text, String language) async =>
      await _call<bool>('speak', {'text': text, 'language': language}) ?? false;

  @override
  Future<void> stop() => _call<void>('stop');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // Tests, unsupported platforms: silent.
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('Voice: TTS $method failed: ${e.message}');
      return null;
    }
  }
}
