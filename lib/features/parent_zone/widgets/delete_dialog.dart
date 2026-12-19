import 'dart:async';

import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/wide_button.dart';
import 'package:chess_paws/features/parent_zone/data_deletion.dart';
import 'package:chess_paws/features/parent_zone/widgets/zone_scaffold.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the dialog inside the zone, so a closed gate removes it.
Future<void> showDeleteDialog(BuildContext context) => showDialog<void>(
  context: context,
  useRootNavigator: false,
  builder: (_) => const DeleteDialog(),
);

/// Confirm → working → done or failed (docs/ux/parent_zone.md §8).
class DeleteDialog extends ConsumerStatefulWidget {
  const DeleteDialog({super.key});

  /// A double tap on the button that opened it must not confirm.
  static const calmTime = Duration(milliseconds: 400);

  @override
  ConsumerState<DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends ConsumerState<DeleteDialog> {
  var _calm = true;
  late final Timer _timer;

  DataDeletion get _deletion => ref.read(dataDeletionProvider.notifier);

  @override
  void initState() {
    super.initState();
    _timer = Timer(DeleteDialog.calmTime, () => _calm = false);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _close() {
    if (!_calm) Navigator.of(context).pop();
  }

  void _delete() {
    if (!_calm) unawaited(_deletion.delete());
  }

  void _restart() => unawaited(_deletion.restart());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final step = ref.watch(dataDeletionProvider);
    // Large words need the width more than the edges do.
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    Widget button(
      String key,
      String text,
      VoidCallback onPressed, {
      WideButtonStyle style = WideButtonStyle.main,
      Widget? icon,
      bool autofocus = false,
    }) => WideButton(
      key: ValueKey(key),
      text: text,
      icon: icon,
      style: style,
      fullTextScale: true,
      autofocus: autofocus,
      onPressed: onPressed,
    );
    final content = switch (step) {
      DeletionStep.confirm => [
        ..._words(l10n.deleteTitle, l10n.deleteText),
        button('delete-cancel', l10n.deleteCancel, _close, autofocus: true),
        button(
          'delete-confirm',
          l10n.deleteConfirm,
          _delete,
          style: WideButtonStyle.dangerNow,
          icon: const Icon(Icons.delete_outline_rounded, size: 26),
        ),
      ],
      DeletionStep.working => [
        const Center(child: UhuView(size: 72, thinking: true)),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.deleteWorking,
            textAlign: TextAlign.center,
            style: zoneTitle,
          ),
        ),
      ],
      DeletionStep.done => [
        ..._words(l10n.deleteDoneTitle, l10n.deleteDoneText),
        button('delete-done', l10n.deleteDoneButton, _restart, autofocus: true),
      ],
      DeletionStep.failed => [
        ..._words(l10n.deleteErrorTitle, l10n.deleteErrorText),
        button('delete-retry', l10n.retryButtonLabel, _delete, autofocus: true),
        button(
          'delete-close',
          l10n.deleteErrorClose,
          _close,
          style: WideButtonStyle.secondary,
        ),
      ],
    };
    return PopScope(
      canPop: step == DeletionStep.confirm || step == DeletionStep.failed,
      onPopInvokedWithResult: (didPop, _) {
        // Nothing is left to go back to.
        if (!didPop && step == DeletionStep.done) _restart();
      },
      child: Dialog(
        key: ValueKey('deletion-${step.name}'),
        backgroundColor: ForestPalette.cream,
        surfaceTintColor: Colors.transparent,
        insetPadding: EdgeInsets.all(large ? 10 : 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(large ? 12 : 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: content,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _words(String title, String text) => [
    Semantics(
      header: true,
      liveRegion: true,
      child: Text(title, style: zoneTitle.copyWith(fontSize: 20)),
    ),
    Text(text, style: zoneText),
  ];
}
