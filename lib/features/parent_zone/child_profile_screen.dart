import 'dart:async';

import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/parent_zone/widgets/nickname_field.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/grown-ups/profile` (docs/ux/parent_zone.md §5).
class ChildProfileScreen extends ConsumerStatefulWidget {
  const ChildProfileScreen({super.key});

  @override
  ConsumerState<ChildProfileScreen> createState() => _ChildProfileScreenState();
}

class _ChildProfileScreenState extends ConsumerState<ChildProfileScreen>
    with SavesAtOnce {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stored = ref.watch(storedSettingsProvider);
    final settings = ref.watch(currentSettingsProvider);
    final repository = ref.read(settingsRepositoryProvider);
    // The field takes over the stored nickname once.
    if (stored.isLoading && !stored.hasValue) {
      return ZoneScaffold(
        title: l10n.zoneProfile,
        child: const WaitingUhu(emptyAtFirst: true),
      );
    }
    return ZoneScaffold(
      title: l10n.zoneProfile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SaveError(visible: saveFailed),
          NicknameField(
            initial: settings.nickname,
            mode: settings.ageMode,
            onSaved: (saved) => showSaved(saved: saved),
          ),
          ChoiceHeading(l10n.grownUpsAnimal),
          AnimalChoice(
            selected: settings.animal,
            showNames: true,
            onSelected: (animal) => unawaited(
              save(() => repository.setAnimal(kDefaultProfileId, animal)),
            ),
          ),
          ChoiceHeading(l10n.setupAge),
          AgeChoice(
            selected: settings.ageMode,
            onSelected: (mode) => unawaited(
              save(() => repository.setAgeMode(kDefaultProfileId, mode)),
            ),
          ),
          Text(l10n.profileAgeHelp, style: zoneSmallText),
        ],
      ),
    );
  }
}
