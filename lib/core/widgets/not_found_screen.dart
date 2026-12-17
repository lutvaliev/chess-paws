import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Shown for unknown routes. Always offers a big way back home.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({required this.onHome, super.key});

  /// Navigates to the home screen; supplied by the router.
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.pageNotFound,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton.filled(
                iconSize: 40,
                tooltip: l10n.homeButtonLabel,
                onPressed: onHome,
                icon: const Icon(Icons.home_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
