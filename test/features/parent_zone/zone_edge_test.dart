import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/data/screen_time/screen_time_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

/// Storage that takes a moment, as on a phone.
class _Slow extends ScreenTimeRepository {
  _Slow(super._db);

  bool isSlow = false;

  @override
  Future<DayUsage> setLimit(String profileId, String day, int? minutes) async {
    if (isSlow) await Future<void>.delayed(const Duration(milliseconds: 300));
    return super.setLimit(profileId, day, minutes);
  }
}

/// What a grown-up (or a child who got in) can do wrong in the zone.
void main() {
  late AppHarness app;

  Finder key(String name) => find.byKey(ValueKey(name));

  StoredSettings stored() =>
      app.container.read(storedSettingsProvider).requireValue;

  String shown(WidgetTester tester) =>
      tester.widget<TextField>(key('nickname')).controller!.text;

  Future<void> forbidChanges(String table) async {
    final db = app.container.read(appDatabaseProvider);
    for (final what in ['INSERT', 'UPDATE']) {
      await db.customStatement(
        'CREATE TRIGGER no_$what BEFORE $what ON $table '
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
    }
  }

  group('nickname', () {
    test('no sign is left over from an emoji', () {
      for (final input in [
        'Nika❤️',
        'Nika1️⃣',
        'Nika👨‍👩‍👧',
        'Nika🇦🇿',
        'Nika👍🏽',
      ]) {
        expect(
          normalizeNickname(input),
          'Nika',
          reason: input.runes.map((r) => r.toRadixString(16)).join(' '),
        );
      }
    });

    test('12 letters as a person counts them, also with separate marks', () {
      const marked = 'й'; // и + breve
      expect(normalizeNickname(marked * 12), marked * 12);
      expect(normalizeNickname(marked * 13), marked * 12);
      for (final name in ['Əliağa', 'Şəhrizad', 'Юлий', "Д'Артаньян"]) {
        expect(normalizeNickname(name), name);
      }
    });

    testWidgets('Done while the keyboard still composes a digit', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      await app.openZone(AppRoutes.grownUpsProfile);
      await tester.showKeyboard(key('nickname'));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '2019',
          selection: TextSelection.collapsed(offset: 4),
          composing: TextRange(start: 0, end: 4),
        ),
      );
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.advance(0.3);
      expect(stored().nickname, isNull);
      expect(shown(tester), isEmpty, reason: 'shows what is stored');
    });
  });

  group('time limit', () {
    testWidgets('a second choice before the first is saved wins', (
      tester,
    ) async {
      late _Slow repository;
      app = AppHarness(tester);
      await app.boot(
        overrides: [
          screenTimeRepositoryProvider.overrideWith(
            (ref) => repository = _Slow(ref.watch(appDatabaseProvider)),
          ),
        ],
      );
      await app.openZone(AppRoutes.grownUpsTime);
      repository.isSlow = true;
      await tester.ensureVisible(key('limit-15'));
      await tester.pump();
      await tester.tap(key('limit-15'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(key('limit-none'));
      await app.advance(2);
      expect(stored().dailyLimitMinutes, isNull);
      expect(app.container.read(screenTimeProvider).limitMinutes, isNull);
    });

    testWidgets('more time cannot be saved: said in the card, still up', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot(limit: 15, playedSeconds: 16 * 60);
      await app.openZone();
      await forbidChanges('screen_time_days');
      for (final button in ['time-add', 'time-lift']) {
        await app.tap(button);
        await app.advance(1);
        expect(
          find.descendant(
            of: key('today-card'),
            matching: key('zone-save-error'),
          ),
          findsOneWidget,
          reason: button,
        );
        expect(find.text('Today’s play time is up'), findsOneWidget);
      }
      await app.tap('zone-home', wait: 1);
      expect(app.path, AppRoutes.bedtime);
    });

    testWidgets('a limit that cannot be saved is not chosen', (tester) async {
      app = AppHarness(tester);
      await app.boot();
      await app.openZone(AppRoutes.grownUpsTime);
      await forbidChanges('profile_settings');
      await app.tap('limit-30');
      await app.advance(1);
      expect(key('zone-save-error'), findsOneWidget);
      expect(stored().dailyLimitMinutes, isNull);
      expect(app.container.read(screenTimeProvider).limitMinutes, isNull);
    });

    testWidgets('a limit below the time played: bedtime when leaving', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot(playedSeconds: 40 * 60);
      await app.openZone(AppRoutes.grownUpsTime);
      await app.tap('limit-30');
      expect(find.text('Today’s play time is up'), findsOneWidget);
      await app.tap('zone-back');
      await app.tap('zone-home', wait: 1);
      expect(app.path, AppRoutes.bedtime);
      expect(app.feedback.voice.keys.last, 'uhu.bedtime.sleepy');
    });
  });

  group('gate', () {
    testWidgets('a changed device clock does not shorten the pause', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      await app.go(AppRoutes.grownUps);
      await app.holdGate();
      for (var i = 0; i < 3; i++) {
        await app.typeAtGate(app.gateNumber == 55 ? 66 : 55);
      }
      expect(key('gate-pause'), findsOneWidget);
      await app.hideAndReturn(() async => app.now = DateTime(2030));
      await app.advance(1);
      expect(key('gate-pause'), findsOneWidget);
      expect(key('gate-hold'), findsNothing);
      await app.advance(30);
      expect(key('gate-hold'), findsOneWidget);
    });

    testWidgets('wild taps of a child open nothing', (tester) async {
      app = AppHarness(tester);
      await app.boot(mode: AgeMode.toddler);
      await app.go(AppRoutes.grownUps);
      for (var i = 0; i < 120; i++) {
        final at = Offset((i * 97) % 375, 90 + (i * 53) % 560);
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(tester.takeException(), isNull);
      expect(key('zone-progress').hitTestable(), findsNothing);
      expect(app.path, AppRoutes.grownUps);
    });
  });

  group('voice', () {
    testWidgets('off in 6-10, then 3-5: on; back in 6-10: off again', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      await app.openZone(AppRoutes.grownUpsSettings);
      await app.tap('switch-voice');
      bool muted() => app.container.read(voiceMutedProvider);
      expect(muted(), isTrue);
      expect(stored().voice, isFalse);
      final settings = app.container.read(settingsRepositoryProvider);
      await settings.setAgeMode(kDefaultProfileId, AgeMode.toddler);
      await app.advance(0.3);
      expect(muted(), isFalse);
      expect(stored().voice, isFalse, reason: 'the choice is kept');
      await settings.setAgeMode(kDefaultProfileId, AgeMode.junior);
      await app.advance(0.3);
      expect(muted(), isTrue);
    });

    testWidgets('tapped wildly: shown, stored and used are the same', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      await app.openZone(AppRoutes.grownUpsSettings);
      await tester.ensureVisible(key('switch-voice'));
      await tester.pump();
      for (var i = 0; i < 7; i++) {
        await tester.tap(key('switch-voice'));
        await tester.pump();
      }
      await app.advance(1);
      expect(stored().voice, isFalse);
      expect(app.container.read(voiceEnabledProvider), isFalse);
    });
  });
}
