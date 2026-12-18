import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the app over with fresh state: every provider is rebuilt and the
/// first screen is chosen again. Set by `main`; `null` in tests, where the
/// caller navigates instead.
final appRestartProvider = Provider<Future<void> Function()?>((ref) => null);
