import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Delete all data" (D-026, D-027): stops the screen-time tracker, the
/// only thing that writes without a screen, then empties every table and
/// rebuilds the database file. Nothing on the device can be restored
/// afterwards. The caller restarts the app (`appRestartProvider`) right
/// after. If the database refuses, counting starts again and the error is
/// passed on.
final eraseAllDataProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    final tracker = ref.read(screenTimeTrackerProvider);
    final wasRunning = tracker.running;
    await tracker.stop();
    try {
      await ref.read(appDatabaseProvider).eraseEverything();
    } on Object {
      if (wasRunning) {
        ref.invalidate(screenTimeTrackerProvider);
        ref.read(screenTimeTrackerProvider).start();
      }
      rethrow;
    }
  },
);
