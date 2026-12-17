import 'package:chess_paws/data/db/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's database. Tests override it with [AppDatabase.inMemory].
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.onDevice();
  ref.onDispose(db.close);
  return db;
});
