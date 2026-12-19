import 'dart:async';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/game/game_session.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_test/flutter_test.dart';

class _Silent implements Opponent {
  @override
  dynamic noSuchMethod(Invocation invocation) => Completer<Move>().future;
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  group('nickname', () {
    for (final (input, stored) in [
      (null, null),
      ('', null),
      ('  \n\t ', null),
      ("-' ’", null),
      ('  Anna   Maria ', 'Anna Maria'),
      ('Ni\nka', 'Ni ka'),
      ('Ni\u0000k\u202Ea\u200B', 'Nika'),
      ('Nika 2019 🦊!', 'Nika'),
      ('Ay 1 ə', 'Ay ə'),
      ("D'Arc-Ğəşй’", "D'Arc-Ğəşй’"),
      ('abcdefghijklmnop', 'abcdefghijkl'),
      ('abcdefghijk lm', 'abcdefghijk'),
      // A letter with a combining mark is one character.
      ('й' * 13, 'й' * 12),
    ]) {
      test('${input?.runes.toList()} is stored as $stored', () {
        expect(normalizeNickname(input), stored);
      });
    }

    test('typing keeps a space that may still be followed by a word', () {
      expect(filterNicknameInput('Anna '), 'Anna ');
      expect(filterNicknameInput('A1!b'), 'Ab');
      expect(filterNicknameInput('й' * 20).characters, hasLength(12));
    });

    test('is saved, removed, and in no text form of the settings', () async {
      final repo = SettingsRepository(db);
      await repo.setNickname('p', ' Nika ');
      final settings = await repo.load('p');
      expect(settings.nickname, 'Nika');
      expect('$settings', isNot(contains('Nika')));
      await repo.setNickname('p', '');
      expect((await repo.load('p')).nickname, isNull);
    });

    test('is not in the error when saving fails', () async {
      await db.customStatement('DROP TABLE profile_settings');
      await expectLater(
        SettingsRepository(db).setNickname('p', 'Nika'),
        throwsA(
          isA<SettingsSaveException>().having(
            (e) => '$e',
            'text',
            isNot(contains('Nika')),
          ),
        ),
      );
    });
  });

  test('the daily limit takes only the offered values', () async {
    final repo = SettingsRepository(db);
    for (final minutes in [...dailyLimitChoices, null]) {
      await repo.setDailyLimit('p', minutes);
      expect((await repo.load('p')).dailyLimitMinutes, minutes);
    }
    for (final minutes in [0, -15, 20, 90]) {
      expect(() => repo.setDailyLimit('p', minutes), throwsArgumentError);
    }
    // A bad value in the file means no limit.
    await db
        .update(db.profileSettings)
        .write(const ProfileSettingsCompanion(dailyLimitMinutes: Value(1)));
    expect((await repo.load('p')).dailyLimitMinutes, isNull);
  });

  group('saved games', () {
    late SavedGamesRepository repo;
    setUp(() => repo = SavedGamesRepository(db));

    Game game(List<String> moves) => Game.fromUci(Position.initial(), moves);

    test('one per opponent and profile', () async {
      await repo.save('p', 'wolf', game(['e2e4', 'e7e5']));
      await repo.save('p', 'bear', game(['d2d4']));
      await repo.save('p', 'wolf', game(['e2e4', 'e7e5', 'g1f3']));
      expect((await repo.load('p', 'wolf'))!.uciMoves, [
        'e2e4',
        'e7e5',
        'g1f3',
      ]);
      expect((await repo.load('p', 'bear'))!.uciMoves, ['d2d4']);
      expect(await repo.load('q', 'wolf'), isNull);
      await repo.clear('p', 'wolf');
      expect(await repo.load('p', 'wolf'), isNull);
      expect(await repo.load('p', 'bear'), isNotNull);
    });

    test('goes on in a GameSession, with the opponent to move', () async {
      await repo.save('p', 'wolf', game(['e2e4']));
      final session = GameSession(
        opponent: _Silent(),
        game: await repo.load('p', 'wolf'),
      );
      expect(session.thinking, isTrue);
      expect(session.canUndo, isTrue);
      session.dispose();
    });

    test('a finished or empty game clears the saved one', () async {
      for (final done in [
        game(['f2f3', 'e7e5', 'g2g4', 'd8h4']),
        game([]),
      ]) {
        await repo.save('p', 'wolf', game(['e2e4']));
        await repo.save('p', 'wolf', done);
        expect(await repo.load('p', 'wolf'), isNull);
      }
    });

    for (final moves in ['e2e5', 'e2e4 xx', '', 'e2e4  e7e5']) {
      test('"$moves" is dropped quietly', () async {
        await db
            .into(db.savedGames)
            .insert(
              SavedGamesCompanion.insert(
                profileId: 'p',
                opponentId: 'wolf',
                moves: moves,
                updatedAt: DateTime(2026),
              ),
            );
        expect(await repo.load('p', 'wolf'), isNull);
        expect(await db.select(db.savedGames).get(), isEmpty);
      });
    }
  });
}
