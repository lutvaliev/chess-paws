import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What only the running app does, around `ChessPawsApp` in `main`: it
/// copies the stored sound and voice switches to the players and counts
/// screen time (D-027), except while a grown-up is in charge
/// ([isUncountedPath]). Screen tests leave it out.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final GoRouter _router = ref.read(routerProvider);
  late final ScreenTimeTracker _tracker = ref.read(screenTimeTrackerProvider);

  @override
  void initState() {
    super.initState();
    final boot = ref.read(bootSettingsProvider);
    // Providers must not change while the tree builds.
    if (boot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) applyFeedbackSettings(ref, boot);
      });
    }
    _tracker.start();
    _followLocation();
    _router.routerDelegate.addListener(_followLocation);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_followLocation);
    super.dispose();
  }

  void _followLocation() =>
      _tracker.hold(held: isUncountedPath(currentPath(_router)));

  @override
  Widget build(BuildContext context) {
    ref.listen(storedSettingsProvider, (_, next) {
      final settings = next.value;
      if (settings != null) applyFeedbackSettings(ref, settings);
    });
    return widget.child;
  }
}

/// Copies the stored "sounds" and "voice" switches to their providers.
void applyFeedbackSettings(WidgetRef ref, StoredSettings settings) {
  final sounds = ref.read(soundsEnabledProvider.notifier);
  settings.sounds ? sounds.enable() : sounds.disable();
  ref.read(voiceEnabledProvider.notifier).set(enabled: settings.voice);
}
