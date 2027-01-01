import 'dart:async';

import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/tolerant_golden.dart';

/// Global test setup: endless idle loops (stone bounce, breathing) would
/// keep `pumpAndSettle` from settling; tests that check them re-enable.
/// Goldens allow rendering noise between machines.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugDisableIdleLoops = true;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  goldenFileComparator = TolerantGoldenComparator(
    (goldenFileComparator as LocalFileComparator).basedir,
  );
  await testMain();
}
