import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/features/minigames/engine/minigame_session.dart';
import 'package:chess_paws/features/minigames/minigame_controller.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Plays one mini-game level by id.
class MinigameScreen extends ConsumerWidget {
  const MinigameScreen({required this.levelId, super.key});

  final String levelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(storedSettingsProvider).value;
    final mode = settings?.ageMode ?? AgeMode.junior;
    final content = ref.watch(minigameContentProvider);
    final progress = ref.watch(lessonProgressProvider);
    final entitlement = ref.watch(entitlementServiceProvider);
    return Scaffold(
      backgroundColor: ForestPalette.meadow,
      body: content.when(
        loading: () => _shell(
          mode,
          context,
          const UhuView(size: 96, thinking: true),
        ),
        error: (_, _) => _shell(
          mode,
          context,
          Text(AppLocalizations.of(context).contentLoadError),
        ),
        data: (data) {
          final done = progress.value;
          if (settings == null || done == null) {
            return _shell(
              mode,
              context,
              const UhuView(size: 96, thinking: true),
            );
          }
          final hub = buildHub(
            content: data,
            mode: mode,
            bestStarsByLevel: {
              for (final e in done.entries) e.key: e.value.bestStars,
            },
            canAccess: entitlement.canAccess,
          );
          final level = data.level(levelId);
          if (level == null || !hub.canPlay(levelId)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go(AppRoutes.minigames);
            });
            return _shell(
              mode,
              context,
              const UhuView(size: 96, thinking: true),
            );
          }
          return _MinigameRun(level: level, mode: mode);
        },
      ),
    );
  }

  Widget _shell(AgeMode mode, BuildContext context, Widget child) => SafeArea(
    child: Column(
      children: [
        BoardTopBar(
          ageMode: mode,
          onHome: () => context.go(AppRoutes.minigames),
          onRepeat: () {},
        ),
        Expanded(child: Center(child: child)),
      ],
    ),
  );
}

class _MinigameRun extends ConsumerStatefulWidget {
  const _MinigameRun({required this.level, required this.mode});

  final MinigameLevel level;
  final AgeMode mode;

  @override
  ConsumerState<_MinigameRun> createState() => _MinigameRunState();
}

class _MinigameRunState extends ConsumerState<_MinigameRun> {
  late final MinigameController _controller;
  var _rewardStars = 0;

  @override
  void initState() {
    super.initState();
    final progress = ref.read(progressRepositoryProvider);
    _controller = MinigameController(
      level: widget.level,
      mode: widget.mode,
      voice: ref.read(voiceServiceProvider),
      sfx: ref.read(sfxServiceProvider),
      haptics: ref.read(hapticsServiceProvider),
      onWon: (stars) {
        _rewardStars = stars;
        unawaited(
          progress.recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: widget.level.id,
            stars: stars,
          ),
        );
      },
    )..addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_controller.start());
    });
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    final l10n = AppLocalizations.of(context);
    final lines = ref.watch(voiceLinesProvider).value;
    final lang = Localizations.localeOf(context).languageCode;
    final spoken = state.spokenKey == null
        ? null
        : lines?.text(state.spokenKey!, lang);

    if (state.phase == MinigamePhase.reward) {
      return SafeArea(
        child: MinigameReward(
          stars: _rewardStars == 0 ? state.stars : _rewardStars,
          mode: widget.mode,
          onHub: () => context.go(AppRoutes.minigames),
          onReplay: () => context.pushReplacement(
            AppRoutes.minigame(widget.level.id),
          ),
        ),
      );
    }

    return SafeArea(
      child: Column(
        children: [
          BoardTopBar(
            ageMode: widget.mode,
            onHome: () => context.go(AppRoutes.minigames),
            onRepeat: _controller.repeat,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UhuView(size: 64),
                const SizedBox(width: 8),
                Expanded(
                  child: spoken == null || widget.mode == AgeMode.toddler
                      ? const SizedBox(height: 48)
                      : Semantics(
                          liveRegion: true,
                          label: l10n.lessonUhuSays(spoken),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: ForestPalette.bubble,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                spoken,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: ForestPalette.ink),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (state.carrotsTotal > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Semantics(
                label: l10n.lessonBasket(
                  state.carrotsTotal - state.carrotsLeft,
                  state.carrotsTotal,
                ),
                child: Text(
                  widget.mode == AgeMode.toddler
                      ? ''
                      : l10n.lessonBasket(
                          state.carrotsTotal - state.carrotsLeft,
                          state.carrotsTotal,
                        ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ForestPalette.ink,
                  ),
                ),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _Board(controller: _controller, mode: widget.mode),
            ),
          ),
          if (state.countMode) _CountPad(onCount: _controller.onCount),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.controller, required this.mode});

  final MinigameController controller;
  final AgeMode mode;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final colors = ChessPawsColors.of(context);
    final decorations = <Square, Widget>{
      for (final e in state.decorations.entries)
        e.key: _Deco(kinds: e.value, paw: colors.sunScarf),
    };
    return ChessBoard(
      position: state.position,
      lastMove: state.lastMove,
      interactiveSides: state.moveMode
          ? (state.childSide == Side.white
                ? InteractiveSides.sun
                : InteractiveSides.moon)
          : InteractiveSides.none,
      ageMode: mode,
      showCoordinates: mode == AgeMode.junior,
      glowSquares: state.glowSquares,
      decorations: decorations,
      enabled: state.boardEnabled,
      tapMode: state.tapMode,
      onSquareTap: controller.onTap,
      onMove: controller.onMove,
      onIllegalAttempt: (_, _) => controller.onIllegal(),
      movableSquares: state.movableSquares,
    );
  }
}

class _Deco extends StatelessWidget {
  const _Deco({required this.kinds, required this.paw});

  final List<DecorationKind> kinds;
  final Color paw;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DecoPainter(kinds: kinds, paw: paw),
  );
}

class _DecoPainter extends CustomPainter {
  _DecoPainter({required this.kinds, required this.paw});

  final List<DecorationKind> kinds;
  final Color paw;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    for (final k in kinds) {
      switch (k) {
        case DecorationKind.carrot:
          canvas.drawOval(
            Rect.fromCenter(
              center: c,
              width: size.width * 0.35,
              height: size.height * 0.55,
            ),
            Paint()..color = const Color(0xFFFF8A3D),
          );
        case DecorationKind.pawprint:
          canvas.drawCircle(c, size.shortestSide * 0.22, Paint()..color = paw);
        case DecorationKind.flag:
          canvas.drawCircle(
            c,
            size.shortestSide * 0.28,
            Paint()..color = ForestPalette.flowerYellow.withValues(alpha: 0.55),
          );
        // A frame, because the highlighted square usually holds a piece
        // that would cover a centred mark.
        case DecorationKind.highlight:
          final stroke = size.shortestSide * 0.08;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              (Offset.zero & size).deflate(stroke / 2),
              Radius.circular(size.shortestSide * 0.12),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke
              ..color = ForestPalette.flowerYellow,
          );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DecoPainter oldDelegate) =>
      oldDelegate.kinds != kinds || oldDelegate.paw != paw;
}

class _CountPad extends StatelessWidget {
  const _CountPad({required this.onCount});

  final ValueChanged<int> onCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var n = 0; n <= 8; n++)
            Semantics(
              button: true,
              label: l10n.minigameCountOption(n),
              child: InkWell(
                onTap: () => onCount(n),
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: ForestPalette.stone,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      '$n',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: ForestPalette.ink,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
