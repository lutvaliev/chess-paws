import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root widget: theme, localization and routing.
class ChessPawsApp extends ConsumerWidget {
  const ChessPawsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(appLocaleProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeListResolutionCallback: (preferred, _) =>
          resolveAppLocale(preferred),
      // Uhu speaks the app's language (never another one, D-017).
      builder: (context, child) => VoiceLanguageSync(
        // The child's costume is worn on every board (D-026).
        child: Consumer(
          builder: (context, ref, child) => CostumeScope(
            costumeId: ref.watch(wornCostumeProvider)?.id,
            child: child!,
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
