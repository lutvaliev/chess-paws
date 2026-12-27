/// How the pieces look (D-036); rules, squares and teams are the same. Pure
/// Dart, because lesson content names a set.
enum PieceSet {
  /// The forest animals: everywhere unless asked otherwise.
  animals,

  /// The shapes and names of a real chess set.
  classic
  ;

  /// The other set.
  PieceSet get other => this == animals ? classic : animals;
}
