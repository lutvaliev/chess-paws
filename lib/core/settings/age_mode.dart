import 'package:chess_paws/core/theme/tap_targets.dart';

/// The two age modes of the app (PROJECT_BRIEF §2).
enum AgeMode {
  /// "Little ones", ages 3–5: no text, ≥ 64 pt targets, voice everywhere.
  toddler,

  /// "Young chess players", ages 6–10.
  junior
  ;

  /// The mode made for a child of [age] years.
  static AgeMode forAge(int age) => age <= 5 ? toddler : junior;

  /// Minimum tap target for this mode (CLAUDE.md §3.5).
  double get minTapTarget =>
      this == toddler ? TapTargets.toddler : TapTargets.standard;
}
