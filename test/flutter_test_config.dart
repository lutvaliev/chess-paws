import 'dart:async';
import 'dart:io';

import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Global test setup: endless idle loops (stone bounce, breathing) would
/// keep `pumpAndSettle` from settling; tests that check them re-enable.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugDisableIdleLoops = true;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Goldens are drawn on macOS (D-022); other systems render fonts a little
  // differently, so they get a small tolerance. macOS stays exact (D-027).
  final comparator = goldenFileComparator;
  if (!Platform.isMacOS && comparator is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenComparator(
      comparator.basedir.resolve('flutter_test_config.dart'),
    );
  }
  await testMain();
}

/// A [LocalFileComparator] that accepts up to [tolerance] of the pixels
/// differing.
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile, {this.tolerance = 0.03});

  /// Share of pixels (0–1) that may differ.
  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
