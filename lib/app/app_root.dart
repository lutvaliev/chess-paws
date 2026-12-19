import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:chess_paws/data/progress/feedback_store.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Holds the database and all providers of the running app, and replaces
/// both when all data is deleted. Nothing of the old app survives that, so
/// nothing can write old data into the new database.
class AppRoot extends StatefulWidget {
  const AppRoot({
    required this.database,
    this.bootSettings,
    this.bootUsage,
    this.openDatabase = AppDatabase.onDevice,
    this.overrides = const [],
    super.key,
  });

  final AppDatabase database;

  /// Read before the first frame; `null` if that failed.
  final StoredSettings? bootSettings;
  final DayUsage? bootUsage;

  /// Opens the next database after a deletion.
  final AppDatabase Function() openDatabase;

  /// More overrides, for tests.
  final List<Override> overrides;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  /// Outlives a deletion: only the gate pause does (parent_zone.md §8).
  late final _gateGuard = GateGuard(_clock(Stopwatch()..start()));

  /// `null` while the app restarts.
  late AppDatabase? _database = widget.database;
  late StoredSettings? _bootSettings = widget.bootSettings;
  late DayUsage? _bootUsage = widget.bootUsage;
  var _run = 0;

  static Duration Function() _clock(Stopwatch watch) =>
      () => watch.elapsed;

  Future<void> _restart() async {
    final old = _database;
    if (old == null) return;
    setState(() => _database = null);
    await WidgetsBinding.instance.endOfFrame;
    try {
      await old.close().timeout(const Duration(seconds: 5));
    } on Object catch (e) {
      debugPrint('Restart: old database not closed: ${e.runtimeType}');
    }
    if (!mounted) return;
    setState(() {
      _database = widget.openDatabase();
      _bootSettings = StoredSettings.defaults;
      _bootUsage = null;
      _run++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final database = _database;
    if (database == null) return const ColoredBox(color: ForestPalette.cream);
    return ProviderScope(
      key: ValueKey(_run),
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        bootSettingsProvider.overrideWithValue(_bootSettings),
        bootUsageProvider.overrideWithValue(_bootUsage),
        gateGuardProvider.overrideWithValue(_gateGuard),
        restartAppProvider.overrideWithValue(_restart),
        ...feedbackStoreOverrides,
        ...widget.overrides,
      ],
      child: const ChessPawsApp(),
    );
  }
}
