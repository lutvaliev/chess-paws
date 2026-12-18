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
    this.padding = const EdgeInsets.all(12),
    super.key,
  });

  final bool selected;

  /// Screen-reader label.
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;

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
              Padding(padding: padding, child: child),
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
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ForestPalette.ink,
                ),
              ),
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
              child: Column(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ForestPalette.ink,
                    ),
                  ),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ForestPalette.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Six animals, two per row; names only where reading is expected.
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Column(
          children: [
            AnimalPiece(piece: animal.piece, size: showNames ? 64 : 80),
            if (showNames)
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ForestPalette.ink,
                ),
              ),
          ],
        ),
      );
    }

    const all = ForestAnimal.values;
    return Column(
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
  }
}
