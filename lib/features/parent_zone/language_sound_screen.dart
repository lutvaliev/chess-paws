import 'dart:async';

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/features/parent_zone/zone_visit.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/grown-ups/settings` (docs/ux/parent_zone.md §6).
class LanguageSoundScreen extends ConsumerStatefulWidget {
  const LanguageSoundScreen({super.key});

  static const sampleKey = 'uhu.common.praise.5';

  @override
  ConsumerState<LanguageSoundScreen> createState() =>
      _LanguageSoundScreenState();
}

class _LanguageSoundScreenState extends ConsumerState<LanguageSoundScreen>
    with SavesAtOnce {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  var _voiceMissing = false;
  var _sample = 0;

  @override
  void deactivate() {
    _sample++;
    super.deactivate();
  }

  Future<void> _chooseLanguage(String code) async {
    ZoneVisit.of(context).useAppLanguage();
    final saved = await save(
      () => ref
          .read(settingsRepositoryProvider)
          .setLanguage(kDefaultProfileId, code),
    );
    if (!saved || !mounted || ref.read(voiceMutedProvider)) return;
    final sample = ++_sample;
    // The voice follows the app's language, which changes within a few
    // frames.
    for (var i = 0; i < 10 && ref.read(voiceLanguageProvider) != code; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || sample != _sample) return;
    }
    await _sayIn(sample);
  }

  Future<void> _sayIn(int sample) async {
    setState(() => _voiceMissing = false);
    final outcome = await _voice.say(
      const [LanguageSoundScreen.sampleKey],
      remember: false,
    );
    if (!mounted || sample != _sample) return;
    if (outcome == VoiceOutcome.unavailable) {
      setState(() => _voiceMissing = true);
    }
  }

  Future<void> _switchSounds(bool on) async {
    showSaved(
      saved: await ref.read(soundsEnabledProvider.notifier).set(enabled: on),
    );
    if (!mounted || !on || !ref.read(soundsEnabledProvider)) return;
    ref.read(sfxServiceProvider).play(Sfx.lessonFound);
    ref.read(hapticsServiceProvider).play(Haptic.light);
  }

  Future<void> _switchVoice(bool on) async {
    _tapFeedback();
    showSaved(
      saved: await ref.read(voiceEnabledProvider.notifier).set(enabled: on),
    );
    if (!mounted || !on || ref.read(voiceMutedProvider)) return;
    await _sayIn(++_sample);
  }

  Future<void> _switchCoordinates(bool on) async {
    _tapFeedback();
    await save(
      () => ref
          .read(settingsRepositoryProvider)
          .setCoordinates(kDefaultProfileId, enabled: on),
    );
  }

  void _tapFeedback() {
    ref.read(sfxServiceProvider).play(Sfx.uiTap);
    ref.read(hapticsServiceProvider).play(Haptic.light);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toddler =
        ref.watch(currentSettingsProvider.select((s) => s.ageMode)) ==
        AgeMode.toddler;
    return ZoneScaffold(
      title: l10n.zoneSettings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SaveError(visible: saveFailed),
          ChoiceHeading(l10n.setupLanguage),
          LanguageChoice(
            selected: ZoneVisit.of(context).appLanguage,
            onSelected: (code) => unawaited(_chooseLanguage(code)),
          ),
          if (_voiceMissing)
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.settingsVoiceMissing,
                key: const ValueKey('voice-missing'),
                style: zoneText,
              ),
            ),
          ChoiceHeading(l10n.settingsSound),
          _SwitchCard(
            children: [
              _SwitchRow(
                key: const ValueKey('switch-sounds'),
                title: l10n.settingsSounds,
                help: l10n.settingsSoundsHelp,
                value: ref.watch(soundsEnabledProvider),
                onChanged: _switchSounds,
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: ForestPalette.cardEdge,
              ),
              _SwitchRow(
                key: const ValueKey('switch-voice'),
                title: l10n.settingsVoice,
                help: toddler
                    ? l10n.settingsVoiceToddler
                    : l10n.settingsVoiceHelp,
                value: toddler || ref.watch(voiceEnabledProvider),
                onChanged: toddler ? null : _switchVoice,
              ),
            ],
          ),
          // 3–5 boards never have letters (docs/ux/board.md §3).
          if (!toddler) ...[
            ChoiceHeading(l10n.settingsBoard),
            _SwitchCard(
              children: [
                _SwitchRow(
                  key: const ValueKey('switch-coordinates'),
                  title: l10n.settingsCoordinates,
                  help: l10n.settingsCoordinatesHelp,
                  value: ref.watch(
                    currentSettingsProvider.select((s) => s.coordinates),
                  ),
                  onChanged: _switchCoordinates,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The bubble around a group of switches.
class _SwitchCard extends StatelessWidget {
  const _SwitchCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: ForestPalette.bubble,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: ForestPalette.cardEdge, width: 1.5),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

/// One setting; the whole row is the switch. Without [onChanged] it is
/// always on and says so in words.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.help,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String help;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: zoneTitle),
        Text(help, style: zoneSmallText),
      ],
    );
    final control = onChanged == null
        ? const _AlwaysOn()
        : ExcludeFocus(
            child: IgnorePointer(child: _Switch(value: value)),
          );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: LayoutBuilder(
          builder: (context, c) {
            // "Always on" is longer than a switch and may need its own line.
            final below = onChanged == null
                ? _AlwaysOn.widthIn(context) > c.maxWidth * 0.4
                : MediaQuery.textScalerOf(context).scale(1) > 1.5;
            return below
                ? Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [words, const SizedBox(height: 8), control],
                    ),
                  )
                : Row(
                    children: [
                      Expanded(child: words),
                      const SizedBox(width: 12),
                      control,
                    ],
                  );
          },
        ),
      ),
    );
    if (onChanged == null) return MergeSemantics(child: row);
    void tap() => onChanged(!value);
    return Semantics(
      toggled: value,
      // Without it VoiceOver calls the switch dimmed.
      enabled: true,
      label: '$title. $help',
      excludeSemantics: true,
      onTap: tap,
      child: InkWell(onTap: tap, child: row),
    );
  }
}

/// A check mark and "Always on" on one line.
class _AlwaysOn extends StatelessWidget {
  const _AlwaysOn();

  static final TextStyle _style = zoneSmallText.copyWith(
    color: ForestPalette.ink,
  );
  static const double _icon = 22;
  static const double _gap = 4;

  static double widthIn(BuildContext context) =>
      _icon +
      _gap +
      1 +
      longestWordWidth(
        context,
        AppLocalizations.of(context).settingsAlwaysOn.replaceAll(' ', '\u00A0'),
        _style,
      );

  @override
  Widget build(BuildContext context) {
    final words = Text(
      AppLocalizations.of(context).settingsAlwaysOn,
      textAlign: TextAlign.center,
      style: _style,
    );
    const icon = Icon(
      Icons.check_rounded,
      size: _icon,
      color: ForestPalette.playGreen,
    );
    return LayoutBuilder(
      builder: (context, c) => widthIn(context) <= c.maxWidth
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(width: _gap),
                words,
              ],
            )
          : Column(mainAxisSize: MainAxisSize.min, children: [icon, words]),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) => Switch(
    value: value,
    onChanged: (_) {},
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? ForestPalette.playGreen
          : ForestPalette.bubble,
    ),
    trackOutlineColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? ForestPalette.playGreen
          : ForestPalette.inkSoft,
    ),
    trackOutlineWidth: const WidgetStatePropertyAll(2),
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? ForestPalette.bubble
          : ForestPalette.inkSoft,
    ),
    thumbIcon: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const Icon(Icons.check_rounded, color: ForestPalette.playGreen)
          : null,
    ),
  );
}
