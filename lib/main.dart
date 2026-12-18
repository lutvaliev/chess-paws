import 'package:chess_paws/app/app.dart';
import 'package:chess_paws/app/app_shell.dart';
import 'package:chess_paws/core/routing/app_restart.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Nunito',
    ], await rootBundle.loadString('assets/fonts/Nunito-OFL.txt'));
  });
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // One database for the whole run: two connections could race each other
  // while the file is created or migrated.
  final db = AppDatabase.onDevice();
  final boot = await _loadBootSettings(db);
  runApp(_Root(db: db, boot: boot));
}

/// Holds the providers. A restart (after "Delete all data") replaces them
/// all, so nothing from before stays in memory; the database stays open.
class _Root extends StatefulWidget {
  const _Root({required this.db, required this.boot});

  final AppDatabase db;
  final StoredSettings? boot;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late StoredSettings? _boot = widget.boot;
  var _key = UniqueKey();

  Future<void> _restart() async {
    final boot = await _loadBootSettings(widget.db);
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
    child: const AppShell(child: ChessPawsApp()),
  );
}

/// Language and first-launch state before the first frame. A broken or very
/// slow database must not keep the app from opening: then the map opens, and
/// an unfinished first launch comes back next time.
Future<StoredSettings?> _loadBootSettings(AppDatabase db) async {
  try {
    return await SettingsRepository(
      db,
    ).load(kDefaultProfileId).timeout(const Duration(seconds: 5));
  } on Object catch (e) {
    debugPrint('Boot settings unavailable: ${e.runtimeType}');
    return null;
  }
}
