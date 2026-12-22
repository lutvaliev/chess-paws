import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/board/board_semantics.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Choices shared by the first launch and the parent area: language, age
/// mode and the child's animal. They only report taps; saving is the
/// screen's job.

/// A card of a "pick one" group. The chosen one is gold and has a check
/// mark (never color alone).
class ChoiceCard extends ConsumerWidget {
  const ChoiceCard({
    required this.selected,
    required this.label,
    required this.onTap,
    required this.child,
    this.words = const [],
    this.minHeight = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
    super.key,
  });

  final bool selected;

  /// Screen-reader label.
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;

  /// The texts in [child]. If one of their words is too long for the space
  /// beside the check mark, they all stand below it, and no word is broken.
  final List<(String, TextStyle)> words;
  final double minHeight;

  EdgeInsets _paddingFor(BuildContext context, double width) {
    final room = width - padding.horizontal;
    final fits = words.every(
      (w) => longestWordWidth(context, w.$1, w.$2) <= room,
    );
    return fits ? padding : const EdgeInsets.fromLTRB(8, 28, 8, 12);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void tap() {
      ref.read(sfxServiceProvider).play(Sfx.uiTap);
      ref.read(hapticsServiceProvider).play(Haptic.light);
      onTap();
    }

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: selected ? ForestPalette.gold : ForestPalette.sage,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? ForestPalette.goldEdge : ForestPalette.cardEdge,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Center(
                  heightFactor: 1,
                  child: words.isEmpty
                      ? Padding(padding: padding, child: child)
                      : LayoutBuilder(
                          builder: (context, c) => Padding(
                            padding: _paddingFor(context, c.maxWidth),
                            child: child,
                          ),
                        ),
                ),
              ),
              if (selected)
                const Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: ForestPalette.playGreen,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section heading of a choice group.
class ChoiceHeading extends StatelessWidget {
  const ChoiceHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: ForestPalette.ink,
        ),
      ),
    ),
  );
}

/// Code and own name of every app language.
List<(String, String)> languageNames(AppLocalizations l10n) => [
  ('az', l10n.languageAz),
  ('ru', l10n.languageRu),
  ('en', l10n.languageEn),
];

/// The three app languages, each by its own name.
class LanguageChoice extends StatelessWidget {
  const LanguageChoice({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Language code in use.
  final String selected;
  final ValueChanged<String> onSelected;

  static const _style = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: ForestPalette.ink,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (code, name) in languageNames(l10n))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceCard(
              key: ValueKey('language-$code'),
              selected: selected == code,
              label: name,
              onTap: () => onSelected(code),
              words: [(name, _style)],
              child: Text(name, textAlign: TextAlign.center, style: _style),
            ),
          ),
      ],
    );
  }
}

/// The two age modes with a line about each.
class AgeChoice extends StatelessWidget {
  const AgeChoice({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// `null`: nothing picked yet.
  final AgeMode? selected;
  final ValueChanged<AgeMode> onSelected;

  static const _titleStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: ForestPalette.ink,
  );
  static const _hintStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: ForestPalette.inkSoft,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (mode, title, hint) in [
          (
            AgeMode.toddler,
            l10n.playgroundAgeToddler,
            l10n.setupAgeToddlerHint,
          ),
          (AgeMode.junior, l10n.playgroundAgeJunior, l10n.setupAgeJuniorHint),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceCard(
              key: ValueKey('age-${mode.name}'),
              selected: selected == mode,
              label: '$title. $hint',
              onTap: () => onSelected(mode),
              words: [(title, _titleStyle), (hint, _hintStyle)],
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: _titleStyle,
                  ),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: _hintStyle,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Six animals, two per row; names only where reading is expected. One per
/// row when a name would break inside a word.
class AnimalChoice extends StatelessWidget {
  const AnimalChoice({
    required this.selected,
    required this.onSelected,
    required this.showNames,
    super.key,
  });

  final ForestAnimal? selected;
  final ValueChanged<ForestAnimal> onSelected;
  final bool showNames;

  static const double _cardPadding = 4;
  static const _nameStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: ForestPalette.ink,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget card(ForestAnimal animal) {
      final name = animalName(l10n, animal.piece.type);
      return ChoiceCard(
        key: ValueKey('animal-${animal.name}'),
        selected: selected == animal,
        label: name,
        onTap: () => onSelected(animal),
        // The check mark sits beside the picture, the name below it.
        padding: const EdgeInsets.symmetric(
          horizontal: _cardPadding,
          vertical: 10,
        ),
        child: Column(
          children: [
            AnimalPiece(piece: animal.piece, size: showNames ? 64 : 80),
            if (showNames)
              Text(name, textAlign: TextAlign.center, style: _nameStyle),
          ],
        ),
      );
    }

    const all = ForestAnimal.values;
    Widget column() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final animal in all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: card(animal),
          ),
      ],
    );
    Widget pairs() => Column(
      children: [
        for (var i = 0; i < all.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(child: card(all[i])),
                const SizedBox(width: 10),
                Expanded(child: card(all[i + 1])),
              ],
            ),
          ),
      ],
    );
    if (!showNames) return pairs();
    return LayoutBuilder(
      builder: (context, c) {
        final room = (c.maxWidth - 10) / 2 - 2 * _cardPadding;
        final fits = all.every(
          (a) =>
              longestWordWidth(
                context,
                animalName(l10n, a.piece.type),
                _nameStyle,
              ) <=
              room,
        );
        return fits ? pairs() : column();
      },
    );
  }
}

/// Width of the longest word of [text] as shown in [context]. A zero-width
/// space parts words too.
double longestWordWidth(BuildContext context, String text, TextStyle style) {
  final full = DefaultTextStyle.of(context).style.merge(style);
  final scaler = MediaQuery.textScalerOf(context);
  var longest = 0.0;
  for (final word in text.split(RegExp('[ \u200B]'))) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: full),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    longest = math.max(longest, painter.width);
    painter.dispose();
  }
  return longest;
}
