import 'dart:math' as math;

import 'package:chess_paws/l10n/generated/app_localizations.dart';

/// The question of the parental gate (PROJECT_BRIEF §3.6): a two-digit
/// number shown in words, to be typed in digits. A child who cannot read
/// yet cannot pass by accident. This is a gate, not authentication.
class GateChallenge {
  GateChallenge({math.Random? random}) : _random = random ?? math.Random() {
    next();
  }

  final math.Random _random;
  var _number = 0;

  /// 21–99 without round tens, so there are always two words.
  int get number => _number;

  /// Picks another number (never the same twice in a row).
  void next() {
    final before = _number;
    do {
      _number = (2 + _random.nextInt(8)) * 10 + 1 + _random.nextInt(9);
    } while (_number == before);
  }

  /// The number in words, in the app's language.
  String words(AppLocalizations l10n) => l10n.numberTwoDigit(
    l10n.numberTens('n${_number ~/ 10}'),
    l10n.numberOnes('n${_number % 10}'),
  );

  bool accepts(String digits) => int.tryParse(digits) == _number;
}
