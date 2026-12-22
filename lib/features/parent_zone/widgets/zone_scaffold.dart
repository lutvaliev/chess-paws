import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/theme/tap_targets.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plain text of the parent zone.
const zoneText = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w600,
  color: ForestPalette.inkSoft,
);
const zoneSmallText = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w600,
  color: ForestPalette.inkSoft,
);
const zoneTitle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w800,
  color: ForestPalette.ink,
);

/// Frame of the gate and of every zone screen: one button top left, the
/// title, and one scrolling column (docs/ux/parent_zone.md §3, §11).
class ZoneScaffold extends ConsumerWidget {
  const ZoneScaffold({
    required this.title,
    required Widget this.child,
    this.onHome,
    this.centered = false,
    super.key,
  }) : itemCount = 0,
       itemBuilder = null;

  /// For long content: builds only the items on the screen.
  const ZoneScaffold.list({
    required this.title,
    required this.itemCount,
    required NullableIndexedWidgetBuilder this.itemBuilder,
    super.key,
  }) : child = null,
       onHome = null,
       centered = false;

  final String title;

  /// `null`: a back arrow to the zone home instead of the house.
  final VoidCallback? onHome;

  /// Short content stands in the middle.
  final bool centered;
  final Widget? child;
  final int itemCount;
  final NullableIndexedWidgetBuilder? itemBuilder;

  static const double _maxWidth = 460;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final onHome = this.onHome;
    final button = IconButton.filledTonal(
      key: ValueKey(onHome == null ? 'zone-back' : 'zone-home'),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(TapTargets.toddler),
      ),
      iconSize: 36,
      tooltip: onHome == null ? l10n.setupBack : l10n.lessonBackToMap,
      onPressed: () {
        ref.read(sfxServiceProvider).play(Sfx.uiTap);
        ref.read(hapticsServiceProvider).play(Haptic.light);
        onHome == null ? Navigator.of(context).pop() : onHome();
      },
      icon: Icon(
        onHome == null ? Icons.arrow_back_rounded : Icons.home_rounded,
      ),
    );
    const style = TextStyle(
      fontSize: 22,
      height: 1.2,
      fontWeight: FontWeight.w800,
      color: ForestPalette.ink,
    );
    final heading = Semantics(
      header: true,
      child: Text(title, textAlign: TextAlign.center, style: style),
    );
    return Scaffold(
      backgroundColor: ForestPalette.cream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: LayoutBuilder(
                builder: (context, c) {
                  final room = c.maxWidth - 2 * TapTargets.toddler;
                  if (longestWordWidth(context, title, style) <= room) {
                    return Row(
                      children: [
                        button,
                        Expanded(child: heading),
                        const SizedBox(width: TapTargets.toddler),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(alignment: Alignment.centerLeft, child: button),
                      heading,
                    ],
                  );
                },
              ),
            ),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final itemBuilder = this.itemBuilder;
    if (itemBuilder != null) {
      return LayoutBuilder(
        builder: (context, c) {
          final side = math.max(20, (c.maxWidth - _maxWidth) / 2).toDouble();
          return ListView.builder(
            padding: EdgeInsets.fromLTRB(side, 8, side, 24),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        },
      );
    }
    return Align(
      alignment: centered ? Alignment.center : Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

/// "Not saved", above the first heading; nothing while [visible] is false.
class SaveError extends StatelessWidget {
  const SaveError({required this.visible, super.key});

  final bool visible;

  @override
  Widget build(BuildContext context) => !visible
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              AppLocalizations.of(context).zoneSaveError,
              key: const ValueKey('zone-save-error'),
              style: zoneText.copyWith(color: ForestPalette.ink),
            ),
          ),
        );
}

/// Saves choices at once and remembers whether the last one failed.
mixin SavesAtOnce<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool saveFailed = false;

  /// Runs [change]. Controls show the stored choice, so after a failure they
  /// are back at it by themselves. Returns whether it was saved.
  Future<bool> save(Future<void> Function() change) async {
    var saved = true;
    try {
      await change();
    } on Object catch (e) {
      debugPrint('Parent zone: not saved: ${e.runtimeType}');
      saved = false;
    }
    showSaved(saved: saved);
    return saved;
  }

  void showSaved({required bool saved}) {
    if (mounted && saveFailed == saved) setState(() => saveFailed = !saved);
  }
}
