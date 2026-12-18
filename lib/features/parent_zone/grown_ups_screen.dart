import 'dart:async';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/parent_zone/gate_challenge.dart';
import 'package:chess_paws/features/parent_zone/parental_gate.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The parent area behind the parental gate: language, age mode and the
/// child's animal for now (D-024); it grows into the full one in Stage 7.
/// Leaving the screen or the app closes the gate again.
class GrownUpsScreen extends ConsumerStatefulWidget {
  const GrownUpsScreen({this.challenge, super.key});

  /// Fixed gate question for tests.
  final GateChallenge? challenge;

  @override
  ConsumerState<GrownUpsScreen> createState() => _GrownUpsScreenState();
}

class _GrownUpsScreenState extends ConsumerState<GrownUpsScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final AppLifecycleListener _lifecycle;
  var _open = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_open) setState(() => _open = false);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _leave() {
    _voice.stop();
    context.go(AppRoutes.map);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _voice.stop();
      },
      child: Scaffold(
        backgroundColor: ForestPalette.cream,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(TapTargets.toddler),
                      ),
                      iconSize: 36,
                      tooltip: l10n.lessonBackToMap,
                      onPressed: _leave,
                      icon: const Icon(Icons.home_rounded),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.grownUpsTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: ForestPalette.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: TapTargets.toddler),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _open
                          ? const _Settings()
                          : ParentalGate(
                              challenge: widget.challenge,
                              onPassed: () {
                                _voice.stop();
                                setState(() => _open = true);
                              },
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(storedSettingsProvider).value ?? StoredSettings.defaults;
    final repo = ref.read(settingsRepositoryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(l10n.setupLanguage),
        LanguageChoice(
          selected: Localizations.localeOf(context).languageCode,
          onSelected: (code) =>
              unawaited(repo.setLanguage(kDefaultProfileId, code)),
        ),
        ChoiceHeading(l10n.setupAge),
        AgeChoice(
          selected: settings.ageMode,
          onSelected: (mode) =>
              unawaited(repo.setAgeMode(kDefaultProfileId, mode)),
        ),
        ChoiceHeading(l10n.grownUpsAnimal),
        AnimalChoice(
          selected: settings.animal,
          showNames: true,
          onSelected: (animal) =>
              unawaited(repo.setAnimal(kDefaultProfileId, animal)),
        ),
      ],
    );
  }
}
