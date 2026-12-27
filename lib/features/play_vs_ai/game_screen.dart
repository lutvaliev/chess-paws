import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/game/game_session.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/opponent_face.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:chess_paws/features/play_vs_ai/piece_set_switch.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Shows [child] once the settings are read, so a game never shows the
/// wrong age mode first. Both modes play full games (D-031).
class SettingsReady extends ConsumerWidget {
  const SettingsReady({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(storedSettingsProvider).value == null
      ? const _Waiting()
      : child;
}

/// The age mode the play screens are shown in; 6–10 until it is known.
AgeMode playAgeMode(WidgetRef ref) =>
    ref.watch(storedSettingsProvider).value?.ageMode ?? AgeMode.junior;

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: ForestPalette.cream,
    body: Center(child: UhuView(size: 96, thinking: true)),
  );
}

class _Redirect extends StatefulWidget {
  const _Redirect({required this.to});

  final String to;

  @override
  State<_Redirect> createState() => _RedirectState();
}

class _RedirectState extends State<_Redirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(widget.to);
    });
  }

  @override
  Widget build(BuildContext context) => const _Waiting();
}

/// `/play/:opponent`: a full game. Unknown or locked opponents lead back to
/// the list.
///
/// With [lessonId] naming a game lesson against this opponent
/// (LESSON_SCHEMA §4.1), the game is that lesson: Uhu says its intro and
/// outro, the end of the game completes it and home is the map. Any other
/// [lessonId] is ignored.
class GameScreen extends ConsumerWidget {
  const GameScreen({required this.opponentId, this.lessonId, super.key});

  final String opponentId;
  final String? lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opponent = ForestOpponent.byId(opponentId);
    if (opponent == null ||
        !ref.watch(entitlementServiceProvider).canAccess(opponent.tier)) {
      return const _Redirect(to: AppRoutes.play);
    }
    Lesson? lesson;
    if (lessonId case final id?) {
      final catalog = ref.watch(contentCatalogProvider);
      if (catalog.isLoading) return const _Waiting();
      final found = catalog.value?.lesson(id);
      if (found?.game?.opponent == opponent.name) lesson = found;
    }
    return _GameLoader(
      key: ValueKey((opponent, lesson?.id)),
      opponent: opponent,
      lesson: lesson,
    );
  }
}

/// Reads the unfinished game first, so no new game is seen before it.
class _GameLoader extends ConsumerStatefulWidget {
  const _GameLoader({required this.opponent, this.lesson, super.key});

  final ForestOpponent opponent;
  final Lesson? lesson;

  @override
  ConsumerState<_GameLoader> createState() => _GameLoaderState();
}

class _GameLoaderState extends ConsumerState<_GameLoader> {
  Game? _game;

  @override
  void initState() {
    super.initState();
    final games = ref.read(unfinishedGamesProvider);
    _game = games.known(widget.opponent);
    if (_game == null) {
      unawaited(
        games.resume(widget.opponent).then((game) {
          if (mounted) setState(() => _game = game);
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game != null) {
      return _GameView(
        opponent: widget.opponent,
        lesson: widget.lesson,
        game: game,
      );
    }
    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: SafeArea(
        child: Column(
          children: [
            BoardTopBar(
              ageMode: playAgeMode(ref),
              onHome: () => context.go(
                widget.lesson == null ? AppRoutes.play : AppRoutes.map,
              ),
              onRepeat: () {},
            ),
            const Expanded(child: WaitingUhu(emptyAtFirst: true)),
          ],
        ),
      ),
    );
  }
}

class _GameView extends ConsumerStatefulWidget {
  const _GameView({required this.opponent, required this.game, this.lesson});

  final ForestOpponent opponent;

  /// The game lesson this game plays, if any.
  final Lesson? lesson;

  /// The game to begin with.
  final Game game;

  @override
  ConsumerState<_GameView> createState() => _GameViewState();
}

class _GameViewState extends ConsumerState<_GameView> {
  static const _hintKey = 'uhu.play.hint';
  static const _checkKey = 'uhu.board.check';
  static const _checkClassicKey = 'uhu.board.check.classic';
  static const _winKey = 'uhu.board.game_end.win';
  static const _drawKey = 'uhu.board.game_end.draw';

  late final VoiceService _voice = ref.read(voiceServiceProvider);
  late final UnfinishedGames _games = ref.read(unfinishedGamesProvider);
  late final GameSession _session;
  final _events = ActivityEvents();
  late Game _seen;
  Move? _seenHint;
  var _left = false;

  /// The limit was reached before the game ended: no new game is offered.
  var _homeOnly = false;

  /// What the switch or the lesson has chosen here; `null` = the setting.
  PieceSet? _chosenPieces;

  /// What the win on the screen has earned.
  List<Reward> _news = const [];

  @override
  void initState() {
    super.initState();
    _session = GameSession(
      opponent: ref.read(opponentFactoryProvider)(widget.opponent.level),
      hintSource: ref.read(hintSourceProvider),
      game: widget.game,
    )..addListener(_onSession);
    _chosenPieces = widget.lesson?.game?.pieces;
    _seen = _session.game;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _introduce();
    });
  }

  void _introduce() => unawaited(
    _voice.say(
      _lessonLookGone
          ? [widget.opponent.introKey]
          : widget.lesson?.intro ?? [widget.opponent.introKey],
    ),
  );

  /// 3–5 always plays with the animals (D-036).
  PieceSet _pieces(StoredSettings? settings) =>
      settings?.ageMode == AgeMode.toddler
      ? PieceSet.animals
      : _chosenPieces ?? settings?.pieces ?? PieceSet.animals;

  /// The child has switched away from the look the lesson's intro is about.
  bool get _lessonLookGone {
    final taught = widget.lesson?.game?.pieces;
    return taught != null && taught != _chosenPieces;
  }

  String get _check =>
      _pieces(ref.read(storedSettingsProvider).value) == PieceSet.classic
      ? _checkClassicKey
      : _checkKey;

  void _switchPieces(PieceSet pieces) {
    setState(() => _chosenPieces = pieces);
    ref.read(sfxServiceProvider).play(Sfx.select);
    ref.read(hapticsServiceProvider).play(Haptic.selection);
    // After the end it must not cut off the praise and the rewards.
    if (!_session.game.isOver) _feedback('uhu.play.pieces.${pieces.name}');
    unawaited(_savePieces(pieces));
  }

  Future<void> _savePieces(PieceSet pieces) async {
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setPieces(kDefaultProfileId, pieces);
    } on Object catch (e) {
      // This game keeps the choice; only the next one will not know it.
      debugPrint('Game: saving the piece set failed: ${e.runtimeType}');
    }
  }

  /// Said after the end of the game.
  List<String> get _outro => [?widget.lesson?.outro];

  void _onSession() {
    if (!mounted) return;
    final game = _session.game;
    if (!identical(game, _seen)) {
      final movePlayed = game.moves.length > _seen.moves.length;
      _seen = game;
      _news = const [];
      unawaited(_games.save(widget.opponent, game));
      if (!game.isOver) _events.resumed();
      _events.moved();
      if (movePlayed) _react(game);
    }
    final hint = _session.hint;
    if (hint != null && hint != _seenHint) {
      // The board plays the hint sound when the glow appears.
      _feedback(_hintKey);
    }
    _seenHint = hint;
    setState(() {});
  }

  void _react(Game game) {
    final outcome = game.outcome;
    if (outcome != null) {
      final winner = outcome.winner;
      ref.read(sfxServiceProvider).play(winner == null ? Sfx.draw : Sfx.win);
      ref.read(hapticsServiceProvider).play(Haptic.medium);
      final praise = _voice.say(
        [if (winner == null) _drawKey else _winKey],
        kind: VoiceLineKind.praise,
      );
      _homeOnly = _events.limitReached;
      final won = winner == _session.childSide;
      _events.finished(
        won || widget.lesson != null ? _ended(game, praise, won: won) : praise,
      );
    } else if (game.position.isCheck &&
        game.position.sideToMove == _session.childSide) {
      _feedback(_check);
    }
  }

  /// Saves a win and the completed game lesson, any result (also when the
  /// child leaves at once), and then tells about the lesson and new
  /// rewards, if this game is still on the screen.
  Future<void> _ended(
    Game game,
    Future<VoiceOutcome> praise, {
    required bool won,
  }) async {
    final progress = ref.read(progressRepositoryProvider);
    final lesson = widget.lesson;
    final news = await ref.read(rewardLedgerProvider).record(() async {
      if (won) {
        await progress.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: widget.opponent.progressId,
          stars: 3,
        );
      }
      if (lesson != null) {
        await progress.recordCompletion(
          profileId: kDefaultProfileId,
          lessonId: lesson.id,
          stars: 3,
        );
      }
    });
    bool gone() => _left || !mounted || !identical(game, _session.game);
    if (!gone() && news.isNotEmpty) setState(() => _news = news);
    final outcome = await praise;
    final lines = [..._outro, ...newRewardLines(news)];
    if (lines.isEmpty || outcome == VoiceOutcome.interrupted || gone()) return;
    await _voice.say(lines, kind: VoiceLineKind.praise);
  }

  void _feedback(String key) =>
      unawaited(_voice.say([key], kind: VoiceLineKind.feedback));

  /// Repeat: what matters now, not always the introduction.
  void _repeat() {
    final outcome = _session.game.outcome;
    if (outcome != null) {
      unawaited(
        _voice.say([
          if (outcome.winner == null) _drawKey else _winKey,
          ..._outro,
          ...newRewardLines(_news),
        ], kind: VoiceLineKind.feedback),
      );
    } else if (_session.hint != null) {
      _feedback(_hintKey);
    } else if (_session.canMove) {
      _session.game.position.isCheck ? _feedback(_check) : _introduce();
    }
  }

  /// Runs at once when the child leaves; [dispose] comes only after the
  /// transition, and a late reply must not talk over the next screen. The
  /// saved game asks for that reply again when resumed.
  void _stopPlaying() {
    if (_left) return;
    _left = true;
    _session.removeListener(_onSession);
    _voice.stop();
  }

  void _leave() {
    _stopPlaying();
    context.go(widget.lesson == null ? AppRoutes.play : AppRoutes.map);
  }

  /// A confirmed restart, or the one after the end.
  void _restart() {
    if (!_events.limitReached) return _session.restart();
    unawaited(_games.save(widget.opponent, Game()));
    _events.endsInsteadOfAnotherRun();
  }

  /// The reply has been made and nothing moves any more.
  void _moveEnded(Move move) {
    if (!_left && _session.canMove) _events.naturalPause();
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onSession)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = playAgeMode(ref);
    final toddler = mode == AgeMode.toddler;
    final game = _session.game;
    final outcome = game.outcome;
    final hint = _session.hint;
    final pieces = _pieces(ref.watch(storedSettingsProvider).value);
    return PopScope(
      // A game lesson came from the map, not from the opponent list.
      canPop: widget.lesson == null,
      onPopInvokedWithResult: (didPop, _) {
        didPop ? _stopPlaying() : _leave();
      },
      child: ActivityLimit(
        events: _events,
        isQuiet: () => _session.canMove,
        onStop: _stopPlaying,
        interruptedEntry: () =>
            game.moves.isEmpty ? BedtimeEntry.played : BedtimeEntry.gameWaits,
        child: Scaffold(
          backgroundColor: ForestPalette.cream,
          body: SafeArea(
            child: Column(
              children: [
                BoardTopBar(
                  ageMode: mode,
                  onHome: _leave,
                  onRepeat: _repeat,
                  center: toddler
                      ? null
                      : Center(
                          child: PieceSetSwitch(
                            pieces: pieces,
                            onChanged: _switchPieces,
                          ),
                        ),
                ),
                Expanded(
                  child: PieceSetScope(
                    pieces: pieces,
                    child: Stack(
                      children: [
                        // The opponent sits right above the board, and the
                        // two stay together in the middle: no gap between.
                        Positioned.fill(
                          // Behind the game-end card a screen reader finds
                          // nothing: neither the squares nor the opponent.
                          child: ExcludeSemantics(
                            excluding: outcome != null,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _StatusRow(
                                  opponent: widget.opponent,
                                  session: _session,
                                  ageMode: mode,
                                ),
                                Flexible(
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      child: BoardThemeScope(
                                        themeId: ref.watch(boardThemeProvider),
                                        child: ChessBoard(
                                          ageMode: mode,
                                          position: game.position,
                                          lastMove: _session.lastMove,
                                          interactiveSides:
                                              InteractiveSides.sun,
                                          showCoordinates: ref.watch(
                                            currentSettingsProvider.select(
                                              (s) => s.coordinates,
                                            ),
                                          ),
                                          glowSquares: {?hint?.from, ?hint?.to},
                                          enabled: _session.canMove,
                                          onMove: _session.play,
                                          onMoveAnimationEnd: _moveEnded,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (outcome != null)
                          Positioned.fill(
                            child: GameEndOverlay(
                              outcome: outcome,
                              ageMode: mode,
                              onRestart: _homeOnly ? null : _restart,
                              onHome: _leave,
                              rewards: _news.isEmpty
                                  ? null
                                  : RewardStrip(
                                      cards: rewardCards(_news),
                                      cardSize: 80,
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // With only the house offered, nothing else is left to press.
                Visibility(
                  maintainSize: true,
                  maintainState: true,
                  maintainAnimation: true,
                  visible: outcome == null || !_homeOnly,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _Tool(
                          size: toddler ? mode.minTapTarget : 56,
                          label: l10n.playUndo,
                          icon: Icons.undo_rounded,
                          onPressed: _session.canUndo ? _session.undo : null,
                        ),
                        Semantics(
                          button: true,
                          enabled: _session.canMove,
                          label: l10n.playHint,
                          excludeSemantics: true,
                          onTap: _session.canMove ? _askHint : null,
                          child: GestureDetector(
                            onTap: _session.canMove ? _askHint : null,
                            child: AnimatedOpacity(
                              opacity: _session.canMove ? 1 : 0.4,
                              duration: const Duration(milliseconds: 150),
                              child: Container(
                                width: 72,
                                height: 72,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: ForestPalette.flowerYellow,
                                  shape: BoxShape.circle,
                                ),
                                // UhuView keeps room on its right for
                                // the thinking dots: shift the owl itself
                                // to the middle of the circle.
                                child: Transform.translate(
                                  offset: const Offset(52 * 0.1, 0),
                                  child: UhuView(
                                    size: 52,
                                    thinking: _session.hintPending,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        RestartWithConfirm(
                          size: toddler ? mode.minTapTarget : 56,
                          onRestart: _restart,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _askHint() {
    if (_session.hint != null) return _feedback(_hintKey);
    unawaited(_session.requestHint());
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.size,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  /// 56 pt in 6–10, 64 pt in 3–5.
  final double size;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    style: IconButton.styleFrom(fixedSize: Size.square(size)),
    iconSize: size * 30 / 56,
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

/// Opponent portrait, whose turn it is and what the opponent has taken.
/// 3–5: no words; the portrait grows while the opponent thinks.
class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.opponent,
    required this.session,
    required this.ageMode,
  });

  final ForestOpponent opponent;
  final GameSession session;
  final AgeMode ageMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = l10n.opponentName(opponent.name);
    final text = Theme.of(context).textTheme;
    final toddler = ageMode == AgeMode.toddler;
    // A short phone keeps its height for the board.
    final short = MediaQuery.sizeOf(context).height < 700;
    final status = session.game.isOver
        ? ''
        : session.replyFailed
        ? l10n.playNoReply
        : session.thinking
        ? l10n.playThinking
        : l10n.playYourTurn;
    final taken = _Taken(
      pieces: takenBy(session.game, session.childSide.opposite),
      pieceSize: short ? 30 : 40,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          AnimatedScale(
            scale: session.thinking ? 1.1 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            child: OpponentFace(
              id: opponent.name,
              size: short
                  ? 64
                  : toddler
                  ? 96
                  : 84,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: status.isEmpty ? name : '$name. $status',
              excludeSemantics: true,
              child: toddler
                  ? taken
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: text.titleMedium?.copyWith(
                            color: ForestPalette.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          status,
                          style: text.bodyLarge?.copyWith(
                            color: ForestPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        taken,
                      ],
                    ),
            ),
          ),
          if (session.replyFailed)
            _Tool(
              size: ageMode == AgeMode.junior ? 56 : ageMode.minTapTarget,
              label: l10n.playRetry,
              icon: Icons.refresh_rounded,
              onPressed: session.retry,
            ),
        ],
      ),
    );
  }
}

/// The pieces of the other team that [side] has taken in [game], strongest
/// first (Fox, Beavers, Elephants, Ponies, Bunnies).
///
/// Describing a move checks it is legal, so the result is kept per game:
/// [Game] is immutable and a new one comes with every move, so the screen
/// does this work once per move, not on every rebuild.
@visibleForTesting
List<Piece> takenBy(Game game, Side side) =>
    (_takenCache[game] ??= {})[side] ??= List<Piece>.unmodifiable(
      <Piece>[
        for (final (i, move) in game.moves.indexed)
          if (game.positions[i].sideToMove == side)
            ?game.positions[i].describe(move).capturedPiece,
      ]..sort((a, b) => b.type.index.compareTo(a.type.index)),
    );

final _takenCache = Expando<Map<Side, List<Piece>>>('takenBy');

/// The opponent's "basket": a soft tray with the taken pieces, side by
/// side; they overlap only when too many to fit. Empty at the start,
/// keeping its place.
class _Taken extends StatelessWidget {
  const _Taken({required this.pieces, required this.pieceSize});

  final List<Piece> pieces;
  final double pieceSize;

  @override
  Widget build(BuildContext context) {
    final piece = pieceSize;
    return Container(
      key: const ValueKey('opponent-taken'),
      width: double.infinity,
      height: piece + 12,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: ForestPalette.sage,
        borderRadius: BorderRadius.circular(piece),
        border: Border.all(color: ForestPalette.cardEdge, width: 2),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final n = pieces.length;
          if (n == 0) return const SizedBox.shrink();
          final room = box.maxWidth - piece;
          final step = n == 1 ? 0.0 : (room / (n - 1)).clamp(0.0, piece + 2);
          return Stack(
            children: [
              for (final (i, taken) in pieces.indexed)
                Positioned(
                  left: step * i,
                  top: (box.maxHeight - piece) / 2,
                  child: AnimalPiece(
                    piece: taken,
                    size: piece,
                    pieces: PieceSetScope.of(context),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
