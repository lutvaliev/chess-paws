import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The privacy policy for parents, short (docs/PRIVACY_POLICY_DRAFT.md).
/// Opened from the data screen, so it stands behind the parental gate.
/// Holds no links: the contact address is plain text.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({
    this.developerName = kDeveloperName,
    this.contactEmail = kContactEmail,
    this.effectiveDate = kPrivacyEffectiveDate,
    super.key,
  });

  // The contact section is left out unless all three are set.
  final String developerName;
  final String contactEmail;
  final String effectiveDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = [
      (l10n.privacyStoredTitle, l10n.privacyStoredText),
      (l10n.privacySentTitle, l10n.privacySentText),
      (l10n.privacyPermissionsTitle, l10n.privacyPermissionsText),
      (l10n.privacyVoiceTitle, l10n.privacyVoiceText),
      (l10n.privacyBackupTitle, l10n.privacyBackupText),
      (
        l10n.privacyDeleteTitle,
        l10n.privacyDeleteText(l10n.zoneData, l10n.dataDelete),
      ),
      (l10n.privacyChildrenTitle, l10n.privacyChildrenText),
      (l10n.privacyChangesTitle, l10n.privacyChangesText),
      if (developerName.isNotEmpty &&
          contactEmail.isNotEmpty &&
          effectiveDate.isNotEmpty)
        (
          l10n.privacyContactTitle,
          l10n.privacyContactText(developerName, contactEmail, effectiveDate),
        ),
    ];
    return ZoneScaffold(
      title: l10n.privacyTitle,
      child: Column(
        key: const ValueKey('privacy-page'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.privacyIntro, style: zoneText),
          for (final (title, text) in sections)
            _Section(title: title, text: text),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: zoneTitle),
        ),
        const SizedBox(height: 6),
        Text(text, style: zoneText),
      ],
    ),
  );
}
