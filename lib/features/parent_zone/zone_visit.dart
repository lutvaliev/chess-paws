import 'package:flutter/widgets.dart';

/// One visit to the parent zone, for its screens
/// (docs/ux/parent_zone.md §2.1).
class ZoneVisit extends InheritedWidget {
  const ZoneVisit({
    required this.appLanguage,
    required this.useAppLanguage,
    required this.leave,
    required super.child,
    super.key,
  });

  /// Language code of the child's app. The zone itself may be shown in the
  /// language picked at the gate.
  final String appLanguage;

  /// The zone follows the app's language from now on.
  final VoidCallback useAppLanguage;

  /// Closes the gate and goes back to the child's screens.
  final VoidCallback leave;

  static ZoneVisit of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ZoneVisit>()!;

  @override
  bool updateShouldNotify(ZoneVisit oldWidget) =>
      oldWidget.appLanguage != appLanguage;
}
