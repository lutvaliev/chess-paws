import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One button that opens a screen of the zone (docs/ux/parent_zone.md §3).
class ZoneRowCard extends ConsumerWidget {
  const ZoneRowCard({
    required this.icon,
    required this.title,
    required this.onTap,
    this.detail,
    this.label,
    super.key,
  });

  final Widget icon;
  final String title;

  /// Second line; left out while it is unknown.
  final String? detail;

  /// Screen-reader label instead of the title.
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = this.detail;
    void tap() {
      ref.read(sfxServiceProvider).play(Sfx.uiTap);
      ref.read(hapticsServiceProvider).play(Haptic.light);
      onTap();
    }

    final tile = Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ForestPalette.sage,
        borderRadius: BorderRadius.circular(14),
      ),
      child: IconTheme(
        data: const IconThemeData(size: 26, color: ForestPalette.ink),
        child: icon,
      ),
    );
    const chevron = Icon(
      Icons.chevron_right_rounded,
      size: 24,
      color: ForestPalette.inkSoft,
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: zoneTitle),
        if (detail != null) Text(detail, style: zoneSmallText),
      ],
    );
    return Semantics(
      button: true,
      label: [label ?? title, ?detail].join(', '),
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: ForestPalette.bubble,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ForestPalette.cardEdge, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, c) {
                  final room = c.maxWidth - 48 - 12 - 8 - 24;
                  final fits =
                      longestWordWidth(context, title, zoneTitle) <= room &&
                      (detail == null ||
                          longestWordWidth(context, detail, zoneSmallText) <=
                              room);
                  if (fits) {
                    return Row(
                      children: [
                        tile,
                        const SizedBox(width: 12),
                        Expanded(child: words),
                        const SizedBox(width: 8),
                        chevron,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [tile, const Spacer(), chevron]),
                      const SizedBox(height: 8),
                      // Only a long nickname in very large text.
                      if (longestWordWidth(context, title, zoneTitle) >
                          c.maxWidth)
                        FittedBox(fit: BoxFit.scaleDown, child: words)
                      else
                        words,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
