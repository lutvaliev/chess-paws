import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Languages the app ships with (CLAUDE.md §1). Order matters only for
/// display in pickers.
const supportedAppLocales = <Locale>[Locale('az'), Locale('ru'), Locale('en')];

/// Used when nothing on the device matches a supported language.
const fallbackAppLocale = Locale('en');

/// Picks the app language from the device's preferred languages.
///
/// Walks the user's languages in priority order and returns the first one we
/// support. If none match directly, a related language may map to one we
/// support (see [_relatedSupportedLanguage]). Otherwise English.
Locale resolveAppLocale(List<Locale>? preferred) {
  final languages = preferred ?? const <Locale>[];

  for (final locale in languages) {
    final match = _supportedByLanguage(locale.languageCode);
    if (match != null) return match;
  }

  for (final locale in languages) {
    final related = _relatedSupportedLanguage(locale.languageCode);
    if (related != null) {
      final match = _supportedByLanguage(related);
      if (match != null) return match;
    }
  }

  return fallbackAppLocale;
}

Locale? _supportedByLanguage(String languageCode) {
  for (final supported in supportedAppLocales) {
    if (supported.languageCode == languageCode) return supported;
  }
  return null;
}

/// For a device language we do NOT ship, returns the language code of a
/// supported language the child most likely understands, or `null` to keep
/// looking (and finally fall back to English).
///
/// Only close, uncontroversial pairs are mapped; everything else gets
/// English. A parent can always switch the language manually.
String? _relatedSupportedLanguage(String languageCode) {
  return switch (languageCode) {
    // Oghuz Turkic languages, mutually intelligible with Azerbaijani.
    'tr' || 'tk' => 'az',
    // Countries where Russian is widely used by families and schools.
    'be' || 'kk' || 'ky' || 'tg' => 'ru',
    _ => null,
  };
}

/// Language chosen by a parent in the parent zone; `null` = follow the device.
///
/// In-memory for now; persisted with the profile settings in a later stage.
final localeOverrideProvider = NotifierProvider<LocaleOverride, Locale?>(
  LocaleOverride.new,
);

class LocaleOverride extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  // A plain setter would read better, but Riverpod notifiers expose
  // intent-named methods by convention.
  // ignore: use_setters_to_change_properties
  void set(Locale? locale) => state = locale;
}
