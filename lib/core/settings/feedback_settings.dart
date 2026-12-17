import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's "sounds" toggle: gates sound effects and haptics
/// (docs/ux/board.md §6). In-memory until settings persist (later stage).
final soundsEnabledProvider = NotifierProvider<SoundsEnabled, bool>(
  SoundsEnabled.new,
);

class SoundsEnabled extends Notifier<bool> {
  @override
  bool build() => true;

  void enable() => state = true;

  void disable() => state = false;
}
