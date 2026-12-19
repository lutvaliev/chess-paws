import 'package:chess_paws/l10n/generated/app_localizations.dart';

/// Play time in words; whole minutes, rounded down
/// (docs/ux/parent_zone.md §4.4).
String playTimeText(AppLocalizations l10n, int seconds) {
  if (seconds <= 0) return l10n.timeNone;
  final minutes = seconds ~/ 60;
  if (minutes == 0) return l10n.timeUnderMinute;
  final text = minutes < 60
      ? l10n.timeMinutes(minutes)
      : l10n.timeHoursMinutes(minutes ~/ 60, minutes % 60);
  // The number stays with its unit.
  return text.replaceAll(' ', '\u00A0');
}
