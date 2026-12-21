import 'dart:async';

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/features/parent_zone/data_deletion.dart';
import 'package:chess_paws/features/parent_zone/privacy_screen.dart';
import 'package:chess_paws/features/parent_zone/widgets/delete_dialog.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_row_card.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `/grown-ups/data` (docs/ux/parent_zone.md §8).
class DataScreen extends ConsumerStatefulWidget {
  const DataScreen({super.key});

  @override
  ConsumerState<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends ConsumerState<DataScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showMissedFailure());
  }

  /// A deletion that failed while the app was hidden is told now.
  void _showMissedFailure() {
    if (!mounted) return;
    if (ref.read(dataDeletionProvider.notifier).takeMissedFailure()) {
      unawaited(showDeleteDialog(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Also alive as long as the screen, so the dialog can come and go.
    ref.listen(dataDeletionProvider, (_, _) => _showMissedFailure());
    return ZoneScaffold(
      title: l10n.zoneData,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.dataAbout, style: zoneText),
          const SizedBox(height: 20),
          ZoneRowCard(
            key: const ValueKey('data-privacy'),
            icon: const Icon(Icons.privacy_tip_rounded),
            title: l10n.dataPrivacy,
            // The zone's own navigator: a closed gate removes the page.
            onTap: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ZoneRowCard(
            key: const ValueKey('data-licenses'),
            icon: const Icon(Icons.description_rounded),
            title: l10n.dataLicenses,
            // The zone's own navigator: a closed gate removes the page.
            onTap: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const _Licenses()),
              ),
            ),
          ),
          const SizedBox(height: 24),
          WideButton(
            key: const ValueKey('data-delete'),
            text: l10n.dataDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 26),
            style: WideButtonStyle.danger,
            fullTextScale: true,
            onPressed: () {
              ref.read(dataDeletionProvider.notifier).begin();
              unawaited(showDeleteDialog(context));
            },
          ),
        ],
      ),
    );
  }
}

/// Flutter's license page in the app's colors. Its texts hold no links.
class _Licenses extends StatelessWidget {
  const _Licenses();

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      cardColor: ForestPalette.cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: ForestPalette.cream,
        foregroundColor: ForestPalette.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
    ),
    child: LicensePage(applicationName: AppLocalizations.of(context).appTitle),
  );
}
