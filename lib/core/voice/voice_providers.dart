import 'package:chess_paws/core/audio/audio_session.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/default_voice_service.dart';
import 'package:chess_paws/core/voice/voice_backends.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/core/voice/voice_service.dart';

/// `assets/content/voice_lines.json`. Never fails: a broken file yields
/// [VoiceLines.empty] (everything silent, bubbles still work).
final voiceLinesProvider = FutureProvider<VoiceLines>((ref) async {
  try {
    return VoiceLines.parse(await rootBundle.loadString(VoiceLines.bundleKey));
  } on Object catch (e) {
    debugPrint('Voice: could not load ${VoiceLines.bundleKey}: $e');
    return VoiceLines.empty;
  }
});

/// Language of Uhu's voice (`az`, `ru`, `en`): the app's current locale,
/// kept in sync by [VoiceLanguageSync].
final voiceLanguageProvider = NotifierProvider<VoiceLanguage, String>(
  VoiceLanguage.new,
);

class VoiceLanguage extends Notifier<String> {
  @override
  String build() => 'en';

  // Riverpod notifiers expose intent-named methods by convention.
  // ignore: use_setters_to_change_properties
  void set(String languageCode) => state = languageCode;
}

/// Debug switch "Simulate no voice" (map.md §8): forces the no-voice path.
final simulateNoVoiceProvider = NotifierProvider<SimulateNoVoice, bool>(
  SimulateNoVoice.new,
);

class SimulateNoVoice extends Notifier<bool> {
  @override
  bool build() => false;

  // Riverpod notifiers expose intent-named methods by convention.
  // ignore: use_setters_to_change_properties
  void set({required bool enabled}) => state = enabled;
}

/// Uhu's voice. Override with a fake in tests.
final voiceServiceProvider = Provider<VoiceService>((ref) {
  final session = ref.watch(audioSessionProvider);
  final audio = AudioplayersVoiceBackend(session: session);
  final service = DefaultVoiceService(
    lines: ref.watch(voiceLinesProvider.future),
    language: () => ref.read(voiceLanguageProvider),
    audio: audio,
    tts: MethodChannelTtsBackend(),
    bundledAssets: loadBundledAssets,
    sfx: ref.watch(sfxServiceProvider),
    session: session,
    simulateNoVoice: () =>
        ref.read(simulateNoVoiceProvider) || ref.read(voiceMutedProvider),
    warn: (m) {
      if (kDebugMode) debugPrint(m);
    },
  );
  // Listened to through the container: screens only read this provider, and
  // Riverpod pauses `ref.listen` in a provider nobody listens to.
  final muted = ref.container.listen(voiceMutedProvider, (_, muted) {
    if (muted) service.stop();
  });
  // Voice never plays in the background (D-020): stop it and return the
  // audio session to ambient as soon as the app is hidden or paused.
  final lifecycle = AppLifecycleListener(
    onHide: service.suspend,
    onPause: service.suspend,
    onShow: service.resumeFromBackground,
    onResume: service.resumeFromBackground,
  );
  ref.onDispose(() {
    muted.close();
    lifecycle.dispose();
    service.dispose();
    audio.dispose().ignore();
  });
  return service;
});

/// Keeps [voiceLanguageProvider] equal to the language of the nearest
/// `Localizations`. Put it under `MaterialApp` (its `builder`).
class VoiceLanguageSync extends ConsumerStatefulWidget {
  const VoiceLanguageSync({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<VoiceLanguageSync> createState() => _VoiceLanguageSyncState();
}

class _VoiceLanguageSyncState extends ConsumerState<VoiceLanguageSync> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.maybeLocaleOf(context)?.languageCode;
    if (code == null || code == ref.read(voiceLanguageProvider)) return;
    // Providers must not change during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(voiceLanguageProvider.notifier).set(code);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
