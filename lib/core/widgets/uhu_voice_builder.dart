import 'dart:async';

import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rebuilds with what Uhu is saying: [builder] gets whether he speaks and
/// the latest line (kept after it ends).
class UhuVoiceBuilder extends ConsumerStatefulWidget {
  const UhuVoiceBuilder({required this.builder, super.key});

  final Widget Function(
    BuildContext context, {
    required bool speaking,
    required VoiceLine? line,
  })
  builder;

  @override
  ConsumerState<UhuVoiceBuilder> createState() => _UhuVoiceBuilderState();
}

class _UhuVoiceBuilderState extends ConsumerState<UhuVoiceBuilder> {
  late final List<StreamSubscription<Object?>> _subs;
  late bool _speaking;
  VoiceLine? _line;

  @override
  void initState() {
    super.initState();
    final voice = ref.read(voiceServiceProvider);
    _speaking = voice.isSpeaking;
    // A line that began before this widget was there.
    if (_speaking) _line = voice.currentLine;
    _subs = [
      voice.speakingChanges.listen((v) => _update(() => _speaking = v)),
      voice.lineChanges.listen((line) {
        if (line != null) _update(() => _line = line);
      }),
    ];
  }

  /// The voice streams are synchronous: a line can stop while another
  /// screen is being torn down, and then setState has to wait.
  void _update(VoidCallback change) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(change);
      });
    } else {
      setState(change);
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, speaking: _speaking, line: _line);
}
