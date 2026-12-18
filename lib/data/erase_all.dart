import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Delete all data" (D-026, D-027): stops the screen-time tracker, the
/// only thing that writes without a screen, then empties every table and
/// rebuilds the database file. Nothing can be restored afterwards. The
/// caller restarts the app (`appRestartProvider`) right after.
final eraseAllDataProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    await ref.read(screenTimeTrackerProvider).stop();
    await ref.read(appDatabaseProvider).eraseEverything();
  },
);
