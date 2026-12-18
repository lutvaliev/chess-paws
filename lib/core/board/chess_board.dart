import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_controller.dart';
import 'package:chess_paws/core/board/board_feedback.dart';
import 'package:chess_paws/core/board/board_geometry.dart';
import 'package:chess_paws/core/board/board_input_gate.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/board_signals.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/board_squares_painter.dart';
import 'package:chess_paws/core/board/piece_identity.dart';
import 'package:chess_paws/core/board/widgets/board_overlays.dart';
import 'package:chess_paws/core/board/widgets/piece_sprite.dart';
import 'package:chess_paws/core/board/widgets/piece_visual.dart';
import 'package:chess_paws/core/board/widgets/promotion_chooser.dart';
import 'package:chess_paws/core/board/widgets/square_signal_effect.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/core/board/board_decoration_kind.dart';
export 'package:chess_paws/core/board/board_input_gate.dart';
export 'package:chess_paws/core/board/board_signals.dart';
export 'package:chess_paws/core/board/board_theme_scope.dart';
export 'package:chess_paws/core/board/board_types.dart';
export 'package:chess_paws/core/board/costume.dart';
export 'package:chess_paws/core/board/widgets/board_decoration.dart';

/// The shared chess board (D-014, spec: docs/ux/board.md).
///
/// Renders [position], lets the child move by tap-tap and drag, and gives
/// sound, animation and haptic feedback for every touch. It is dumb about
/// goals: it reports events and the host passes the new position back
/// (with [lastMove] to animate it). The board never speaks.
///
/// Hosts must apply the child's move and a reply (AI, scripted lesson move)
/// in **separate frames** — e.g. schedule the reply after the move
/// animation — so each position change is animated from its predecessor.
/// A position that jumps two moves at once appears without animation.
class ChessBoard extends ConsumerStatefulWidget {
  const ChessBoard({
    required this.position,
    this.lastMove,
    this.orientation = BoardOrientation.sunAtBottom,
    this.interactiveSides = InteractiveSides.both,
    this.ageMode = AgeMode.junior,
    this.showCoordinates = false,
    this.glowSquares = const {},
    this.decorations = const {},
    this.promotionPolicy,
    this.enabled = true,
    this.onMove,
    this.onIllegalAttempt,
    this.onNotYourTurn,
    this.onSelect,
    this.onDeselect,
    this.onPromotionRequested,
    this.onPieceHasNoMoves,
    this.acceptMove,
    this.movableSquares,
    this.tapMode = false,
    this.onSquareTap,
    this.showMoveMarkers = true,
    this.onMoveAnimationEnd,
    this.signals,
    this.decorationLabels = const {},
    super.key,
  });

  /// Any size from 3×3 to 8×8, rectangular allowed.
  final Position position;

  /// The move that produced [position]; drives the move animation and the
  /// last-move tint. Without it, pieces appear without animation.
  final Move? lastMove;
  final BoardOrientation orientation;
  final InteractiveSides interactiveSides;
  final AgeMode ageMode;

  /// Coordinates on the board edge; junior mode only.
  final bool showCoordinates;

  /// "Try here" glow (lessons turn it on after 2 mistakes).
  final Set<Square> glowSquares;

  /// Per-square overlays (carrots, flags) for later mini-games.
  final Map<Square, Widget> decorations;

  /// `null` = default for [ageMode] (toddler: auto-Fox, junior: ask).
  final PromotionPolicy? promotionPolicy;

  /// `false` while Uhu talks, at game end, ... Touches only wiggle.
  final bool enabled;

  final ValueChanged<Move>? onMove;
  final void Function(Square from, Square to)? onIllegalAttempt;
  final ValueChanged<Square>? onNotYourTurn;
  final ValueChanged<Square>? onSelect;
  final VoidCallback? onDeselect;

  /// The promotion chooser opened (host may play `uhu.board.promote.choose`).
  final VoidCallback? onPromotionRequested;

  /// An own piece with no legal move was touched (it wiggles; no mistake).
  final ValueChanged<Square>? onPieceHasNoMoves;

  /// Host filter for legal moves (lessons). A rejected move feels exactly
  /// like an illegal attempt and reaches [onIllegalAttempt]; it is never
  /// passed to [onMove]. `null` accepts every legal move.
  final bool Function(Move move)? acceptMove;

  /// If set, only pieces on these squares can be picked up (others of the
  /// interactive side are frozen and wiggle). `null` = all.
  final Set<Square>? movableSquares;

  /// Tap mode (lesson tap tasks, LESSON_SCHEMA §10): no piece can be picked
  /// up and every tap on a square — empty or occupied, any side — calls
  /// [onSquareTap] with neutral feedback (select tick; a piece does a small
  /// hop, never the "not your turn" wiggle). While [enabled] is false,
  /// touches behave as on any disabled board (wiggle, no events).
  final bool tapMode;

  /// A square was tapped in [tapMode].
  final ValueChanged<Square>? onSquareTap;

  /// Legal-move dots / capture rings for the selected piece. `false` hides
  /// them (puzzles where the dots would give the answer away).
  final bool showMoveMarkers;

  /// The animation of a host-applied move (a new [position] with
  /// [lastMove]) finished. Fires once per such position change, also when
  /// the change could not be animated; with reduced motion it fires right
  /// after the frame. A newer move ends the previous one early (it fires
  /// for both). Used to sequence demo playback.
  final ValueChanged<Move>? onMoveAnimationEnd;

  /// Host-triggered square effects (miss, found, …). See [BoardSignals].
  final BoardSignals? signals;

  /// Extra words for a square's screen-reader hint, e.g. "carrot", "found"
  /// (decorations are drawn without semantics of their own).
  final Map<Square, String> decorationLabels;

  /// Drag starts after the finger moved this far (pt).
  static const double dragThreshold = 8;

  @override
  ConsumerState<ChessBoard> createState() => _ChessBoardState();
}

class _PendingStart {
  const _PendingStart(this.move, this.from);
  final Move move;
  final Offset? from;
}

class _Ghost {
  const _Ghost(this.key, this.piece);
  final int key;
  final TrackedPiece piece;
}

class _FastForward extends ChangeNotifier {
  void fire() => notifyListeners();
}

class _ChessBoardState extends ConsumerState<ChessBoard>
    with SingleTickerProviderStateMixin {
  late final BoardController _controller;
  late final PieceIdentityTracker _tracker;
  late final AnimationController _moveClock;
  final _FastForward _fastForward = _FastForward();
  final GlobalKey _boardKey = GlobalKey();
  final _dragPoint = ValueNotifier<Offset?>(null);

  final Map<int, PieceMotion> _motions = {};
  final Map<int, EffectRequest> _effects = {};
  final Map<int, (Piece, int)> _morphs = {};
  final List<BoardSignal> _signalEffects = [];
  final List<_Ghost> _ghosts = [];
  var _token = 0;
  var _markerPulse = 0;
  var _checkSerial = 0;

  BoardGeometry? _geometry;
  _PendingStart? _pendingStart;
  Offset? _dropTopLeft;
  bool _releasingDrag = false;

  int? _activePointer;
  Offset? _downPoint;
  Square? _downSquare;
  bool _canDrag = false;
  bool _dragging = false;

  /// The finger that is down was cut off (board disabled, position
  /// changed, input gate closed): ignore it until it lifts.
  bool _pointerSpent = false;
  bool _inputAllowed = true;
  int? _topPieceId;

  bool _deferHostCalls = false;
  final List<VoidCallback> _deferred = [];

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  PromotionPolicy get _policy =>
      widget.promotionPolicy ?? PromotionPolicy.forAge(widget.ageMode);

  @override
  void initState() {
    super.initState();
    _tracker = PieceIdentityTracker(widget.position);
    _controller = BoardController(
      position: widget.position,
      onEvent: _onEvent,
      interactiveSides: widget.interactiveSides,
      promotionPolicy: _policy,
      enabled: widget.enabled,
      acceptMove: widget.acceptMove,
      movableSquares: widget.movableSquares,
      tapMode: widget.tapMode,
    )..addListener(_onControllerChanged);
    // Signals sent before this board existed are stale.
    widget.signals?.takePending();
    widget.signals?.addListener(_onSignals);
    _moveClock = AnimationController(vsync: this);
    _fastForward.addListener(_finishMoveClock);
    _warnIfTooBigForToddlers();
    if (_kingsInCheck(widget.position).isNotEmpty) _checkSerial++;
    if (widget.glowSquares.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cue(BoardFeedback.glowAppeared);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed = BoardInputGate.allows(context);
    if (allowed == _inputAllowed) return;
    _inputAllowed = allowed;
    if (!allowed) {
      _deferHostCalls = true;
      try {
        _cutOffPointer();
        _controller.dragCancel();
      } finally {
        _deferHostCalls = false;
      }
    }
  }

  @override
  void didUpdateWidget(ChessBoard old) {
    super.didUpdateWidget(old);
    _deferHostCalls = true;
    try {
      if (old.position != widget.position) _applyPosition(old.position);
      if (old.position != widget.position || !widget.enabled) {
        _cutOffPointer();
      }
      _controller.configure(
        position: widget.position,
        interactiveSides: widget.interactiveSides,
        promotionPolicy: _policy,
        enabled: widget.enabled,
        acceptMove: widget.acceptMove,
        movableSquares: widget.movableSquares,
        tapMode: widget.tapMode,
      );
      if (old.signals != widget.signals) {
        old.signals?.removeListener(_onSignals);
        widget.signals?.takePending();
        widget.signals?.addListener(_onSignals);
      }
      if (!widget.glowSquares.every(old.glowSquares.contains)) {
        _cue(BoardFeedback.glowAppeared);
      }
      if (old.ageMode != widget.ageMode ||
          old.position.size != widget.position.size) {
        _warnIfTooBigForToddlers();
      }
    } finally {
      _deferHostCalls = false;
    }
  }

  @override
  void dispose() {
    widget.signals?.removeListener(_onSignals);
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    _moveClock.dispose();
    _fastForward.dispose();
    _dragPoint.dispose();
    super.dispose();
  }

  void _warnIfTooBigForToddlers() {
    if (kDebugMode &&
        widget.ageMode == AgeMode.toddler &&
        widget.position.size.files > 5) {
      debugPrint(
        'ChessBoard: ${widget.position.size} in toddler mode; squares may '
        'be below 64 pt (toddler lessons use ≤ 5×5).',
      );
    }
  }

  /// Stops following the finger that is down (R5). A running drag springs
  /// back from where the finger is now; the rest of the gesture is ignored.
  void _cutOffPointer() {
    if (_activePointer == null) return;
    final point = _dragPoint.value;
    if (_dragging && point != null && _geometry != null) {
      _dropTopLeft = _liftedTopLeft(point);
    }
    _dragging = false;
    _canDrag = false;
    _pointerSpent = true;
    _dragPoint.value = null;
  }

  Set<Square> _kingsInCheck(Position position) {
    final kings = <Square>{};
    for (final side in Side.values) {
      final king = position.kingOf(side);
      if (king != null && position.isAttacked(king, side.opposite)) {
        kings.add(king);
      }
    }
    return kings;
  }

  void _onControllerChanged() {
    if (mounted && !_deferHostCalls) setState(() {});
  }

  // ---------------------------------------------------------------------
  // Feedback

  void _cue(BoardCue cue) {
    final sound = cue.sound;
    final haptic = cue.haptic;
    if (sound != null) ref.read(sfxServiceProvider).play(sound);
    if (haptic != null) ref.read(hapticsServiceProvider).play(haptic);
  }

  void _host(VoidCallback call) {
    if (!_deferHostCalls) {
      call();
      return;
    }
    if (_deferred.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final calls = List.of(_deferred);
        _deferred.clear();
        if (!mounted) return;
        for (final c in calls) {
          c();
        }
      });
    }
    _deferred.add(call);
  }

  void _announce(String message) {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ).ignore();
  }

  // ---------------------------------------------------------------------
  // Host signals

  void _onSignals() {
    final signals = widget.signals;
    if (!mounted || signals == null) return;
    final pending = signals.takePending();
    if (pending.isEmpty) return;
    for (final signal in pending) {
      if (!widget.position.size.contains(signal.square)) continue;
      _cue(BoardFeedback.forSignal(signal.kind));
      if (signal.kind == BoardSignalKind.invite &&
          widget.position.pieceAt(signal.square) != null) {
        _effect(signal.square, PieceEffect.hop);
        continue;
      }
      _signalEffects.add(signal);
    }
    // Signals may arrive while the tree is building (host reacting to an
    // event): defer the rebuild to after this frame.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  // ---------------------------------------------------------------------
  // Events from the controller

  void _onEvent(BoardEvent event) {
    _cue(BoardFeedback.forEvent(event));
    // Events that change nothing drawn by this State need no rebuild (the
    // controller notifies for selection/drag changes itself).
    var visual = true;
    switch (event) {
      case PieceSelected(:final square):
        _topPieceId = _tracker.at(square)?.id;
        visual = false;
        _host(() => widget.onSelect?.call(square));
      case SelectionCleared():
        visual = false;
        _host(() => widget.onDeselect?.call());
      case MoveChosen(:final move, :final viaDrag):
        visual = false;
        final start = _PendingStart(move, viaDrag ? _dropTopLeft : null);
        _pendingStart = start;
        // If the host does not apply the move in the next frame, forget it
        // so a later, unrelated position change is not animated from here.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (identical(_pendingStart, start)) _pendingStart = null;
        });
        _host(() => widget.onMove?.call(move));
      case IllegalAttempt(:final from, :final to, :final viaDrag):
        if (viaDrag) {
          _springBack(from, _dropTopLeft, illegal: true);
        } else {
          _effect(from, PieceEffect.hop);
          _markerPulse++;
        }
        _announce(AppLocalizations.of(context).boardAnnounceTryAgain);
        _host(() => widget.onIllegalAttempt?.call(from, to));
      case NotYourTurn(:final square, :final reported):
        _effect(square, PieceEffect.wiggle);
        if (reported) _host(() => widget.onNotYourTurn?.call(square));
      case PieceHasNoMoves(:final square):
        _effect(square, PieceEffect.wiggle);
        _host(() => widget.onPieceHasNoMoves?.call(square));
      case DragReturned(:final square):
        _springBack(square, _dropTopLeft, illegal: false);
      case PromotionRequested(:final from):
        final id = _tracker.at(from)?.id;
        if (id != null) {
          final drop = _releasingDrag ? _dropTopLeft : null;
          _motions[id] = PieceMotion(
            token: ++_token,
            kind: _reduceMotion
                ? MotionKind.jump
                : (drop != null ? MotionKind.snap : MotionKind.slide),
            from: drop,
          );
        }
        _host(() => widget.onPromotionRequested?.call());
      case PromotionCancelled(:final from, :final to):
        final id = _tracker.at(from)?.id;
        final geo = _geometry;
        if (id != null && geo != null) {
          _motions[id] = PieceMotion(
            token: ++_token,
            kind: _reduceMotion ? MotionKind.jump : MotionKind.spring,
            from: geo.topLeftOf(to),
            landing: _reduceMotion ? Landing.none : Landing.wobble,
          );
        }
      case SquareTapped(:final square):
        // Neutral feedback: a piece does a small hop, never the wiggle.
        visual = widget.position.pieceAt(square) != null;
        if (visual) _effect(square, PieceEffect.hop);
        _host(() => widget.onSquareTap?.call(square));
      case EmptySquareTouched() || HoverEnteredLegal():
        visual = false;
    }
    if (visual && mounted && !_deferHostCalls) setState(() {});
  }

  void _effect(Square square, PieceEffect effect) {
    final id = _tracker.at(square)?.id;
    if (id != null) _effects[id] = EffectRequest(effect, ++_token);
  }

  void _springBack(Square square, Offset? from, {required bool illegal}) {
    final id = _tracker.at(square)?.id;
    if (id == null) return;
    _topPieceId = id;
    if (_reduceMotion || from == null) {
      _motions[id] = PieceMotion(token: ++_token, kind: MotionKind.jump);
      // Reduced motion: an illegal drop flashes the outline once.
      if (illegal) _effects[id] = EffectRequest(PieceEffect.wobble, ++_token);
      return;
    }
    _motions[id] = PieceMotion(
      token: ++_token,
      kind: MotionKind.spring,
      from: from,
      landing: Landing.wobble,
    );
  }

  void _onLanded(int id, Landing landing) {
    if (!mounted) return;
    setState(() {
      _effects[id] = EffectRequest(
        landing == Landing.wobble ? PieceEffect.wobble : PieceEffect.squash,
        ++_token,
      );
    });
  }

  // ---------------------------------------------------------------------
  // Position changes from the host

  void _applyPosition(Position previous) {
    final move = widget.lastMove;
    MoveInfo? info;
    if (move != null && previous.isLegal(move)) {
      info = previous.describe(move);
      final landed = widget.position.pieceAt(move.to);
      if (landed == null || landed.side != info.piece.side) info = null;
    }
    final pending = _pendingStart;
    _pendingStart = null;
    final diff = _tracker.update(widget.position, info: info);
    final live = {for (final p in diff.pieces) p.id};
    _motions.removeWhere((id, _) => !live.contains(id));
    _effects.removeWhere((id, _) => !live.contains(id));
    _morphs.removeWhere((id, _) => !live.contains(id));
    if (_kingsInCheck(widget.position).isNotEmpty) _checkSerial++;
    final animatedMove = move;
    void signalEnd() {
      if (animatedMove == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onMoveAnimationEnd?.call(animatedMove);
      });
    }

    if (info == null) {
      _ghosts.clear();
      signalEnd();
      return;
    }

    final reduce = _reduceMotion;
    final moverId = diff.moverId;
    _topPieceId = moverId;
    if (moverId != null) {
      final drop = pending != null && pending.move == move
          ? pending.from
          : null;
      final MotionKind kind;
      if (reduce) {
        kind = drop != null ? MotionKind.jump : MotionKind.crossfade;
      } else {
        kind = drop != null ? MotionKind.snap : MotionKind.slide;
      }
      _motions[moverId] = PieceMotion(
        token: ++_token,
        kind: kind,
        from: drop,
        durationMs: info.isCastling && kind == MotionKind.slide ? 260 : null,
        landing: reduce || info.isPromotion ? Landing.none : Landing.squash,
      );
      if (info.isPromotion) _morphs[moverId] = (info.piece, ++_token);
    }
    final rookId = diff.rookId;
    if (rookId != null) {
      _motions[rookId] = PieceMotion(
        token: ++_token,
        kind: reduce ? MotionKind.crossfade : MotionKind.arc,
      );
    }
    for (final removed in diff.removed) {
      _ghosts.add(_Ghost(++_token, removed));
    }

    _cue(BoardFeedback.forMove(info));
    final after = BoardFeedback.afterMove(info);
    // One-side tasks keep the turn, so the checked king is the mover's
    // opponent's, not the side to move's (R1).
    final checkedKing = info.givesCheck
        ? widget.position.kingOf(info.piece.side.opposite)
        : null;
    _moveClock
      ..duration = Duration(
        milliseconds: reduce ? 150 : (info.isCastling ? 320 : 220),
      )
      ..forward(from: 0).whenCompleteOrCancel(() {
        if (!mounted) return;
        if (!reduce) signalEnd();
        after.forEach(_cue);
        if (checkedKing != null && !_reduceMotion) {
          setState(() => _effect(checkedKing, PieceEffect.checkHop));
        }
      });
    if (reduce) signalEnd();
    _announce(
      announceMove(AppLocalizations.of(context), info, widget.position),
    );
  }

  void _finishMoveClock() {
    if (_moveClock.isAnimating) _moveClock.value = 1;
  }

  // ---------------------------------------------------------------------
  // Pointer input (one finger controls the board)

  Offset? _toBoard(Offset global) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  Square? _squareAt(Offset? local) =>
      local == null ? null : _geometry?.squareAt(local);

  /// Top-left of a square-sized box centred where the lifted piece is drawn.
  Offset _liftedTopLeft(Offset finger) {
    final s = _geometry!.squareSize;
    return finger - Offset(s / 2, s * 0.6 + s / 2);
  }

  void _onPointerDown(PointerDownEvent e) {
    if (!mounted || _activePointer != null) return;
    _activePointer = e.pointer;
    _pointerSpent = false;
    _pendingStart = null;
    if (!_inputAllowed) {
      _pointerSpent = true;
      return;
    }
    _fastForward.fire();
    final local = _toBoard(e.position);
    final geometry = _geometry;
    _downPoint = local;
    _dragging = false;
    Square? square;
    if (local != null && geometry != null) {
      final position = widget.position;
      final targets = _controller.targets;
      square = geometry.pickupSquareAt(
        local,
        isEmpty: (s) => position.pieceAt(s) == null && !targets.contains(s),
        isPickable: _controller.isMovable,
      );
    }
    _downSquare = square;
    _canDrag = _controller.pointerDown(square);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!mounted || e.pointer != _activePointer || _pointerSpent) return;
    final local = _toBoard(e.position);
    final down = _downPoint;
    final from = _downSquare;
    if (local == null || down == null) return;
    if (!_dragging) {
      if (!_canDrag ||
          from == null ||
          (local - down).distance <= ChessBoard.dragThreshold) {
        return;
      }
      _controller.dragStart(from);
      if (_controller.dragFrom == null) return;
      _dragging = true;
    }
    _dragPoint.value = local;
    _controller.dragHover(_squareAt(local));
  }

  void _onPointerUp(PointerUpEvent e) {
    if (!mounted || e.pointer != _activePointer) return;
    _activePointer = null;
    if (_pointerSpent) {
      _pointerSpent = false;
      return;
    }
    if (_dragging) {
      final local = _toBoard(e.position);
      _dragging = false;
      _dragPoint.value = null;
      _dropTopLeft = local == null ? null : _liftedTopLeft(local);
      _releasingDrag = true;
      _controller.dragEnd(_squareAt(local));
      _releasingDrag = false;
    } else {
      _controller.pointerUp(_downSquare);
    }
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (!mounted || e.pointer != _activePointer) return;
    _activePointer = null;
    if (_pointerSpent) {
      _pointerSpent = false;
      return;
    }
    final point = _dragPoint.value;
    _dropTopLeft = point == null ? null : _liftedTopLeft(point);
    _dragging = false;
    _dragPoint.value = null;
    _controller.dragCancel();
  }

  // ---------------------------------------------------------------------
  // Build

  @override
  Widget build(BuildContext context) {
    final tablet =
        MediaQuery.sizeOf(context).shortestSide >=
        BoardSizing.tabletShortestSide;
    final margin = BoardSizing.horizontalMargin(tablet: tablet);
    final frame = BoardSizing.frameWidth(tablet: tablet);
    final colors = ChessPawsColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : BoardSizing.maxBoardSide;
        final available = Size(
          width - 2 * (margin + frame),
          constraints.maxHeight.isFinite
              ? constraints.maxHeight - 2 * frame
              : double.infinity,
        );
        final geometry = BoardGeometry(
          size: widget.position.size,
          squareSize: BoardSizing.squareSize(available, widget.position.size),
          orientation: widget.orientation,
        );
        _geometry = geometry;
        final boardSize = geometry.boardSize;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : boardSize.height + 2 * frame;

        return RepaintBoundary(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: SizedBox(
              width: width,
              height: height,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.boardFrame,
                    borderRadius: BorderRadius.circular(tablet ? 12 : 4),
                    boxShadow: tablet
                        ? const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(frame),
                    child: SizedBox(
                      key: _boardKey,
                      width: boardSize.width,
                      height: boardSize.height,
                      child: _buildBoard(geometry, colors),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBoard(BoardGeometry geometry, ChessPawsColors colors) {
    final reduce = _reduceMotion;
    final s = geometry.squareSize;
    final position = widget.position;
    final selected = _controller.selected;
    final pending = _controller.pendingPromotion;
    final dragFrom = _controller.dragFrom;
    final hovered = _controller.hovered;
    final checkedKings = _kingsInCheck(position);

    Positioned at(Square square, Widget child, {Key? key}) {
      final r = geometry.rectOf(square);
      return Positioned(
        key: key,
        left: r.left,
        top: r.top,
        width: r.width,
        height: r.height,
        child: child,
      );
    }

    // Explicit z-order (R8): the last moved / selected / returning piece is
    // drawn on top of its neighbours. Stable otherwise (by id).
    final top = _topPieceId;
    final pieces = _tracker.pieces.toList()
      ..sort((a, b) {
        if (a.id == top) return 1;
        if (b.id == top) return -1;
        return a.id - b.id;
      });

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          key: const ValueKey('squares'),
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: BoardSquaresPainter(
                  geometry: geometry,
                  colors: colors,
                  lastMove: widget.lastMove,
                ),
              ),
            ),
          ),
        ),
        // Every conditional overlay is keyed (R2) so the States of the
        // other overlays (glow pulse, decorations) survive when one appears.
        if (selected != null)
          at(
            selected,
            SelectionSquare(squareSize: s, reduceMotion: reduce),
            key: const ValueKey('selection'),
          ),
        for (final king in checkedKings)
          at(
            king,
            CheckHalo(
              key: ValueKey('check-$_checkSerial'),
              squareSize: s,
              reduceMotion: reduce,
            ),
            key: ValueKey('halo-${king.name}'),
          ),
        for (final square in widget.glowSquares)
          if (position.size.contains(square))
            at(
              square,
              GlowSquare(squareSize: s, reduceMotion: reduce),
              key: ValueKey('glow-${square.name}'),
            ),
        for (final MapEntry(key: square, value: decoration)
            in widget.decorations.entries)
          if (position.size.contains(square))
            at(
              square,
              IgnorePointer(child: decoration),
              key: ValueKey('deco-${square.name}'),
            ),
        for (final signal in _signalEffects)
          at(
            signal.square,
            SquareSignalEffect(
              kind: signal.kind,
              reduceMotion: reduce,
              onDone: () => setState(() => _signalEffects.remove(signal)),
            ),
            key: ValueKey('signal-${signal.id}'),
          ),
        if (dragFrom != null && hovered != null)
          at(hovered, const HoverOutline(), key: ValueKey('hover-$hovered')),
        // Coordinates above glows / highlights / effects, below pieces.
        if (_coordinateFontSize(s) case final fontSize?)
          Positioned.fill(
            key: const ValueKey('coordinates'),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: BoardCoordinatesPainter(
                    geometry: geometry,
                    colors: colors,
                    fontSize: fontSize,
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(
          key: const ValueKey('markers'),
          child: MoveMarkers(
            geometry: geometry,
            targets: widget.showMoveMarkers ? _controller.targets : const {},
            captures: widget.showMoveMarkers
                ? _controller.captureTargets
                : const {},
            reduceMotion: reduce,
            pulseToken: _markerPulse,
          ),
        ),
        for (final ghost in _ghosts)
          CaptureGhost(
            key: ValueKey('ghost-${ghost.key}'),
            piece: ghost.piece.piece,
            topLeft: geometry.topLeftOf(ghost.piece.square),
            squareSize: s,
            reduceMotion: reduce,
            onDone: () => setState(() => _ghosts.remove(ghost)),
          ),
        for (final p in pieces) _sprite(p, geometry, pending, dragFrom),
        if (dragFrom != null) _dragLayer(dragFrom, s),
        ..._semanticsGrid(geometry, checkedKings, hidden: pending != null),
        if (pending != null && _policy is AskPromotion)
          Positioned.fill(
            key: const ValueKey('chooser'),
            child: PromotionChooser(
              side: position.sideToMove,
              onChoose: _controller.choosePromotion,
              onCancel: _controller.cancelPromotion,
            ),
          ),
      ],
    );
  }

  double? _coordinateFontSize(double squareSize) {
    if (!widget.showCoordinates || widget.ageMode != AgeMode.junior) {
      return null;
    }
    final base = (11 * squareSize / 46).clamp(8.0, 16.0);
    return MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.3).scale(base);
  }

  Widget _sprite(
    TrackedPiece p,
    BoardGeometry geometry,
    PendingPromotion? pending,
    Square? dragFrom,
  ) {
    final displaySquare = pending != null && pending.from == p.square
        ? pending.to
        : p.square;
    final morph = _morphs[p.id];
    return PieceSprite(
      key: ValueKey('piece-${p.id}'),
      target: geometry.topLeftOf(displaySquare),
      squareSize: geometry.squareSize,
      motion: _motions[p.id],
      hidden: dragFrom == p.square,
      fastForward: _fastForward,
      onLanded: (landing) => _onLanded(p.id, landing),
      child: RepaintBoundary(
        child: PieceVisual(
          piece: p.piece,
          squareSize: geometry.squareSize,
          reduceMotion: _reduceMotion,
          lifted: _controller.selected == p.square && dragFrom == null,
          effect: _effects[p.id],
          morphFrom: morph?.$1,
          morphToken: morph?.$2 ?? 0,
        ),
      ),
    );
  }

  Widget _dragLayer(Square from, double s) {
    final piece = widget.position.pieceAt(from);
    if (piece == null) return const SizedBox.shrink();
    final colors = ChessPawsColors.of(context);
    final costume = CostumeScope.of(context);
    const scale = 1.3;
    return ValueListenableBuilder<Offset?>(
      key: const ValueKey('drag-layer'),
      valueListenable: _dragPoint,
      builder: (context, point, _) {
        if (point == null) return const SizedBox.shrink();
        final size = s * scale;
        return Positioned(
          left: point.dx - size / 2,
          top: point.dy - s * 0.6 - size / 2,
          width: size,
          height: size,
          child: IgnorePointer(
            child: CustomPaint(
              painter: AnimalPiecePainter(
                piece: piece,
                colors: colors,
                lift: 1,
                costume: costume,
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _semanticsGrid(
    BoardGeometry geometry,
    Set<Square> checkedKings, {
    required bool hidden,
  }) {
    if (hidden) return const [];
    final l10n = AppLocalizations.of(context);
    final position = widget.position;
    final selected = _controller.selected;
    final targets = _controller.targets;
    final captures = _controller.captureTargets;
    final last = widget.lastMove;
    return [
      for (final square in geometry.squaresInDisplayOrder)
        () {
          final info = describeSquare(
            l10n: l10n,
            square: square,
            piece: position.pieceAt(square),
            selected: square == selected,
            isTarget: targets.contains(square),
            isCapture: captures.contains(square),
            glowing: widget.glowSquares.contains(square),
            inCheck: checkedKings.contains(square),
            lastMove:
                last != null && (last.from == square || last.to == square),
            movable: _controller.isMovable(square),
            tapMode: widget.tapMode && widget.enabled,
            extras: [?widget.decorationLabels[square]],
          );
          final r = geometry.rectOf(square);
          return Positioned(
            key: ValueKey('sem-${square.name}'),
            left: r.left,
            top: r.top,
            width: r.width,
            height: r.height,
            child: Semantics(
              container: true,
              label: info.label,
              hint: info.hint.isEmpty ? null : info.hint,
              selected: square == selected,
              onTapHint: info.tapHint,
              onTap: () => _controller.tap(square),
              child: const SizedBox.expand(),
            ),
          );
        }(),
    ];
  }
}
