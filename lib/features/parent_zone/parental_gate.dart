import 'dart:async';

import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/features/parent_zone/gate_challenge.dart';
import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The parental gate (CLAUDE.md §3.2): hold a button for three seconds,
/// then type a number shown in words. Calls [onPassed] once. After three
/// misses it rests for a while (docs/ux/parent_zone.md §2.2).
class ParentalGate extends ConsumerStatefulWidget {
  const ParentalGate({
    required this.onPassed,
    required this.language,
    required this.onLanguage,
    this.challenge,
    super.key,
  });

  static const voiceKey = 'uhu.gate.grown_up';
  static const holdTime = Duration(seconds: 3);

  final VoidCallback onPassed;

  /// Language code in use. A grown-up must get in even when a child picked a
  /// language they cannot read.
  final String language;
  final ValueChanged<String> onLanguage;

  /// Fixed question for tests.
  final GateChallenge? challenge;

  @override
  ConsumerState<ParentalGate> createState() => _ParentalGateState();
}

class _ParentalGateState extends ConsumerState<ParentalGate>
    with SingleTickerProviderStateMixin {
  late final GateChallenge _challenge = widget.challenge ?? GateChallenge();

  // `preserve`: "reduce motion" must not shorten the hold.
  late final AnimationController _hold =
      AnimationController(
        vsync: this,
        duration: ParentalGate.holdTime,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _held();
      });

  late final GateGuard _guard = ref.read(gateGuardProvider);
  Timer? _pause;
  var _typing = false;
  var _digits = '';

  /// The last answer was wrong.
  var _missed = false;

  /// The pause has just ended, which is announced.
  var _rested = false;

  @override
  void initState() {
    super.initState();
    _waitForPause();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(voiceServiceProvider).say(const [ParentalGate.voiceKey]),
      );
    });
  }

  @override
  void dispose() {
    _pause?.cancel();
    _hold.dispose();
    super.dispose();
  }

  /// The hold step comes back by itself.
  void _waitForPause() {
    _pause?.cancel();
    if (!_guard.isPaused) return;
    _pause = Timer(_guard.pauseLeft, () {
      if (!mounted) return;
      _waitForPause();
      setState(() => _rested = !_guard.isPaused);
    });
  }

  void _held() {
    if (_typing) return;
    ref.read(hapticsServiceProvider).play(Haptic.medium);
    setState(() => _typing = true);
  }

  void _release() {
    if (!_typing) _hold.value = 0;
  }

  void _digit(int digit) {
    if (_digits.length >= 2) return;
    ref.read(hapticsServiceProvider).play(Haptic.light);
    final digits = '$_digits$digit';
    if (digits.length == 2) {
      if (_challenge.accepts(digits)) {
        setState(() => _digits = digits);
        _guard.registerPass();
        widget.onPassed();
        return;
      }
      setState(() {
        _challenge.next();
        _digits = '';
        _missed = true;
        if (_guard.registerMiss()) {
          _missed = false;
          _typing = false;
          _hold.value = 0;
          _waitForPause();
        }
      });
      return;
    }
    setState(() => _digits = digits);
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.language;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        AnimatedSwitcher(
          duration: Duration(milliseconds: reduced ? 0 : 150),
          child: KeyedSubtree(
            key: ValueKey(_guard.isPaused),
            child: _guard.isPaused
                ? const _GatePause(key: ValueKey('gate-pause'))
                : _question(context),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final (code, name) in languageNames(
              AppLocalizations.of(context),
            ))
              // Merged: the button is a node of its own and would not say
              // that its language is the chosen one.
              MergeSemantics(
                child: Semantics(
                  selected: code == language,
                  child: TextButton(
                    key: ValueKey('gate-language-$code'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.square(TapTargets.standard),
                      foregroundColor: ForestPalette.ink,
                      textStyle: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        decoration: code == language
                            ? TextDecoration.underline
                            : null,
                      ),
                    ),
                    onPressed: () => widget.onLanguage(code),
                    child: Text(name),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _question(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const body = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: ForestPalette.inkSoft,
    );
    if (!_typing) {
      return Column(
        children: [
          Semantics(
            liveRegion: _rested,
            child: Text(
              l10n.gateHoldText,
              textAlign: TextAlign.center,
              style: body,
            ),
          ),
          const SizedBox(height: 28),
          Semantics(
            button: true,
            label: l10n.gateHoldButton,
            excludeSemantics: true,
            // A screen reader's double tap cannot hold: it goes straight to
            // the question, which is the real check.
            onTap: _held,
            child: Listener(
              key: const ValueKey('gate-hold'),
              onPointerDown: (_) => _hold.forward(from: 0).ignore(),
              onPointerUp: (_) => _release(),
              onPointerCancel: (_) => _release(),
              child: SizedBox.square(
                dimension: 128,
                child: AnimatedBuilder(
                  animation: _hold,
                  builder: (context, child) => Stack(
                    fit: StackFit.expand,
                    children: [
                      child!,
                      CircularProgressIndicator(
                        value: _hold.value,
                        strokeWidth: 10,
                        strokeAlign: BorderSide.strokeAlignInside,
                        color: ForestPalette.gold,
                        backgroundColor: ForestPalette.sage,
                      ),
                    ],
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ForestPalette.playGreen,
                    ),
                    child: Icon(
                      Icons.touch_app_rounded,
                      size: 52,
                      color: ForestPalette.cream,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Text(
          _missed ? l10n.gateRetry : l10n.gateTypeText,
          textAlign: TextAlign.center,
          style: body,
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            _challenge.words(l10n),
            key: const ValueKey('gate-words'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: ForestPalette.ink,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [for (var i = 0; i < 2; i++) _slot(i)],
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(
            children: [
              for (final row in const [
                [1, 2, 3],
                [4, 5, 6],
                [7, 8, 9],
                [null, 0, -1],
              ])
                Row(children: [for (final key in row) _key(l10n, key)]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _slot(int i) => Container(
    width: 56,
    height: 64,
    margin: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ForestPalette.bubble,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ForestPalette.goldEdge, width: 2),
    ),
    child: FittedBox(
      child: Text(
        i < _digits.length ? _digits[i] : '',
        style: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: ForestPalette.ink,
        ),
      ),
    ),
  );

  /// A keypad key: a digit, `-1` = erase, `null` = empty space.
  Widget _key(AppLocalizations l10n, int? key) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: switch (key) {
        null => const SizedBox(height: 60),
        -1 => IconButton(
          style: IconButton.styleFrom(minimumSize: const Size.fromHeight(60)),
          tooltip: l10n.gateErase,
          onPressed: _digits.isEmpty
              ? null
              : () => setState(() => _digits = ''),
          icon: const Icon(Icons.backspace_rounded),
        ),
        _ => FilledButton.tonal(
          key: ValueKey('gate-$key'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            padding: EdgeInsets.zero,
          ),
          onPressed: () => _digit(key),
          child: Text('$key', style: const TextStyle(fontSize: 24)),
        ),
      },
    ),
  );
}

/// A rest for the gate and for Uhu. Nothing shows how long it takes.
class _GatePause extends StatelessWidget {
  const _GatePause({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          AppLocalizations.of(context).gatePause,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: ForestPalette.inkSoft,
          ),
        ),
      ),
      const SizedBox(height: 28),
      Container(
        width: 128,
        height: 128,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ForestPalette.sage,
          border: Border.all(color: ForestPalette.cardEdge, width: 2),
        ),
        // Uhu's box is wider than he is.
        child: const SizedBox(
          width: 88,
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: UhuView(size: 88, dozing: true),
          ),
        ),
      ),
    ],
  );
}
