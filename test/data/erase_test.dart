import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/db/write_seal.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// One row with made-up values, so a future table is filled without
/// touching this test.
Future<void> _fill(AppDatabase db, TableInfo<Table, Object?> table) {
  final columns = table.$columns.where((c) => c.requiredDuringInsert).toList();
  final values = [
    for (final c in columns)
      switch (c.type) {
        DriftSqlType.string => "'x'",
        _ => '1',
      },
  ];
  return db.customStatement(
    'INSERT INTO ${table.actualTableName} '
    '(${columns.map((c) => c.name).join(', ')}) VALUES (${values.join(', ')})',
  );
}

/// Opened like the app does, on a background isolate.
AppDatabase _open(File file, String journal) => AppDatabase(
  NativeDatabase.createInBackground(
    file,
    setup: (raw) => raw.execute('PRAGMA journal_mode = $journal'),
  ),
);

Future<int> _rows(AppDatabase db) async {
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite%'",
      )
      .get();
  var sum = 0;
  for (final t in tables) {
    final count = await db
        .customSelect('SELECT count(*) AS n FROM ${t.read<String>('name')}')
        .getSingle();
    sum += count.read<int>('n');
  }
  return sum;
}

void main() {
  test('clears every table of the schema, then refuses writes', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    for (final table in db.allTables) {
      await _fill(db, table);
    }
    expect(await _rows(db), db.allTables.length);
    await db.eraseAllData();
    expect(await _rows(db), 0);
    await expectLater(
      SettingsRepository(db).setMapGreeted('p'),
      throwsA(isA<DatabaseSealedException>()),
    );
    await expectLater(
      ProgressRepository(
        db,
      ).recordCompletion(profileId: 'p', lessonId: 'x', stars: 1),
      throwsA(isA<DatabaseSealedException>()),
    );
    expect(await _rows(db), 0);
  });

  test('a failure is reported without values; then it works again', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final settings = SettingsRepository(db);
    await settings.setNickname('p', 'Nikaname');
    await db.customStatement(
      'CREATE TRIGGER stop BEFORE DELETE ON profile_settings '
      "BEGIN SELECT RAISE(ABORT, 'Nikaname'); END",
    );
    await ProgressRepository(
      db,
    ).recordCompletion(profileId: 'p', lessonId: 'x', stars: 1);
    await expectLater(
      db.eraseAllData(),
      throwsA(
        isA<DataEraseException>().having(
          (e) => '$e',
          'text',
          isNot(contains('Nikaname')),
        ),
      ),
    );
    expect(await _rows(db), 2, reason: 'all or nothing');
    await settings.setSounds('p', enabled: false);
    await db.customStatement('DROP TRIGGER stop');
    await db.eraseAllData();
    expect(await _rows(db), 0);
  });

  for (final journal in ['delete', 'wal']) {
    test('leaves no trace in the files (journal: $journal), whatever is '
        'still writing', () async {
      final dir = Directory.systemTemp.createTempSync('erase_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/chess_paws.sqlite');
      List<String> traces() {
        final found = <String>[];
        for (final f in dir.listSync().whereType<File>()) {
          final text = latin1.decode(f.readAsBytesSync());
          for (final s in ['Firstname', 'Secondname', 'e2e4', 'bunny_j1']) {
            if (text.contains(s)) found.add('$s in ${f.path}');
          }
        }
        return found;
      }

      final db = _open(file, journal);
      final settings = SettingsRepository(db);
      final usage = ScreenTimeRepository(db);
      final progress = ProgressRepository(db);
      await settings.setNickname('p', 'Firstname');
      await settings.setNickname('p', 'Secondname');
      await SavedGamesRepository(
        db,
      ).save('p', 'wolf', Game.fromUci(Position.initial(), ['e2e4']));
      for (var i = 0; i < 200; i++) {
        await progress.recordCompletion(
          profileId: 'p',
          lessonId: 'bunny_j1_$i',
          stars: 2,
        );
      }
      expect(traces().join(), contains('Secondname'));

      // Writers that began before the deletion or come during it.
      final late = <Future<void>>[];
      void write() => late.add(
        Future.wait([
          settings.setNickname('p', 'Firstname'),
          usage.addSeconds('p', '2026-12-18', 30),
          progress.recordCompletion(
            profileId: 'p',
            lessonId: 'bunny_j1',
            stars: 1,
          ),
        ]).then<void>((_) {}, onError: (_) {}),
      );
      write();
      final writer = Timer.periodic(Duration.zero, (_) => write());
      await db.eraseAllData();
      write();
      writer.cancel();
      await Future.wait(late);
      expect(await _rows(db), 0);
      expect(traces(), isEmpty);
      await db.close();
      expect(traces(), isEmpty);

      final next = _open(file, journal);
      addTearDown(next.close);
      expect(await next.select(next.lessonResults).get(), isEmpty);
      await SettingsRepository(next).setSounds('p', enabled: false);
      expect((await SettingsRepository(next).load('p')).sounds, isFalse);
    });
  }
}
