import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Binds the sound and voice switches of `core/` to the profile settings.
final List<Override> feedbackStoreOverrides = [
  storedFeedbackProvider.overrideWith((ref) {
    final (sounds, voice, mode) = ref.watch(
      currentSettingsProvider.select((s) => (s.sounds, s.voice, s.ageMode)),
    );
    return StoredFeedback(
      sounds: sounds,
      voice: voice,
      voiceAlwaysOn: mode == AgeMode.toddler,
    );
  }),
  saveFeedbackProvider.overrideWith((ref) {
    final settings = ref.watch(settingsRepositoryProvider);
    return ({sounds, voice}) async {
      if (sounds != null) {
        await settings.setSounds(kDefaultProfileId, enabled: sounds);
      }
      if (voice != null) {
        await settings.setVoice(kDefaultProfileId, enabled: voice);
      }
    };
  }),
];
