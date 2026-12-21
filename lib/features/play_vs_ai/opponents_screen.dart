import 'dart:async';

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_decoration_kind.dart';
import 'package:chess_paws/core/board/widgets/board_decoration.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/star_shape.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/opponent_face.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/features/play_vs_ai/game_screen.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// `/play`: choose whom to play against. 3–5: faces and paws, no words.
class OpponentsScreen extends ConsumerStatefulWidget {
  const OpponentsScreen({super.key});

  static const chooseKey = 'uhu.play.choose';
  static const lockedKey = 'uhu.map.ask_grown_up';

  @override
  ConsumerState<OpponentsScreen> createState() => _OpponentsScreenState();
}

class _OpponentsScreenState extends ConsumerState<OpponentsScreen> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Underneath a deep-linked game this screen stays quiet.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _greet();
    });
  }

  void _greet() => unawaited(_voice.say(const [OpponentsScreen.chooseKey]));

  void _open(ForestOpponent opponent) {
    final allowed = ref
        .read(entitlementServiceProvider)
        .canAccess(opponent.tier);
    if (!allowed) {
      ref.read(sfxServiceProvider).play(Sfx.mapLocked);
      unawaited(
        _voice.say(
          const [OpponentsScreen.lockedKey],
          kind: VoiceLineKind.feedback,
        ),
      );
      return;
    }
    ref.read(sfxServiceProvider).play(Sfx.uiTap);
    _voice.stop();
    context.go(AppRoutes.playAgainst(opponent.name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(lessonProgressProvider).value ?? const {};
    final entitlements = ref.watch(entitlementServiceProvider);
    final mode = playAgeMode(ref);
    final toddler = mode == AgeMode.toddler;
    return CalmAfterLeaving(
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _voice.stop();
        },
        child: Scaffold(
          backgroundColor: ForestPalette.cream,
          body: SafeArea(
            child: Column(
              children: [
                BoardTopBar(
                  ageMode: mode,
                  onHome: () {
                    _voice.stop();
                    context.go(AppRoutes.map);
                  },
                  onRepeat: _greet,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: _ChooseTitle(
                    title: toddler ? null : l10n.playChoose,
                    stacked: _largeText(context),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      for (final opponent in ForestOpponent.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OpponentCard(
                            opponent: opponent,
                            beaten: progress.containsKey(opponent.progressId),
                            showName: !toddler,
                            locked: !entitlements.canAccess(opponent.tier),
                            onTap: () => _open(opponent),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Large text (above 130 %) leaves no room beside Uhu on a small phone.
bool _largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// Uhu and the question; with large text the question goes under Uhu.
class _ChooseTitle extends StatelessWidget {
  const _ChooseTitle({required this.title, required this.stacked});

  /// None in the 3–5 mode.
  final String? title;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final text = title == null
        ? null
        : Text(
            title!,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ForestPalette.ink,
              fontWeight: FontWeight.w700,
            ),
          );
    if (stacked && text != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [const UhuView(size: 72), const SizedBox(height: 8), text],
      );
    }
    return Row(
      children: [
        const UhuView(size: 72),
        const SizedBox(width: 12),
        Expanded(child: text ?? const SizedBox.shrink()),
      ],
    );
  }
}

class _OpponentCard extends StatelessWidget {
  const _OpponentCard({
    required this.opponent,
    required this.beaten,
    required this.locked,
    required this.onTap,
    this.showName = true,
  });

  final ForestOpponent opponent;
  final bool beaten;

  /// 3–5: no words, the face and the paws are enough.
  final bool showName;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = l10n.opponentName(opponent.name);
    final strength = opponent.index + 1;
    return Semantics(
      button: true,
      label: l10n.playOpponentLabel(
        name,
        strength,
        ForestOpponent.values.length,
      ),
      value: locked
          ? l10n.playNeedsGrownUp
          : beaten
          ? l10n.playBeaten
          : null,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: ForestPalette.sage,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: ForestPalette.cardEdge, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                OpponentFace(
                  id: opponent.name,
                  size: _largeText(context) ? 64 : 80,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showName) ...[
                        // A name is one word: smaller rather than broken.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            name,
                            maxLines: 1,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: ForestPalette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        children: [
                          for (var i = 0; i < ForestOpponent.values.length; i++)
                            Opacity(
                              opacity: i < strength ? 1 : 0.25,
                              child: SizedBox.square(
                                dimension: 26,
                                child: BoardDecoration.single(
                                  DecorationKind.pawprint,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (locked)
                  const Icon(Icons.lock_rounded, color: ForestPalette.lockBody)
                else if (beaten)
                  const StarSlot(size: 36, earned: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
