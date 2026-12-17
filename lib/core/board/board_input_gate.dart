import 'package:flutter/widgets.dart';

/// Lets an ancestor switch off touch input for the `ChessBoard`s below it
/// without rebuilding them, e.g. the outgoing board of a flip crossfade: a
/// finger that is still down on it must not be able to make a move.
class BoardInputGate extends InheritedWidget {
  const BoardInputGate({
    required this.enabled,
    required super.child,
    super.key,
  });

  final bool enabled;

  /// Whether boards under [context] may take input (default `true`).
  static bool allows(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoardInputGate>()?.enabled ??
      true;

  @override
  bool updateShouldNotify(BoardInputGate oldWidget) =>
      oldWidget.enabled != enabled;
}
