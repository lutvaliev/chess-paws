import 'dart:async';

import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/profile_repository.dart';
import 'package:chess_paws/data/progress/progress_report.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:chess_paws/features/parent_zone/parent_providers.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Minutes a grown-up adds with one tap when today's time is up.
const int kExtendMinutes = 15;

/// Saves without waiting. Database errors can quote stored values such as
/// the child's name, so only their type is printed (D-026).
void _save(Future<void> write) => unawaited(
  write.catchError((Object e) {
    debugPrint('Parent area: saving failed: ${e.runtimeType}');
  }),
);

/// Everything behind the parental gate (PROJECT_BRIEF §3.6, §3.7; D-027):
/// the child, progress, time, the daily limit, settings and "Delete all
/// data". Grown-ups read here, so text is fine in both age modes.
class ParentArea extends ConsumerWidget {
  const ParentArea({required this.onDeleteAll, super.key});

  /// Runs after the grown-up confirmed "Delete all data"; `false` if
  /// nothing was deleted.
  final Future<bool> Function() onDeleteAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(storedSettingsProvider).value ?? StoredSettings.defaults;
    final repo = ref.read(settingsRepositoryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: l10n.parentChildSection,
          children: [
            const _NameField(),
            ChoiceHeading(l10n.parentAge),
            const _AgeChoice(),
            ChoiceHeading(l10n.grownUpsAnimal),
            AnimalChoice(
              selected: settings.animal,
              showNames: true,
              onSelected: (animal) =>
                  _save(repo.setAnimal(kDefaultProfileId, animal)),
            ),
          ],
        ),
        _Section(
          title: l10n.parentProgressSection,
          children: const [_ProgressView()],
        ),
        _Section(
          title: l10n.parentTimeSection,
          children: const [_TimeView()],
        ),
        _Section(
          title: l10n.parentLimitSection,
          children: [_LimitView(limit: settings.dailyLimitMinutes)],
        ),
        _Section(
          title: l10n.parentSettingsSection,
          children: [
            ChoiceHeading(l10n.setupLanguage),
            LanguageChoice(
              selected: Localizations.localeOf(context).languageCode,
              onSelected: (code) =>
                  _save(repo.setLanguage(kDefaultProfileId, code)),
            ),
            ChoiceHeading(l10n.parentAgeMode),
            AgeChoice(
              selected: settings.ageMode,
              onSelected: (mode) =>
                  _save(repo.setAgeMode(kDefaultProfileId, mode)),
            ),
            const SizedBox(height: 8),
            _Toggle(
              id: 'sounds',
              label: l10n.parentSounds,
              value: settings.sounds,
              onChanged: ({required enabled}) =>
                  repo.setSounds(kDefaultProfileId, enabled: enabled),
            ),
            _Toggle(
              id: 'music',
              label: l10n.parentMusic,
              value: settings.music,
              onChanged: ({required enabled}) =>
                  repo.setMusic(kDefaultProfileId, enabled: enabled),
            ),
            _Toggle(
              id: 'voice',
              label: l10n.parentVoice,
              value: settings.voice,
              onChanged: ({required enabled}) {
                if (!enabled) ref.read(voiceServiceProvider).stop();
                return repo.setVoice(kDefaultProfileId, enabled: enabled);
              },
            ),
          ],
        ),
        _Section(
          title: l10n.parentDataSection,
          children: [_DeleteAll(onConfirmed: onDeleteAll)],
        ),
      ],
    );
  }
}

/// A card with a heading.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ForestPalette.cardEdge, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: ForestPalette.ink,
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    ),
  );
}

const _bodyStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: ForestPalette.ink,
);

const _hintStyle = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w600,
  color: ForestPalette.inkSoft,
);

/// The child's name; saved as it is typed, never sent anywhere.
class _NameField extends ConsumerStatefulWidget {
  const _NameField();

  @override
  ConsumerState<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends ConsumerState<_NameField> {
  final _controller = TextEditingController();
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final profile = await ref
        .read(profileRepositoryProvider)
        .load(kDefaultProfileId);
    if (!mounted || _loaded) return;
    _loaded = true;
    _controller.text = profile.name ?? '';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        key: const ValueKey('parent-name'),
        controller: _controller,
        textCapitalization: TextCapitalization.words,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        // Keeps password managers and autofill services from offering to
        // save the name.
        autofillHints: null,
        inputFormatters: [
          LengthLimitingTextInputFormatter(ChildProfile.maxNameLength),
        ],
        style: _bodyStyle,
        decoration: InputDecoration(
          labelText: l10n.parentName,
          helperText: l10n.parentNameHint,
          helperMaxLines: 2,
          filled: true,
          fillColor: ForestPalette.cream,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onChanged: (text) {
          _loaded = true;
          _save(
            ref
                .read(profileRepositoryProvider)
                .setName(kDefaultProfileId, text),
          );
        },
      ),
    );
  }
}

/// Age in years. Picking one also picks the matching age mode, which can
/// still be changed below; tapping the picked age again removes it.
class _AgeChoice extends ConsumerWidget {
  const _AgeChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final age = ref.watch(childProfileProvider).value?.age;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var a = ChildProfile.minAge; a <= ChildProfile.maxAge; a++)
          SizedBox.square(
            dimension: 56,
            child: ChoiceCard(
              key: ValueKey('age-years-$a'),
              selected: age == a,
              label: l10n.parentAgeYears(a),
              padding: EdgeInsets.zero,
              onTap: () {
                final repo = ref.read(profileRepositoryProvider);
                _save(
                  age == a
                      ? repo.setAge(kDefaultProfileId, null)
                      : repo.setAgeAndMode(kDefaultProfileId, a),
                );
              },
              child: Text(
                '$a',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: ForestPalette.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProgressView extends ConsumerWidget {
  const _ProgressView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = ref.watch(progressReportProvider).value;
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    if (report == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    String title(TopicProgress t) => lines?.text(t.titleVoiceKey, lang) ?? t.id;
    Widget row(TopicProgress t) => Padding(
      key: ValueKey('parent-topic-${t.id}'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(title(t), style: _bodyStyle)),
          Text(l10n.parentTopicCount(t.done, t.total), style: _hintStyle),
        ],
      ),
    );
    final weak = report.weakTopics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.parentLessonsDone(report.lessonsDone, report.lessonsTotal),
          key: const ValueKey('parent-lessons-done'),
          style: _bodyStyle.copyWith(fontWeight: FontWeight.w800),
        ),
        for (final c in report.chapters) row(c),
        const SizedBox(height: 8),
        Text(
          l10n.parentLevelsDone(report.levelsDone, report.levelsTotal),
          key: const ValueKey('parent-levels-done'),
          style: _bodyStyle.copyWith(fontWeight: FontWeight.w800),
        ),
        for (final g in report.games) row(g),
        ChoiceHeading(l10n.parentWeakTitle),
        if (weak.isEmpty)
          Text(
            l10n.parentWeakNone,
            key: const ValueKey('parent-weak-none'),
            style: _bodyStyle,
          )
        else ...[
          Text(l10n.parentWeakHint, style: _hintStyle),
          const SizedBox(height: 4),
          for (final t in weak)
            Padding(
              key: ValueKey('parent-weak-${t.id}'),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    size: 18,
                    color: ForestPalette.leafDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title(t), style: _bodyStyle)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// Today, the last seven days as bars, and their total.
class _TimeView extends ConsumerWidget {
  const _TimeView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final days = ref.watch(recentUsageProvider).value ?? const <DayUsage>[];
    final material = MaterialLocalizations.of(context);
    int minutes(DayUsage d) => d.seconds ~/ 60;
    final total = days.fold(0, (sum, d) => sum + d.seconds) ~/ 60;
    final most = days.fold(1, (m, d) => d.seconds > m ? d.seconds : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.parentTimeToday(days.isEmpty ? 0 : minutes(days.last)),
          key: const ValueKey('parent-time-today'),
          style: _bodyStyle.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          l10n.parentTimeWeek(total),
          key: const ValueKey('parent-time-week'),
          style: _bodyStyle,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in days)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final date = DateTime.parse(d.day);
                    final label = material.narrowWeekdays[date.weekday % 7];
                    return Semantics(
                      label: l10n.parentTimeDay(
                        material.formatShortMonthDay(date),
                        minutes(d),
                      ),
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 64,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 18,
                                height: 4 + 60 * d.seconds / most,
                                decoration: BoxDecoration(
                                  color: ForestPalette.leafLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: _hintStyle.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// No limit or 15/30/45/60 minutes, and a way to give a little more today.
class _LimitView extends ConsumerWidget {
  const _LimitView({required this.limit});

  final int? limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(settingsRepositoryProvider);
    final today = ref.watch(todayUsageProvider).value;
    final usedUp =
        today != null && evaluateBedtime(limitMinutes: limit, today: today).due;
    Widget choice(int? minutes) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: ChoiceCard(
        key: ValueKey('limit-${minutes ?? 'off'}'),
        selected: limit == minutes,
        label: minutes == null
            ? l10n.parentLimitOff
            : l10n.parentLimitMinutes(minutes),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => _save(repo.setDailyLimit(kDefaultProfileId, minutes)),
        child: Text(
          minutes == null
              ? l10n.parentLimitOff
              : l10n.parentLimitMinutes(minutes),
          style: _bodyStyle.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(l10n.parentLimitHint, style: _hintStyle),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            choice(null),
            for (final m in dailyLimitChoices) choice(m),
          ],
        ),
        if (usedUp) ...[
          const SizedBox(height: 12),
          Text(
            l10n.parentLimitReached,
            key: const ValueKey('parent-limit-reached'),
            style: _bodyStyle,
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            key: const ValueKey('parent-limit-extend'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => _save(
              ref
                  .read(usageRepositoryProvider)
                  .addExtraMinutes(
                    kDefaultProfileId,
                    ref.read(currentDayProvider),
                    kExtendMinutes,
                  ),
            ),
            child: Text(l10n.parentLimitExtend(kExtendMinutes)),
          ),
        ],
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.id,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String id;
  final String label;
  final bool value;
  final Future<void> Function({required bool enabled}) onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    key: ValueKey('toggle-$id'),
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: _bodyStyle),
    value: value,
    activeThumbColor: ForestPalette.playGreen,
    onChanged: (v) => _save(onChanged(enabled: v)),
  );
}

/// "Delete all data" with a confirmation.
class _DeleteAll extends StatefulWidget {
  const _DeleteAll({required this.onConfirmed});

  final Future<bool> Function() onConfirmed;

  @override
  State<_DeleteAll> createState() => _DeleteAllState();
}

class _DeleteAllState extends State<_DeleteAll> {
  var _busy = false;

  Future<void> _ask() async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.parentDeleteTitle),
        content: Text(l10n.parentDeleteText),
        actions: [
          TextButton(
            key: const ValueKey('parent-delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.parentDeleteCancel),
          ),
          TextButton(
            key: const ValueKey('parent-delete-confirm'),
            style: TextButton.styleFrom(foregroundColor: _danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.parentDeleteConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _busy = true);
    final deleted = await widget.onConfirmed();
    if (!deleted && mounted) setState(() => _busy = false);
  }

  static const _danger = Color(0xFFA33B2B);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(l10n.parentDeleteHint, style: _hintStyle),
        const SizedBox(height: 12),
        OutlinedButton(
          key: const ValueKey('parent-delete'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _danger,
            side: const BorderSide(color: _danger, width: 2),
            minimumSize: const Size(0, 48),
          ),
          onPressed: _busy ? null : _ask,
          child: Text(l10n.parentDeleteButton),
        ),
      ],
    );
  }
}
