import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The stored sound choices. `core/` does not know the database: the app
/// binds the two providers below to it (`feedbackStoreOverrides`).
@immutable
class StoredFeedback {
  const StoredFeedback({
    this.sounds = true,
    this.voice = true,
    this.voiceAlwaysOn = false,
  });

  final bool sounds;
  final bool voice;

  /// The 3-5 mode: there is no text to replace the voice (D-027).
  final bool voiceAlwaysOn;
}

/// What is stored now. Unbound (in tests): everything is on.
final storedFeedbackProvider = Provider<StoredFeedback>(
  (ref) => const StoredFeedback(),
);

/// Stores the choices that are not `null`.
typedef SaveFeedback = Future<void> Function({bool? sounds, bool? voice});

/// Unbound (in tests): choices last as long as the container.
final saveFeedbackProvider = Provider<SaveFeedback>(
  (ref) => ({sounds, voice}) async {},
);

/// The "sounds" switch: gates sound effects and haptics
/// (docs/ux/board.md §6). Stored in the profile settings.
final soundsEnabledProvider = NotifierProvider<SoundsEnabled, bool>(
  SoundsEnabled.new,
);

/// The "voice" switch as a grown-up set it. Whether Uhu really is silent is
/// [voiceMutedProvider].
final voiceEnabledProvider = NotifierProvider<VoiceEnabled, bool>(
  VoiceEnabled.new,
);

/// Uhu's lines are shown but not heard. Never in the 3-5 mode.
final voiceMutedProvider = Provider<bool>((ref) {
  final alwaysOn = ref.watch(
    storedFeedbackProvider.select((s) => s.voiceAlwaysOn),
  );
  return !ref.watch(voiceEnabledProvider) && !alwaysOn;
});

class SoundsEnabled extends StoredSwitch {
  @override
  bool read(StoredFeedback stored) => stored.sounds;

  @override
  Future<void> write(SaveFeedback save, {required bool enabled}) =>
      save(sounds: enabled);
}

class VoiceEnabled extends StoredSwitch {
  @override
  bool read(StoredFeedback stored) => stored.voice;

  @override
  Future<void> write(SaveFeedback save, {required bool enabled}) =>
      save(voice: enabled);
}

/// A switch in the profile settings that takes effect before it is saved.
abstract class StoredSwitch extends Notifier<bool> {
  /// What was just chosen, until the database has it.
  bool? _chosen;

  @protected
  bool read(StoredFeedback stored);

  @protected
  Future<void> write(SaveFeedback save, {required bool enabled});

  @override
  bool build() {
    final stored = ref.watch(storedFeedbackProvider.select(read));
    if (stored == _chosen) _chosen = null;
    return _chosen ?? stored;
  }

  void enable() => unawaited(set(enabled: true));

  void disable() => unawaited(set(enabled: false));

  /// Takes effect at once. Returns whether it could be saved; if not, the
  /// switch goes back to the saved choice.
  Future<bool> set({required bool enabled}) async {
    _chosen = enabled;
    state = enabled;
    try {
      await write(ref.read(saveFeedbackProvider), enabled: enabled);
      return true;
    } on Object catch (e) {
      debugPrint('Settings: switch not saved: ${e.runtimeType}');
      if (ref.mounted && _chosen == enabled) {
        _chosen = null;
        state = read(ref.read(storedFeedbackProvider));
      }
      return false;
    }
  }
}
