import 'package:chess_paws/app/app_cover.dart';
import 'package:chess_paws/app/bedtime_watch.dart';
import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/theme/status_bar.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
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
      // The current screen survives the system ending the process (see
      // routerRestorationScopeId); a restart inside the app starts fresh.
      restorationScopeId: appRestorationScopeId,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(appLocaleProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeListResolutionCallback: (preferred, _) =>
          resolveAppLocale(preferred),
      // Uhu speaks the app's language (never another one, D-017).
      builder: (context, child) => AppCover(
        child: AnnotatedRegion(
          // Dark signs on the light screens; bedtime sets its own.
          value: StatusBar.onLight,
          child: VoiceLanguageSync(
            // Screen time is measured everywhere except in ScreenTimeExempt.
            child: ScreenTimeHost(
              // The child's costume is worn on every board (D-026).
              child: BedtimeWatch(
                child: Consumer(
                  builder: (context, ref, child) => CostumeScope(
                    costumeId: ref.watch(wornCostumeProvider)?.id,
                    child: child!,
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
