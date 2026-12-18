import 'dart:async';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Content that could not be loaded: Uhu says so and there is one way out,
/// the map (lesson.md §10).
class OopsView extends ConsumerStatefulWidget {
  const OopsView({required this.mode, required this.onMap, super.key});

  static const voiceKey = 'uhu.common.oops_map';

  final AgeMode mode;

  /// Also has to silence Uhu.
  final VoidCallback onMap;

  @override
  ConsumerState<OopsView> createState() => _OopsViewState();
}

class _OopsViewState extends ConsumerState<OopsView> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Under another route (deep link) this screen must not talk over it.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _say();
    });
  }

  void _say() => unawaited(_voice.say(const [OopsView.voiceKey]));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        BoardTopBar(
          ageMode: widget.mode,
          onHome: widget.onMap,
          onRepeat: _say,
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UhuView(
                    size: 128,
                    label: l10n.repeatButtonLabel,
                    onTap: _say,
                  ),
                  const SizedBox(height: 24),
                  RoundButton(
                    key: const ValueKey('oops-map'),
                    diameter: widget.mode == AgeMode.toddler ? 96 : 72,
                    label: l10n.lessonBackToMap,
                    onPressed: widget.onMap,
                    child: const Icon(
                      Icons.home_rounded,
                      color: ForestPalette.ink,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
