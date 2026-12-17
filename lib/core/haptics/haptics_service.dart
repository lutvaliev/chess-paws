import 'dart:async';

import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Haptic strengths used by the app (docs/ux/board.md §6).
enum Haptic { selection, light, medium }

/// Haptic feedback; supplemental only, never the sole cue.
// An interface (not a typedef) so tests can provide recording fakes.
// ignore: one_member_abstracts
abstract interface class HapticsService {
  void play(Haptic haptic);
}

/// [HapticsService] over Flutter's [HapticFeedback] (no package). The OS
/// already ignores it when system haptics are off.
class SystemHapticsService implements HapticsService {
  SystemHapticsService({required bool Function() isEnabled})
    : _isEnabled = isEnabled;

  final bool Function() _isEnabled;

  @override
  void play(Haptic haptic) {
    if (!_isEnabled()) return;
    unawaited(switch (haptic) {
      Haptic.selection => HapticFeedback.selectionClick(),
      Haptic.light => HapticFeedback.lightImpact(),
      Haptic.medium => HapticFeedback.mediumImpact(),
    });
  }
}

/// The app's haptics. Override with a fake in tests.
final hapticsServiceProvider = Provider<HapticsService>(
  (ref) => SystemHapticsService(
    isEnabled: () => ref.read(soundsEnabledProvider),
  ),
);
