import 'dart:async';

import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:drift/drift.dart';

/// Global test setup: endless idle loops (stone bounce, breathing) would
/// keep `pumpAndSettle` from settling; tests that check them re-enable.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugDisableIdleLoops = true;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  await testMain();
}
