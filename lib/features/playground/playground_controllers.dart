import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// Owner-facing playground switches (not a child setting).
@immutable
class PlaygroundSettings {
  const PlaygroundSettings({this.ageOverride, this.showCoordinates = false});

  /// `null` = each board uses its spec default (full game: 6–10, small
  /// boards: 3–5).
  final AgeMode? ageOverride;

  /// Coordinates on the board edge (junior mode only).
  final bool showCoordinates;

  AgeMode ageFor(AgeMode specDefault) => ageOverride ?? specDefault;
}

final playgroundSettingsProvider =
    NotifierProvider<PlaygroundSettingsController, PlaygroundSettings>(
      PlaygroundSettingsController.new,
    );

class PlaygroundSettingsController extends Notifier<PlaygroundSettings> {
  @override
  PlaygroundSettings build() => const PlaygroundSettings();

  void setAgeOverride(AgeMode? mode) => state = PlaygroundSettings(
    ageOverride: mode,
    showCoordinates: state.showCoordinates,
  );

  void toggleCoordinates() => state = PlaygroundSettings(
    ageOverride: state.ageOverride,
    showCoordinates: !state.showCoordinates,
  );
}

/// State of the two-player full game (D-013: `Game`).
@immutable
class FullGameState {
  const FullGameState({
    required this.game,
    this.lastMove,
    this.orientation = BoardOrientation.sunAtBottom,
    this.badgeBounce = 0,
  });

  final Game game;
  final Move? lastMove;
  final BoardOrientation orientation;

  /// Bumped when someone touches a piece out of turn: the active turn badge
  /// bounces.
  final int badgeBounce;

  FullGameState copyWith({
    Game? game,
    Move? lastMove,
    BoardOrientation? orientation,
    int? badgeBounce,
  }) => FullGameState(
    game: game ?? this.game,
    lastMove: lastMove ?? this.lastMove,
    orientation: orientation ?? this.orientation,
    badgeBounce: badgeBounce ?? this.badgeBounce,
  );
}

final NotifierProvider<FullGameController, FullGameState> fullGameProvider =
    NotifierProvider.autoDispose<FullGameController, FullGameState>(
      FullGameController.new,
    );

/// Hotseat game on 8×8 from the standard start position.
class FullGameController extends Notifier<FullGameState> {
  @override
  FullGameState build() => FullGameState(game: Game());

  /// Plays [move] if the game is running and the move is legal.
  void play(Move move) {
    final game = state.game;
    if (game.isOver || !game.position.isLegal(move)) return;
    state = state.copyWith(game: game.play(move), lastMove: move);
  }

  void flip() => state = state.copyWith(orientation: state.orientation.flipped);

  void restart() => state = FullGameState(
    game: Game(),
    orientation: state.orientation,
    badgeBounce: state.badgeBounce,
  );

  void bounceTurnBadge() =>
      state = state.copyWith(badgeBounce: state.badgeBounce + 1);
}

/// The two one-piece sandboxes (no kings, no goal; D-013).
enum SandboxBoard {
  /// 5×5, one Sun Beaver on c3.
  beaver,

  /// 4×4, one Sun Pony on b2 (4 legal jumps).
  pony
  ;

  Position get startPosition => switch (this) {
    beaver => Position.fromPieces(
      size: BoardSize(5, 5),
      pieces: {Square.parse('c3'): Piece.whiteRook},
    ),
    pony => Position.fromPieces(
      size: BoardSize(4, 4),
      pieces: {Square.parse('b2'): Piece.whiteKnight},
    ),
  };
}

@immutable
class SandboxState {
  const SandboxState({required this.position, this.lastMove});

  final Position position;
  final Move? lastMove;
}

final NotifierProviderFamily<SandboxController, SandboxState, SandboxBoard>
sandboxProvider = NotifierProvider.autoDispose
    .family<SandboxController, SandboxState, SandboxBoard>(
      SandboxController.new,
    );

/// One piece moving forever with `Position.playKeepingTurn`.
class SandboxController extends Notifier<SandboxState> {
  SandboxController(this.board);

  final SandboxBoard board;

  @override
  SandboxState build() => SandboxState(position: board.startPosition);

  void play(Move move) {
    if (!state.position.isLegal(move)) return;
    state = SandboxState(
      position: state.position.playKeepingTurn(move),
      lastMove: move,
    );
  }

  void restart() => state = SandboxState(position: board.startPosition);
}
