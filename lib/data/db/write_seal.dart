import 'dart:async';

import 'package:drift/drift.dart';

/// "Delete all data" failed. Holds only the type of the cause: the text of a
/// database error can contain stored values.
class DataEraseException implements Exception {
  const DataEraseException(this.cause);

  final Type cause;

  @override
  String toString() => 'DataEraseException($cause)';
}

/// A write came after all data was deleted.
class DatabaseSealedException implements Exception {
  const DatabaseSealedException();

  @override
  String toString() => 'DatabaseSealedException';
}

/// Refuses writes while the data is being deleted and after that, so that
/// nothing which was still running can store old data again.
class WriteSeal extends QueryInterceptor {
  final _bypass = Object();
  final _running = <Future<void>>{};
  var _closed = false;

  /// Refuses new writes; completes when those already begun are finished.
  /// They could otherwise overtake the deletion in the database's queue.
  Future<void> seal() async {
    _closed = true;
    while (_running.isNotEmpty) {
      await Future.wait(_running.toList());
    }
  }

  /// Accepts writes again.
  void unseal() => _closed = false;

  /// Runs [action], whose writes are always accepted.
  Future<T> bypass<T>(Future<T> Function() action) =>
      runZoned(action, zoneValues: {_bypass: true});

  Future<T> _write<T>(Future<T> Function() run) {
    if (_closed && Zone.current[_bypass] != true) {
      return Future.error(const DatabaseSealedException(), StackTrace.current);
    }
    final result = run();
    final done = result.then<void>((_) {}, onError: (_) {});
    _running.add(done);
    unawaited(done.whenComplete(() => _running.remove(done)));
    return result;
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => _write(() => executor.runBatched(statements));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write(() => executor.runCustom(statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write(() => executor.runInsert(statement, args));

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write(() => executor.runUpdate(statement, args));

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _write(() => executor.runDelete(statement, args));
}
