import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// "This could not be loaded" with a button to try again.
class ZoneLoadError extends StatelessWidget {
  const ZoneLoadError({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        const SizedBox(height: 24),
        const UhuView(size: 96),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.zoneLoadError,
            textAlign: TextAlign.center,
            style: zoneText,
          ),
        ),
        const SizedBox(height: 20),
        WideButton(
          key: const ValueKey('zone-retry'),
          text: l10n.retryButtonLabel,
          icon: const Icon(Icons.refresh_rounded, size: 28),
          fullTextScale: true,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
