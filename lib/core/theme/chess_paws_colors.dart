import 'package:flutter/material.dart';

/// Brand colors of the forest world, available via
/// `Theme.of(context).extension<ChessPawsColors>()!` (or [ChessPawsColors.of]).
///
/// Teams are never distinguished by color alone: widgets must also show the
/// team accessory (sun / moon), see PROJECT_BRIEF §1.
///
/// UI tokens ([sunTeam], [moonTeam]) are for badges and buttons. Piece tokens
/// (`*Fur`, `*Muzzle`, `*Scarf`, `*Badge`) put Sun pieces clearly light and
/// Moon pieces clearly dark so teams read in grayscale (docs/ux/board.md §3.1).
@immutable
class ChessPawsColors extends ThemeExtension<ChessPawsColors> {
  const ChessPawsColors({
    required this.sunTeam,
    required this.moonTeam,
    required this.lightSquare,
    required this.darkSquare,
    required this.hint,
    required this.pieceOutline,
    required this.sunFur,
    required this.sunMuzzle,
    required this.sunScarf,
    required this.sunBadge,
    required this.moonFur,
    required this.moonMuzzle,
    required this.moonScarf,
    required this.moonBadge,
    required this.coordinate,
    required this.moveDot,
    required this.selection,
    required this.selectionBorder,
    required this.lastMove,
    required this.checkHalo,
    required this.boardFrame,
  });

  /// Default forest-glade palette; also the `meadow` board theme.
  static const glade = ChessPawsColors(
    sunTeam: Color(0xFFF2A33A),
    moonTeam: Color(0xFF6B5BD6),
    lightSquare: Color(0xFFF3EBCB),
    darkSquare: Color(0xFF8DB46A),
    hint: Color(0xFFFFE066),
    pieceOutline: Color(0xFF3A2E2A),
    sunFur: Color(0xFFFFC861),
    sunMuzzle: Color(0xFFFFF3D6),
    sunScarf: Color(0xFFE07A1F),
    sunBadge: Color(0xFFFFE066),
    moonFur: Color(0xFF5B4BC4),
    moonMuzzle: Color(0xFFCFC8FF),
    moonScarf: Color(0xFF2E2670),
    moonBadge: Color(0xFFF4EFD8),
    coordinate: Color(0xFF29431A),
    moveDot: Color(0xA62F4A1F), // #2F4A1F @ 65 %
    selection: Color(0xCCFFE066), // hint @ 80 %
    selectionBorder: Color(0xFFE0A800),
    lastMove: Color(0x66FFD27A), // #FFD27A @ 40 %
    checkHalo: Color(0xFFFF8A65),
    boardFrame: Color(0xFFB07A4A),
  );

  /// Snowy board (docs/ux/rewards.md §7.5). Only the board tokens differ.
  static final ChessPawsColors winter = glade.copyWith(
    lightSquare: const Color(0xFFF5F9FC),
    darkSquare: const Color(0xFF90B6CC),
    coordinate: const Color(0xFF1E3F57),
    moveDot: const Color(0xA61E3F57),
    lastMove: const Color(0x8CFFC45C), // 55 %
    selectionBorder: const Color(0xFF8A5A00),
    boardFrame: const Color(0xFF6B7F95),
  );

  /// Reed-green board.
  static final ChessPawsColors swamp = glade.copyWith(
    lightSquare: const Color(0xFFEAF0BE),
    darkSquare: const Color(0xFF88B2A4),
    coordinate: const Color(0xFF1F3F38),
    moveDot: const Color(0xA61F3F38),
    lastMove: const Color(0x8CFFC45C), // 55 %
    selectionBorder: const Color(0xFF8A5A00),
    boardFrame: const Color(0xFF5F6B3C),
  );

  /// Every board theme by its id in `rewards.json`.
  static final Map<String, ChessPawsColors> boardThemes = Map.unmodifiable({
    'meadow': glade,
    'winter': winter,
    'swamp': swamp,
  });

  /// The colors of board theme [id]; unknown or `null` = meadow.
  static ChessPawsColors boardTheme(String? id) => boardThemes[id] ?? glade;

  /// The palette of the nearest theme, or [glade] if the theme has none.
  static ChessPawsColors of(BuildContext context) =>
      Theme.of(context).extension<ChessPawsColors>() ?? glade;

  /// Warm golden-orange team ("white") — UI badges and buttons.
  final Color sunTeam;

  /// Blue-violet team ("black") — UI badges and buttons.
  final Color moonTeam;

  final Color lightSquare;
  final Color darkSquare;

  /// Highlight for "the right square" hints and the glow.
  final Color hint;

  /// One outline color for all pieces, also eyes.
  final Color pieceOutline;
  final Color sunFur;
  final Color sunMuzzle;
  final Color sunScarf;
  final Color sunBadge;
  final Color moonFur;
  final Color moonMuzzle;
  final Color moonScarf;
  final Color moonBadge;

  /// Coordinate labels on the board edge.
  final Color coordinate;

  /// Legal-move dot and capture ring (drawn with a [lightSquare] rim).
  final Color moveDot;

  /// Selected-square fill.
  final Color selection;

  /// Selected-square inner border and drag-hover outline.
  final Color selectionBorder;

  /// Tint of the last move's from + to squares.
  final Color lastMove;

  /// Centre color of the radial halo under a king in check.
  final Color checkHalo;

  /// Wooden board frame.
  final Color boardFrame;

  @override
  ChessPawsColors copyWith({
    Color? sunTeam,
    Color? moonTeam,
    Color? lightSquare,
    Color? darkSquare,
    Color? hint,
    Color? pieceOutline,
    Color? sunFur,
    Color? sunMuzzle,
    Color? sunScarf,
    Color? sunBadge,
    Color? moonFur,
    Color? moonMuzzle,
    Color? moonScarf,
    Color? moonBadge,
    Color? coordinate,
    Color? moveDot,
    Color? selection,
    Color? selectionBorder,
    Color? lastMove,
    Color? checkHalo,
    Color? boardFrame,
  }) {
    return ChessPawsColors(
      sunTeam: sunTeam ?? this.sunTeam,
      moonTeam: moonTeam ?? this.moonTeam,
      lightSquare: lightSquare ?? this.lightSquare,
      darkSquare: darkSquare ?? this.darkSquare,
      hint: hint ?? this.hint,
      pieceOutline: pieceOutline ?? this.pieceOutline,
      sunFur: sunFur ?? this.sunFur,
      sunMuzzle: sunMuzzle ?? this.sunMuzzle,
      sunScarf: sunScarf ?? this.sunScarf,
      sunBadge: sunBadge ?? this.sunBadge,
      moonFur: moonFur ?? this.moonFur,
      moonMuzzle: moonMuzzle ?? this.moonMuzzle,
      moonScarf: moonScarf ?? this.moonScarf,
      moonBadge: moonBadge ?? this.moonBadge,
      coordinate: coordinate ?? this.coordinate,
      moveDot: moveDot ?? this.moveDot,
      selection: selection ?? this.selection,
      selectionBorder: selectionBorder ?? this.selectionBorder,
      lastMove: lastMove ?? this.lastMove,
      checkHalo: checkHalo ?? this.checkHalo,
      boardFrame: boardFrame ?? this.boardFrame,
    );
  }

  @override
  ChessPawsColors lerp(ChessPawsColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ChessPawsColors(
      sunTeam: l(sunTeam, other.sunTeam),
      moonTeam: l(moonTeam, other.moonTeam),
      lightSquare: l(lightSquare, other.lightSquare),
      darkSquare: l(darkSquare, other.darkSquare),
      hint: l(hint, other.hint),
      pieceOutline: l(pieceOutline, other.pieceOutline),
      sunFur: l(sunFur, other.sunFur),
      sunMuzzle: l(sunMuzzle, other.sunMuzzle),
      sunScarf: l(sunScarf, other.sunScarf),
      sunBadge: l(sunBadge, other.sunBadge),
      moonFur: l(moonFur, other.moonFur),
      moonMuzzle: l(moonMuzzle, other.moonMuzzle),
      moonScarf: l(moonScarf, other.moonScarf),
      moonBadge: l(moonBadge, other.moonBadge),
      coordinate: l(coordinate, other.coordinate),
      moveDot: l(moveDot, other.moveDot),
      selection: l(selection, other.selection),
      selectionBorder: l(selectionBorder, other.selectionBorder),
      lastMove: l(lastMove, other.lastMove),
      checkHalo: l(checkHalo, other.checkHalo),
      boardFrame: l(boardFrame, other.boardFrame),
    );
  }
}
