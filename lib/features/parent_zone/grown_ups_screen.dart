import 'dart:async';

import 'package:chess_paws/core/routing/app_restart.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/erase_all.dart';
import 'package:chess_paws/features/parent_zone/gate_challenge.dart';
import 'package:chess_paws/features/parent_zone/parent_area.dart';
import 'package:chess_paws/features/parent_zone/parental_gate.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The parent area behind the parental gate (D-024, D-027): the child's
/// profile, progress, time, the daily limit, settings and "Delete all data".
/// Leaving the screen or the app closes the gate again.
class GrownUpsScreen extends ConsumerStatefulWidget {
  const GrownUpsScreen({this.challenge, super.key});

  /// Fixed gate question for tests.
  final GateChallenge? challenge;

  @override
  ConsumerState<GrownUpsScreen> createState() => _GrownUpsScreenState();
}

class _GrownUpsScreenState extends ConsumerState<GrownUpsScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final AppLifecycleListener _lifecycle;
  var _open = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_open) setState(() => _open = false);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _leave() {
    _voice.stop();
    context.go(AppRoutes.map);
  }

  /// "Delete all data" (D-027): nothing is left to restore, and the app
  /// starts over with the first launch.
  /// `false` if the database refused; nothing changed then.
  Future<bool> _deleteAll() async {
    _voice.stop();
    final restart = ref.read(appRestartProvider);
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).parentDeleteFailed;
    try {
      await ref.read(eraseAllDataProvider)();
    } on Object catch (e) {
      // Only the type: database errors can quote stored values (D-026).
      debugPrint('Delete all data failed: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
      return false;
    }
    if (restart != null) {
      await restart();
    } else if (mounted) {
      context.go(AppRoutes.welcome);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _voice.stop();
      },
      child: Scaffold(
        backgroundColor: ForestPalette.cream,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(TapTargets.toddler),
                      ),
                      iconSize: 36,
                      tooltip: l10n.lessonBackToMap,
                      onPressed: _leave,
                      icon: const Icon(Icons.home_rounded),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.grownUpsTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: ForestPalette.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: TapTargets.toddler),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _open
                          ? ParentArea(onDeleteAll: _deleteAll)
                          : ParentalGate(
                              challenge: widget.challenge,
                              onPassed: () {
                                _voice.stop();
                                ref.read(currentDayProvider.notifier).refresh();
                                setState(() => _open = true);
                              },
                            ),
                    ),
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
