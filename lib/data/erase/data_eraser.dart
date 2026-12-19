import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/db/write_seal.dart' show DataEraseException;

/// Starts the app anew on an empty database: every screen, provider and
/// value in memory goes, and the first launch opens. Provided by `AppRoot`.
final restartAppProvider = Provider<Future<void> Function()>(
  (ref) => throw UnimplementedError('AppRoot provides restartAppProvider'),
);

/// "Delete all data" (D-027, docs/ux/parent_zone.md §8).
class DataEraser {
  const DataEraser(this._db, this._restart);

  final AppDatabase _db;
  final Future<void> Function() _restart;

  /// Deletes everything. From then on the running app cannot store anything:
  /// the only way on is [restart].
  ///
  /// Throws a `DataEraseException` if the deletion did not finish. Some or
  /// all data may be gone then; the app goes on and the call can be
  /// repeated.
  Future<void> eraseAll() => _db.eraseAllData();

  /// Opens the first launch after [eraseAll]. When it completes, the screen
  /// that called it is gone.
  Future<void> restart() => _restart();
}

final dataEraserProvider = Provider<DataEraser>(
  (ref) => DataEraser(
    ref.watch(appDatabaseProvider),
    ref.watch(restartAppProvider),
  ),
);
