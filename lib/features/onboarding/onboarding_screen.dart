import 'dart:async';

import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/idle_bounce.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/uhu_art.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum _Step {
  welcome('uhu.onboarding.welcome'),
  grownUp('uhu.onboarding.grown_up'),
  animal('uhu.onboarding.animal')
  ;

  const _Step(this.voiceKey);

  final String voiceKey;
}

/// The first launch (D-024): Uhu says hello, a grown-up picks language and
/// age, the child picks an animal, then the forest opens. Choices are saved
/// as they are made; the screens return until the last step is finished.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  _Step _step = _Step.welcome;
  AgeMode? _age;
  ForestAnimal? _animal;
  var _finishing = false;
  StreamSubscription<VoiceLine?>? _lines;
  VoiceLine? _line;

  /// The last line could not be heard (no voice for the language): the
  /// 3-5 mode then needs a picture of what to do (D-017).
  var _silent = false;

  @override
  void initState() {
    super.initState();
    _lines = _voice.lineChanges.listen((line) {
      if (!mounted) return;
      setState(() {
        _line = line;
        if (line != null) _silent = !line.audible;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speak();
    });
  }

  @override
  void dispose() {
    unawaited(_lines?.cancel());
    super.dispose();
  }

  void _speak() => unawaited(_voice.say([_step.voiceKey]));

  void _go(_Step step) {
    setState(() => _step = step);
    _speak();
  }

  SettingsRepository get _settings => ref.read(settingsRepositoryProvider);

  void _setLanguage(String code) =>
      unawaited(_settings.setLanguage(kDefaultProfileId, code));

  void _setAge(AgeMode mode) {
    setState(() => _age = mode);
    unawaited(_settings.setAgeMode(kDefaultProfileId, mode));
  }

  Future<void> _finish() async {
    final animal = _animal;
    if (animal == null || _finishing) return;
    _finishing = true;
    _voice.stop();
    try {
      await _settings.setAnimal(kDefaultProfileId, animal);
      await _settings.setOnboarded(kDefaultProfileId, done: true);
    } on Object catch (e) {
      // A full disk must not lock the child out of the forest.
      debugPrint('Onboarding: could not save: ${e.runtimeType}');
    }
    if (mounted) context.go(AppRoutes.map);
  }

  @override
  Widget build(BuildContext context) {
    // The grown-up changed the language: Uhu repeats himself in it.
    ref.listen(voiceLanguageProvider, (before, now) {
      if (before != now && _step == _Step.grownUp) _speak();
    });
    final l10n = AppLocalizations.of(context);
    final toddler = _age == AgeMode.toddler;
    final back = switch (_step) {
      _Step.welcome => null,
      _Step.grownUp => _Step.welcome,
      _Step.animal => _Step.grownUp,
    };
    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && back != null) _go(back);
      },
      child: Scaffold(
        backgroundColor: ForestPalette.cream,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                onBack: back == null ? null : () => _go(back),
                onRepeat: _speak,
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: switch (_step) {
                        _Step.welcome => const _Welcome(),
                        _Step.grownUp => _GrownUpSetup(
                          age: _age,
                          onLanguage: _setLanguage,
                          onAge: _setAge,
                        ),
                        _Step.animal => Column(
                          children: [
                            if (toddler)
                              UhuView(
                                size: 88,
                                speaking: _line != null,
                                pointing: _silent,
                              )
                            else
                              _Title(l10n.animalTitle),
                            const SizedBox(height: 16),
                            IdleBounce(
                              enabled: toddler && _silent && _animal == null,
                              child: AnimalChoice(
                                selected: _animal,
                                showNames: !toddler,
                                onSelected: (a) => setState(() => _animal = a),
                              ),
                            ),
                          ],
                        ),
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: switch (_step) {
                  _Step.welcome => _MainButton(
                    text: l10n.welcomeStart,
                    onPressed: () => _go(_Step.grownUp),
                  ),
                  _Step.grownUp => _MainButton(
                    text: l10n.setupNext,
                    onPressed: _age == null ? null : () => _go(_Step.animal),
                  ),
                  // No words before reading age: the play triangle.
                  _Step.animal when toddler => AnimatedOpacity(
                    opacity: _animal == null ? 0.35 : 1,
                    duration: const Duration(milliseconds: 150),
                    child: IgnorePointer(
                      ignoring: _animal == null,
                      child: IdleBounce(
                        enabled: _animal != null,
                        child: RoundButton(
                          key: const ValueKey('onboarding-finish'),
                          diameter: 88,
                          label: l10n.animalStart,
                          fill: ForestPalette.playGreen,
                          onPressed: () => unawaited(_finish()),
                          child: const PlayTriangle(),
                        ),
                      ),
                    ),
                  ),
                  _Step.animal => _MainButton(
                    text: l10n.animalStart,
                    onPressed: _animal == null
                        ? null
                        : () => unawaited(_finish()),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back on the left, the ear on the right: the places every screen uses.
/// The age is not known yet, so both are toddler-sized.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack, required this.onRepeat});

  final VoidCallback? onBack;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = IconButton.styleFrom(
      fixedSize: const Size.square(TapTargets.toddler),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          if (onBack != null)
            IconButton.filledTonal(
              style: style,
              iconSize: 34,
              tooltip: l10n.setupBack,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          const Spacer(),
          IconButton.filledTonal(
            style: style,
            iconSize: 34,
            tooltip: l10n.repeatButtonLabel,
            onPressed: onRepeat,
            icon: const Icon(Icons.hearing_rounded),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        const UhuScene(),
        const SizedBox(height: 20),
        _Title(l10n.welcomeTitle),
        const SizedBox(height: 8),
        Text(
          l10n.welcomeText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: ForestPalette.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _GrownUpSetup extends StatelessWidget {
  const _GrownUpSetup({
    required this.age,
    required this.onLanguage,
    required this.onAge,
  });

  final AgeMode? age;
  final ValueChanged<String> onLanguage;
  final ValueChanged<AgeMode> onAge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(l10n.setupTitle),
        ChoiceHeading(l10n.setupLanguage),
        LanguageChoice(
          selected: Localizations.localeOf(context).languageCode,
          onSelected: onLanguage,
        ),
        ChoiceHeading(l10n.setupAge),
        AgeChoice(selected: age, onSelected: onAge),
        const SizedBox(height: 8),
        Text(
          l10n.setupText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: ForestPalette.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 28,
        height: 1.15,
        fontWeight: FontWeight.w800,
        color: ForestPalette.ink,
      ),
    ),
  );
}

class _MainButton extends StatelessWidget {
  const _MainButton({required this.text, required this.onPressed});

  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 460),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(TapTargets.toddler),
        ),
        onPressed: onPressed,
        child: Text(text, textAlign: TextAlign.center),
      ),
    ),
  );
}
