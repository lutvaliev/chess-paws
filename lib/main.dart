import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    // Errors can quote stored values such as the child's name (D-026,
    // D-027); release builds print only their type.
    FlutterError.onError = (details) =>
        debugPrint('Flutter error: ${details.exception.runtimeType}');
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught error: ${error.runtimeType}');
      return true;
    };
  }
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
  final boot = await loadBootSettings(db);
  runApp(AppRoot(db: db, boot: boot));
}
