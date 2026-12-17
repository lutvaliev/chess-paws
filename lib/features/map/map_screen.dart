import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/widgets/uhu_placeholder.dart';
import 'package:chess_paws/features/map/playground_entry_button.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Forest map, the app's home. Stage 0 placeholder: Uhu greets the child.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Placeholder for Uhu's Rive animation (later stage).
                      const UhuPlaceholder(),
                      const SizedBox(height: 24),
                      Text(
                        l10n.uhuGreeting,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.forestGrowingPlaceholder,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (kShowPlayground)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: PlaygroundEntryButton(),
              ),
          ],
        ),
      ),
    );
  }
}
