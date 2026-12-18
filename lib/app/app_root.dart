import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/app_shell.dart';
import 'package:chess_paws/core/routing/app_restart.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the providers. A restart (after "Delete all data") replaces them
/// all, so nothing from before stays in memory; the database stays open.
class AppRoot extends StatefulWidget {
  const AppRoot({
    required this.db,
    required this.boot,
    this.loadBoot = loadBootSettings,
    this.child = const AppShell(child: ChessPawsApp()),
    super.key,
  });

  final AppDatabase db;

  /// Settings read before the first frame.
  final StoredSettings? boot;

  /// Reads the settings again on restart.
  final Future<StoredSettings?> Function(AppDatabase db) loadBoot;

  final Widget child;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  late StoredSettings? _boot = widget.boot;
  var _key = UniqueKey();

  Future<void> _restart() async {
    final boot = await widget.loadBoot(widget.db);
    if (!mounted) return;
    setState(() {
      _boot = boot;
      _key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: _key,
    overrides: [
      appDatabaseProvider.overrideWithValue(widget.db),
      bootSettingsProvider.overrideWithValue(_boot),
      appRestartProvider.overrideWithValue(_restart),
    ],
    child: widget.child,
  );
}

/// Language and first-launch state before the first frame. A broken or very
/// slow database must not keep the app from opening: then the map opens, and
/// an unfinished first launch comes back next time.
Future<StoredSettings?> loadBootSettings(AppDatabase db) async {
  try {
    return await SettingsRepository(
      db,
    ).load(kDefaultProfileId).timeout(const Duration(seconds: 5));
  } on Object catch (e) {
    debugPrint('Boot settings unavailable: ${e.runtimeType}');
    return null;
  }
}
