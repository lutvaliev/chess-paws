import 'dart:async';

import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DeletionStep { confirm, working, done, failed }

/// "Delete all data" step by step (docs/ux/parent_zone.md §8). It belongs to
/// no widget: hiding the app closes the dialog, but the deletion goes on.
class DataDeletion extends Notifier<DeletionStep> {
  var _watched = false;
  var _missedFailure = false;

  @override
  DeletionStep build() => DeletionStep.confirm;

  /// The dialog opens.
  void begin() {
    _watched = true;
    _missedFailure = false;
    if (state != DeletionStep.working) state = DeletionStep.confirm;
  }

  /// Whether a deletion failed while nobody saw it. Then the dialog opens
  /// with that failure, and this says so only once.
  bool takeMissedFailure() {
    if (!_missedFailure || state != DeletionStep.failed) return false;
    _missedFailure = false;
    return _watched = true;
  }

  /// The dialog is gone, because the app is hidden.
  void unwatch() {
    _watched = false;
    if (state == DeletionStep.done) unawaited(restart());
  }

  Future<void> delete() async {
    if (state == DeletionStep.working || state == DeletionStep.done) return;
    state = DeletionStep.working;
    try {
      await ref.read(dataEraserProvider).eraseAll();
    } on Object catch (e) {
      debugPrint('Delete all data failed: ${e.runtimeType}');
      _missedFailure = !_watched;
      if (ref.mounted) state = DeletionStep.failed;
      return;
    }
    if (!ref.mounted) return;
    state = DeletionStep.done;
    if (!_watched) await restart();
  }

  /// The app starts as if it were new.
  Future<void> restart() => ref.read(dataEraserProvider).restart();
}

final dataDeletionProvider = NotifierProvider<DataDeletion, DeletionStep>(
  DataDeletion.new,
);
