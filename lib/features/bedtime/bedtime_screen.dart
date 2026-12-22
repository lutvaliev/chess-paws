import 'dart:async';

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/theme/status_bar.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/bedtime/bedtime_scene.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/bedtime`: the forest rests (docs/ux/parent_zone.md §9). The kind end of
/// the day's play; no numbers, no reasons, nothing to press but the ear and
/// the grown-ups' door. System back leaves the app.
class BedtimeScreen extends ConsumerStatefulWidget {
  const BedtimeScreen({required this.entry, super.key});

  static const sleepyKey = 'uhu.bedtime.sleepy';
  static const playedKey = 'uhu.bedtime.played';
  static const gameWaitsKey = 'uhu.bedtime.game_waits';

  /// With a screen reader, Uhu lets it finish the heading first.
  static const screenReaderPause = Duration(milliseconds: 1500);

  final BedtimeEntry entry;

  @override
  ConsumerState<BedtimeScreen> createState() => _BedtimeScreenState();
}

class _BedtimeScreenState extends ConsumerState<BedtimeScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final ScreenTime _screenTime = ref.read(screenTimeProvider.notifier);
  late final AppLifecycleListener _lifecycle;
  late String _line = switch (widget.entry) {
    BedtimeEntry.played => BedtimeScreen.playedKey,
    BedtimeEntry.gameWaits => BedtimeScreen.gameWaitsKey,
    BedtimeEntry.usual || BedtimeEntry.quiet => BedtimeScreen.sleepyKey,
  };

  /// Until the line of this opening has ended.
  late var _awake = widget.entry != BedtimeEntry.quiet;
  var _said = 0;
  Timer? _later;
  var _wasHidden = false;

  /// The map or the gate opens; further taps do nothing.
  var _left = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _wasHidden = true;
        _later?.cancel();
        _said++;
      },
      onResume: _returned,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.entry == BedtimeEntry.quiet) return;
      _open();
    });
  }

  @override
  void dispose() {
    _later?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _open() {
    ref.read(sfxServiceProvider).play(Sfx.mapSleeping);
    if (MediaQuery.accessibleNavigationOf(context)) {
      _voice.stop();
      _later = Timer(BedtimeScreen.screenReaderPause, _say);
    } else {
      _say();
    }
  }

  void _say() {
    if (!mounted || _left) return;
    final said = ++_said;
    setState(() => _awake = true);
    unawaited(
      _voice.say([_line]).then((_) {
        if (mounted && said == _said) setState(() => _awake = false);
      }),
    );
  }

  void _returned() {
    if (!_wasHidden) return;
    _wasHidden = false;
    if (_endIfOver() || _left) return;
    // Under the gate the gate speaks.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _line = BedtimeScreen.sleepyKey;
    _say();
  }

  /// A new day has begun: the map opens. Returns whether it does.
  bool _endIfOver() {
    if (_left) return true;
    _screenTime.refresh();
    if (ref.read(screenTimeProvider).limitReached) return false;
    _left = true;
    _later?.cancel();
    _voice.stop();
    context.go(AppRoutes.map);
    return true;
  }

  void _repeat() {
    if (_endIfOver()) return;
    _later?.cancel();
    ref.read(sfxServiceProvider).play(Sfx.uiTap);
    ref.read(hapticsServiceProvider).play(Haptic.light);
    _say();
  }

  void _grownUps() {
    if (_endIfOver()) return;
    _left = true;
    _later?.cancel();
    _voice.stop();
    ref.read(sfxServiceProvider).play(Sfx.uiTap);
    ref.read(hapticsServiceProvider).play(Haptic.light);
    context.go(AppRoutes.grownUps);
  }

  /// Nothing to play with, but every touch is answered, always the same way.
  void _touchedScene() {
    if (_endIfOver()) return;
    ref.read(sfxServiceProvider).play(Sfx.mapSleeping);
    ref.read(hapticsServiceProvider).play(Haptic.selection);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(currentSettingsProvider);
    final mode = settings.ageMode;
    final toddler = mode == AgeMode.toddler;
    final nickname = settings.nickname;
    return AnnotatedRegion(
      value: StatusBar.onDark,
      child: Scaffold(
        backgroundColor: ForestPalette.duskSky,
        body: Semantics(
          explicitChildNodes: true,
          child: Stack(
            children: [
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Semantics(
                        sortKey: const OrdinalSortKey(1),
                        explicitChildNodes: true,
                        child: BoardTopBar(
                          ageMode: mode,
                          showHome: false,
                          onHome: () {},
                          onRepeat: _repeat,
                          center: Center(
                            child: _GrownUpsButton(
                              size: mode.minTapTarget,
                              onPressed: _grownUps,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        // Has a key too: a node without one between the bar
                        // and the heading would keep them from being sorted.
                        child: Semantics(
                          sortKey: const OrdinalSortKey(2),
                          container: true,
                          explicitChildNodes: true,
                          child: BedtimeScene(
                            mode: mode,
                            animal: settings.animal ?? ForestAnimal.bunny,
                            awake: _awake,
                            title: toddler ? null : l10n.bedtimeTitle,
                            text: toddler
                                ? null
                                : nickname == null
                                ? l10n.bedtimeSeeYou
                                : l10n.bedtimeSeeYouName(nickname),
                            onUhu: _repeat,
                            onTouch: _touchedScene,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The picture in words, read first. It lets touches through by
              // itself; an IgnorePointer would also block its tap action.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 160,
                child: Semantics(
                  sortKey: const OrdinalSortKey(0),
                  header: true,
                  label: l10n.bedtimeSemantics,
                  onTap: _endIfOver,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same door as on the map.
class _GrownUpsButton extends StatelessWidget {
  const _GrownUpsButton({required this.size, required this.onPressed});

  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    key: const ValueKey('bedtime-grown-ups'),
    style: IconButton.styleFrom(
      minimumSize: Size.square(size),
      fixedSize: Size.square(size),
    ),
    iconSize: size * 0.55,
    tooltip: AppLocalizations.of(context).grownUpsTitle,
    onPressed: onPressed,
    icon: const Icon(Icons.escalator_warning_rounded),
  );
}
