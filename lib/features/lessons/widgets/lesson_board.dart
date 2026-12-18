import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/lessons/engine/lesson_engine.dart';
import 'package:chess_paws/features/lessons/lesson_controller.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The shared [ChessBoard] configured from a [LessonState]
/// (LESSON_SCHEMA §5, §7, §10). All events go to the [LessonController].
class LessonBoard extends ConsumerWidget {
  const LessonBoard({
    required this.controller,
    required this.state,
    required this.mode,
    this.position,
    super.key,
  });

  final LessonController controller;
  final LessonState state;
  final AgeMode mode;

  /// The position to show; defaults to [LessonState.position].
  final Position? position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = this.position ?? state.position;
    if (position == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = ChessPawsColors.of(context);
    final pawColor = switch (state.pawprintSide) {
      Side.white => colors.sunScarf,
      Side.black => colors.moonFur,
      null => BoardDecoration.defaultPawColor,
    };
    final cursor = state.demoCursor;
    final squares = {...state.decorations.keys, ?cursor};
    final decorations = <Square, Widget>{
      for (final square in squares)
        square: _SquareDecoration(
          kinds: state.decorations[square] ?? const [],
          pawColor: pawColor,
          cursor: square == cursor,
        ),
    };
    final labels = <Square, String>{};
    for (final MapEntry(key: square, value: kinds)
        in state.decorations.entries) {
      final label = _label(l10n, kinds);
      if (label != null) labels[square] = label;
    }
    final interaction = state.interaction;
    final promotion = state.promotion.pieceType;
    // In the `board` chapter Uhu describes the meadow's colors (D-026).
    final themeId = controller.lesson.chapterId == 'board'
        ? kDefaultBoardTheme
        : ref.watch(boardThemeProvider);
    return BoardThemeScope(
      themeId: themeId,
      child: ChessBoard(
        position: position,
        lastMove: state.lastMove,
        orientation: state.orientation == TaskOrientation.moonAtBottom
            ? BoardOrientation.moonAtBottom
            : BoardOrientation.sunAtBottom,
        interactiveSides: interaction == BoardInteraction.move
            ? (position.sideToMove == Side.white
                  ? InteractiveSides.sun
                  : InteractiveSides.moon)
            : InteractiveSides.none,
        ageMode: mode,
        showCoordinates: state.showCoordinates,
        glowSquares: state.glowSquares,
        decorations: decorations,
        decorationLabels: labels,
        promotionPolicy: promotion == null ? null : FixedPromotion(promotion),
        enabled: state.boardEnabled,
        tapMode: interaction == BoardInteraction.tap,
        onSquareTap: controller.onSquareTap,
        onMove: controller.onMove,
        onIllegalAttempt: controller.onIllegalAttempt,
        onPieceHasNoMoves: controller.onPieceHasNoMoves,
        onMoveAnimationEnd: controller.onMoveAnimationEnd,
        acceptMove: state.acceptMove,
        movableSquares: state.movableSquares,
        signals: controller.signals,
      ),
    );
  }

  static String? _label(AppLocalizations l10n, List<DecorationKind> kinds) {
    final words = [
      for (final k in kinds)
        switch (k) {
          DecorationKind.carrot => l10n.lessonDecorCarrot,
          DecorationKind.flag => l10n.lessonDecorFlag,
          DecorationKind.pawprint => l10n.lessonDecorFound,
          DecorationKind.highlight => null,
        },
    ].nonNulls;
    return words.isEmpty ? null : words.join(', ');
  }
}

/// Decorations of one square plus the demo paw cursor (lesson.md §5.6).
class _SquareDecoration extends StatelessWidget {
  const _SquareDecoration({
    required this.kinds,
    required this.pawColor,
    required this.cursor,
  });

  final List<DecorationKind> kinds;
  final Color pawColor;
  final bool cursor;

  @override
  Widget build(BuildContext context) {
    if (!cursor) return BoardDecoration(kinds: kinds, pawColor: pawColor);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (kinds.isNotEmpty) BoardDecoration(kinds: kinds, pawColor: pawColor),
        const DemoPawCursor(key: ValueKey('demo-cursor')),
      ],
    );
  }
}

/// The white paw that "taps" during a demonstration: appears on the square
/// with a small press (reduced motion: a 150 ms fade).
class DemoPawCursor extends StatelessWidget {
  const DemoPawCursor({super.key});

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduced ? 150 : 300),
          curve: Curves.easeOut,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.scale(
              scale: reduced ? 1 : 1.3 - 0.3 * t,
              child: child,
            ),
          ),
          child: const FractionallySizedBox(
            widthFactor: 0.4,
            heightFactor: 0.4,
            alignment: Alignment(0.5, 0.5),
            child: CustomPaint(painter: _PawCursorPainter()),
          ),
        ),
      ),
    );
  }
}

class _PawCursorPainter extends CustomPainter {
  const _PawCursorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final shadow = Paint()..color = const Color(0x33000000);
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final ink = Paint()
      ..color = ForestPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final pad = Rect.fromCenter(
      center: c + Offset(0, s * 0.16),
      width: s * 0.56,
      height: s * 0.46,
    );
    canvas
      ..drawOval(pad.shift(const Offset(1.5, 2.5)), shadow)
      ..drawOval(pad, white)
      ..drawOval(pad, ink);
    const toes = [(-0.33, -0.1), (-0.12, -0.32), (0.12, -0.32), (0.33, -0.1)];
    for (final (dx, dy) in toes) {
      final toe = Rect.fromCenter(
        center: c + Offset(s * dx, s * dy),
        width: s * 0.2,
        height: s * 0.26,
      );
      canvas
        ..drawOval(toe, white)
        ..drawOval(toe, ink);
    }
  }

  @override
  bool shouldRepaint(_PawCursorPainter oldDelegate) => false;
}
