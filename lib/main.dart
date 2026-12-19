import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final (settings, usage) = await _loadBoot(db);
  runApp(AppRoot(database: db, bootSettings: settings, bootUsage: usage));
}

/// Language, first-launch state and today's play time before the first frame.
/// A broken or very slow database must not keep the app from opening: then
/// the map opens, and an unfinished first launch comes back next time.
Future<(StoredSettings?, DayUsage?)> _loadBoot(AppDatabase db) async {
  try {
    return await (
      SettingsRepository(db).load(kDefaultProfileId),
      ScreenTimeRepository(
        db,
      ).load(kDefaultProfileId, calendarDay(DateTime.now())),
    ).wait.timeout(const Duration(seconds: 5));
  } on Object catch (e) {
    debugPrint('Boot settings unavailable: ${e.runtimeType}');
    return (null, null);
  }
}
