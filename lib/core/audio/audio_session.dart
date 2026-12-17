import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the app's audio is doing right now (D-017).
enum AudioSessionMode {
  /// Only sound effects: iOS `ambient` — mixes with other apps and
  /// respects the silent switch.
  ambient,

  /// Uhu is speaking: iOS `playback` + `mixWithOthers` + `duckOthers`, so
  /// voice is audible with the silent switch on (toddlers cannot read) and
  /// other apps' audio is lowered.
  voice,
}

/// Applies a mode to the platform audio session.
// An interface (not a typedef) so tests can provide recording fakes.
// ignore: one_member_abstracts
abstract interface class AudioSessionPlatform {
  Future<void> apply(AudioSessionMode mode);
}

/// The **single owner** of the iOS audio session (D-017).
///
/// iOS has one `AVAudioSession` per app; `audioplayers` applies any
/// player's audio context to that shared session. If the SFX backend and
/// the voice backend each set their own context they would fight. So
/// neither does: the SFX backend calls [ensureInitialized] (ambient by
/// default) and the voice service brackets every audible line with
/// [beginVoice] / [endVoice]. Native TTS (`AVSpeechSynthesizer`) uses the
/// same shared session and never configures it itself.
///
/// On Android there is no shared session: each player carries its own
/// audio attributes (SFX: sonification, no focus; voice: speech with a
/// transient may-duck focus request), so this coordinator is a no-op there.
class AudioSessionCoordinator {
  AudioSessionCoordinator(this._platform);

  final AudioSessionPlatform _platform;

  AudioSessionMode? _applied;
  var _voiceUsers = 0;
  Future<void> _chain = Future.value();

  /// The mode last requested.
  AudioSessionMode get mode =>
      _voiceUsers > 0 ? AudioSessionMode.voice : AudioSessionMode.ambient;

  /// Applies the current mode once (first sound effect or voice line).
  Future<void> ensureInitialized() => _sync();

  /// A voice line starts (nested calls are counted).
  Future<void> beginVoice() {
    _voiceUsers++;
    return _sync();
  }

  /// A voice line ended.
  Future<void> endVoice() {
    if (_voiceUsers > 0) _voiceUsers--;
    return _sync();
  }

  Future<void> _sync() {
    // Serialize so the platform sees the modes in request order.
    return _chain = _chain.then((_) async {
      final wanted = mode;
      if (_applied == wanted) return;
      try {
        await _platform.apply(wanted);
        _applied = wanted;
      } on Object catch (e) {
        if (kDebugMode) debugPrint('AudioSession: could not apply $wanted: $e');
      }
    });
  }
}

/// [AudioSessionPlatform] over `audioplayers`' global audio context.
class AudioplayersSessionPlatform implements AudioSessionPlatform {
  const AudioplayersSessionPlatform();

  /// Audio attributes of sound-effect players on Android.
  static const sfxAndroid = AudioContextAndroid(
    contentType: AndroidContentType.sonification,
    usageType: AndroidUsageType.game,
    audioFocus: AndroidAudioFocus.none,
  );

  /// Audio attributes of the voice player on Android.
  static const voiceAndroid = AudioContextAndroid(
    contentType: AndroidContentType.speech,
    // usageType: media (the default).
    audioFocus: AndroidAudioFocus.gainTransientMayDuck,
  );

  @override
  Future<void> apply(AudioSessionMode mode) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final ios = switch (mode) {
      AudioSessionMode.ambient => AudioContextIOS(
        category: AVAudioSessionCategory.ambient,
      ),
      // Category `playback` is AudioContextIOS's default.
      AudioSessionMode.voice => AudioContextIOS(
        options: const {
          AVAudioSessionOptions.mixWithOthers,
          AVAudioSessionOptions.duckOthers,
        },
      ),
    };
    await AudioPlayer.global.setAudioContext(
      AudioContext(iOS: ios, android: sfxAndroid),
    );
  }
}

/// The app's audio-session owner. Override in tests.
final audioSessionProvider = Provider<AudioSessionCoordinator>(
  (ref) => AudioSessionCoordinator(const AudioplayersSessionPlatform()),
);
