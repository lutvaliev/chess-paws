/// Kinds of per-square board decorations (docs/content/LESSON_SCHEMA.md
/// §5.3). Pure Dart so the lesson engine can use it without widgets.
enum DecorationKind {
  /// Carrot to collect (`deco.carrot`).
  carrot('carrot'),

  /// Goal flag (`deco.flag`).
  flag('flag'),

  /// Soft tint marking a street / path / area (`deco.highlight`).
  highlight('highlight'),

  /// Engine-made stamp on a square already found (`deco.pawprint`).
  pawprint('pawprint')
  ;

  const DecorationKind(this.id);

  /// Id used in lesson JSON (`"kind": "carrot"`).
  final String id;

  /// Manifest key of the art, e.g. `deco.carrot`.
  String get assetKey => 'deco.$id';

  /// Kinds that content may author (pawprint is engine-generated).
  static const Set<DecorationKind> authorable = {carrot, flag, highlight};

  /// Parses a JSON id, or returns `null`.
  static DecorationKind? tryParse(String id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}
