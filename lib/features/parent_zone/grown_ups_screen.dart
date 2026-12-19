import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/parent_zone/data_deletion.dart';
import 'package:chess_paws/features/parent_zone/gate_challenge.dart';
import 'package:chess_paws/features/parent_zone/parental_gate.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/features/parent_zone/zone_visit.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The parent zone behind the parental gate (docs/ux/parent_zone.md §2).
/// It stands around the navigator of the zone, so a closed gate hides every
/// sub-screen, dialog and the license page at once, without a transition.
/// Leaving the zone or the app closes the gate.
class GrownUpsScreen extends ConsumerStatefulWidget {
  const GrownUpsScreen({
    required this.location,
    required this.child,
    this.challenge,
    super.key,
  });

  /// Path of the zone screen in [child].
  final String location;

  /// The navigator with the zone's screens.
  final Widget child;

  /// Fixed gate question for tests.
  final GateChallenge? challenge;

  @override
  ConsumerState<GrownUpsScreen> createState() => _GrownUpsScreenState();
}

class _GrownUpsScreenState extends ConsumerState<GrownUpsScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final AppLifecycleListener _lifecycle;
  var _open = false;

  /// The bedtime screen is where the zone was opened from.
  late final bool _fromBedtime;

  /// Picked at the gate, for this visit; `null` = the app's language.
  String? _language;

  @override
  void initState() {
    super.initState();
    _fromBedtime = ref.read(screenTimeProvider).limitReached;
    _lifecycle = AppLifecycleListener(onHide: _hidden);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The map below was paused, and the day may have changed.
      ref.invalidate(lessonProgressProvider);
      ref.read(screenTimeProvider.notifier).refresh();
      _backToHome();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _hidden() {
    // The deletion goes on; its dialog does not come back.
    ref.read(dataDeletionProvider.notifier).unwatch();
    if (!_open) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _open = false);
    _backToHome();
  }

  /// Behind a closed gate there is always the zone home.
  void _backToHome() {
    if (!_open && widget.location != AppRoutes.grownUps) {
      context.go(AppRoutes.grownUps);
    }
  }

  void _leave() {
    _voice.stop();
    // Nothing is counted here, so a new day has not been noticed yet.
    ref.read(screenTimeProvider.notifier).refresh();
    final reached = ref.read(screenTimeProvider).limitReached;
    context.go(
      !reached
          ? AppRoutes.map
          : AppRoutes.bedtimeAfter(
              _fromBedtime ? BedtimeEntry.quiet : BedtimeEntry.usual,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLanguage = Localizations.localeOf(context).languageCode;
    final language = _language;
    final reached = ref.watch(screenTimeProvider.select((s) => s.limitReached));
    return PopScope(
      canPop: !reached,
      onPopInvokedWithResult: (didPop, _) => didPop ? _voice.stop() : _leave(),
      child: Localizations.override(
        context: context,
        locale: language == null ? null : Locale(language),
        child: ZoneVisit(
          appLanguage: appLanguage,
          useAppLanguage: () => setState(() => _language = null),
          leave: _leave,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: !_open,
                child: ExcludeFocus(excluding: !_open, child: widget.child),
              ),
              if (!_open)
                Builder(
                  builder: (context) => ZoneScaffold(
                    title: AppLocalizations.of(context).grownUpsTitle,
                    onHome: _leave,
                    centered: true,
                    child: ParentalGate(
                      challenge: widget.challenge,
                      language: language ?? appLanguage,
                      onLanguage: (code) => setState(() => _language = code),
                      onPassed: () {
                        _voice.stop();
                        setState(() => _open = true);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
