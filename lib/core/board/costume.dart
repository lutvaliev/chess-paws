import 'package:flutter/widgets.dart';

/// Accessories the child's Sun pieces can wear (D-026). The drawings are in
/// `painters/costume_painter.dart`; the rules to earn them are data.
enum Costume {
  scarfRed('scarf_red'),
  hatStraw('hat_straw'),
  hatWizard('hat_wizard'),
  hatWinter('hat_winter'),
  crownFlowers('crown_flowers')
  ;

  const Costume(this.id);

  /// Id in `rewards.json`.
  final String id;

  /// The red of the scarf and of the straw hat's band.
  static const red = Color(0xFFC8413B);

  /// The costume with [id]; `null` (= nothing worn) if unknown or `null`.
  static Costume? byId(String? id) {
    for (final costume in values) {
      if (costume.id == id) return costume;
    }
    return null;
  }
}

/// Dresses the Sun pieces of every `ChessBoard` (with its promotion chooser)
/// below it. Without a scope nothing is worn.
class CostumeScope extends InheritedWidget {
  const CostumeScope({
    required this.costumeId,
    required super.child,
    super.key,
  });

  /// Id from the settings; `null` or unknown = nothing worn.
  final String? costumeId;

  static Costume? of(BuildContext context) => Costume.byId(
    context.dependOnInheritedWidgetOfExactType<CostumeScope>()?.costumeId,
  );

  @override
  bool updateShouldNotify(CostumeScope oldWidget) =>
      oldWidget.costumeId != costumeId;
}
