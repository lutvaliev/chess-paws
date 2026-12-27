import 'dart:async';

import 'package:chess_paws/app/locale.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/waiting_uhu.dart';
import 'package:chess_paws/data/db/database_provider.dart';
import 'package:chess_paws/data/erase/data_eraser.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_summary.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/parent_zone/gate_guard.dart';
import 'package:chess_paws/features/parent_zone/licenses_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

class _Eraser implements DataEraser {
  final erase = <Completer<void>>[];
  int restarts = 0;

  @override
  Future<void> eraseAll() {
    final next = Completer<void>();
    erase.add(next);
    return next.future;
  }

  @override
  Future<void> restart() async => restarts++;
}

/// The parent zone behind its gate (docs/ux/parent_zone.md §2-8).
void main() {
  late AppHarness app;

  Finder key(String k) => find.byKey(ValueKey(k));

  Future<void> open(
    WidgetTester tester, {
    String? at,
    AgeMode mode = AgeMode.junior,
    String locale = 'en',
    Size size = const Size(375, 667),
    Map<String, int> done = const {},
    String? nickname,
    int? limit,
    int playedSeconds = 0,
    List<Override> overrides = const [],
  }) async {
    app = AppHarness(tester);
    await app.boot(
      mode: mode,
      locale: Locale(locale),
      size: size,
      done: done,
      nickname: nickname,
      limit: limit,
      playedSeconds: playedSeconds,
      overrides: overrides,
    );
    await app.openZone(at);
  }

  /// What the database says: the app listens to it all the time.
  StoredSettings stored() =>
      app.container.read(storedSettingsProvider).requireValue;

  /// The child's language as a stored choice, not as the test's override.
  Future<void> chooseLanguage(String code) async {
    await app.container
        .read(settingsRepositoryProvider)
        .setLanguage(kDefaultProfileId, code);
    app.container.read(localeOverrideProvider.notifier).set(null);
    await app.advance(0.3);
  }

  const subScreens = [
    AppRoutes.grownUpsProgress,
    AppRoutes.grownUpsProfile,
    AppRoutes.grownUpsSettings,
    AppRoutes.grownUpsTime,
    AppRoutes.grownUpsData,
  ];

  group('gate', () {
    testWidgets('one visit covers every screen; leaving closes it', (
      tester,
    ) async {
      await open(tester);
      for (final name in ['progress', 'profile', 'settings', 'time', 'data']) {
        await app.tap('zone-$name');
        expect(key('gate-hold'), findsNothing);
        await app.tap('zone-back');
        expect(key('zone-$name'), findsOneWidget);
      }
      await app.tap('zone-home');
      expect(app.path, AppRoutes.map);
      await app.go(AppRoutes.grownUps);
      expect(key('gate-hold'), findsOneWidget);
      expect(key('zone-progress').hitTestable(), findsNothing);
    });

    for (final route in subScreens) {
      testWidgets('hiding the app on $route closes it at once', (tester) async {
        await open(tester, at: route);
        expect(key('zone-back'), findsOneWidget);
        await app.hide();
        app.show();
        // The very first frame.
        await tester.pump();
        expect(key('gate-hold'), findsOneWidget);
        expect(key('zone-back'), findsNothing);
        await app.advance(1);
        await app.holdGate();
        await app.typeAtGate(app.gateNumber);
        expect(key('zone-progress').hitTestable(), findsOneWidget);
      });

      testWidgets('$route opened directly: gate, then the zone home', (
        tester,
      ) async {
        app = AppHarness(tester);
        await app.boot();
        await app.go(route);
        expect(key('gate-hold'), findsOneWidget);
        expect(key('zone-back').hitTestable(), findsNothing);
        await app.holdGate();
        await app.typeAtGate(app.gateNumber);
        expect(key('zone-progress').hitTestable(), findsOneWidget);
      });
    }

    testWidgets('hiding removes the delete dialog and the license page', (
      tester,
    ) async {
      await open(tester, at: AppRoutes.grownUpsData);
      await app.tap('data-delete');
      expect(find.byType(Dialog), findsOneWidget);
      await app.hideAndReturn();
      await tester.pump();
      expect(find.byType(Dialog), findsNothing);
      expect(key('gate-hold'), findsOneWidget);

      await app.advance(0.5);
      await app.holdGate();
      await app.typeAtGate(app.gateNumber);
      await app.tap('zone-data');
      await app.tap('data-licenses');
      await app.advance(1);
      expect(find.byType(LicensesScreen), findsOneWidget);
      await app.hideAndReturn();
      await tester.pump();
      expect(find.byType(LicensesScreen), findsNothing);
      expect(key('gate-hold'), findsOneWidget);
      await app.advance(1);
    });

    testWidgets('inactive alone does not close it', (tester) async {
      await open(tester, at: AppRoutes.grownUpsTime);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(key('gate-hold'), findsNothing);
      expect(key('limit-none'), findsOneWidget);
    });

    testWidgets('misses count over several openings and pause for 30 s', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      Future<void> miss() async {
        await app.holdGate();
        await app.typeAtGate(app.gateNumber == 55 ? 66 : 55);
      }

      await app.go(AppRoutes.grownUps);
      await miss();
      await app.typeAtGate(app.gateNumber == 55 ? 66 : 55);
      await app.tap('zone-home');
      await app.go(AppRoutes.grownUps);
      await miss();
      expect(key('gate-pause'), findsOneWidget);
      expect(key('gate-hold'), findsNothing);
      expect(
        find.text(
          'Let’s take a short break. You can try again in half a minute.',
        ),
        findsOneWidget,
      );
      // The device clock does not shorten it, nor does leaving.
      app.now = app.now.add(const Duration(days: 1));
      await app.tap('zone-home');
      await app.advance(5);
      app.feedback.voice.said.clear();
      await app.go(AppRoutes.grownUps);
      expect(key('gate-pause'), findsOneWidget);
      expect(app.feedback.voice.keys, ['uhu.gate.grown_up']);
      await tester.pump(GateGuard.pause);
      await app.advance(0.5);
      expect(key('gate-hold'), findsOneWidget);
      expect(key('gate-pause'), findsNothing);
    });

    testWidgets('the language of the visit stays until one is picked', (
      tester,
    ) async {
      app = AppHarness(tester);
      await app.boot();
      await chooseLanguage('az');
      await app.go(AppRoutes.grownUps);
      await app.tap('gate-language-en');
      await app.holdGate();
      await app.typeAtGate(app.gateNumber);
      expect(find.text('Child profile'), findsOneWidget);
      await app.tap('zone-data');
      await app.tap('data-delete');
      expect(find.text('Delete all data?'), findsOneWidget);
      await app.advance(0.5);
      await app.tap('delete-cancel');
      await app.tap('zone-back');
      expect(stored().languageCode, 'az');
      await app.tap('zone-settings');
      await app.tap('language-ru');
      expect(find.text('Настройки'), findsOneWidget);
      expect(stored().languageCode, 'ru');
    });
  });

  group('zone home', () {
    testWidgets('shows what it knows', (tester) async {
      await open(
        tester,
        done: {'bunny_j1': 3, 'bunny_j2': 2},
        nickname: 'Nika',
        limit: 30,
        playedSeconds: 25 * 60,
      );
      expect(find.text('2 levels · today 25\u00A0min'), findsOneWidget);
      expect(find.text('Nika'), findsOneWidget);
      expect(
        tester.getSemantics(key('zone-profile')).label,
        startsWith('Child profile'),
      );
      expect(find.text('30 minutes a day'), findsOneWidget);
      expect(key('today-card'), findsNothing);
    });

    testWidgets('nothing played yet; the languages need no scrolling', (
      tester,
    ) async {
      await open(tester, size: const Size(320, 568));
      expect(find.text('No levels completed yet'), findsOneWidget);
      expect(find.text('No limit'), findsOneWidget);
      expect(
        tester.getRect(find.byIcon(Icons.translate_rounded)).bottom,
        lessThan(568),
      );
    });
  });

  group('progress', () {
    testWidgets('levels, topics and time', (tester) async {
      await open(
        tester,
        at: AppRoutes.grownUpsProgress,
        done: {'bunny_j1': 1, 'bunny_j2': 3, 'carrots_j1': 3, 'board_t1': 3},
        playedSeconds: 20,
      );
      expect(
        find.descendant(
          of: key('progress-levels'),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('progress-stars'), matching: find.text('7')),
        findsOneWidget,
      );
      expect(key('practice-bunny'), findsOneWidget);
      expect(key('practice-carrots'), findsNothing);
      expect(
        find.descendant(of: key('topic-bunny'), matching: find.text('2 of 3')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(key('topic-bunny')).label,
        contains('2 of 3 levels completed'),
      );
      expect(find.text('Last 7 days: under 1 min'), findsOneWidget);
      for (var i = 0; i < 7; i++) {
        expect(key('day-$i'), findsOneWidget);
      }
      expect(
        find.text(
          'Shown: Ages 6–10. Results from the other age mode are kept.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('3-5 says honestly what it cannot tell', (tester) async {
      await open(
        tester,
        at: AppRoutes.grownUpsProgress,
        mode: AgeMode.toddler,
        done: {'board_t1': 3},
      );
      expect(find.textContaining('At ages 3–5 every'), findsOneWidget);
    });

    testWidgets('nothing completed, but time was spent', (tester) async {
      await open(
        tester,
        at: AppRoutes.grownUpsProgress,
        playedSeconds: 3 * 60,
      );
      expect(find.text('The path is just beginning'), findsOneWidget);
      expect(key('progress-levels'), findsNothing);
      expect(find.text('Last 7 days: 3\u00A0min'), findsOneWidget);
    });

    testWidgets('loading shows Uhu', (tester) async {
      await open(
        tester,
        overrides: [
          progressSummaryProvider.overrideWith(
            (ref) => Completer<ProgressSummary>().future,
          ),
        ],
      );
      await app.tap('zone-progress');
      expect(find.byType(WaitingUhu), findsOneWidget);
    });

    testWidgets('an error offers another try, which can succeed', (
      tester,
    ) async {
      var broken = true;
      await open(
        tester,
        done: {'bunny_j1': 3},
        overrides: [
          usageHistoryProvider.overrideWith(
            (ref) => broken
                ? throw StateError('x')
                : [
                    for (var d = 18; d > 11; d--) DayUsage(day: '2026-12-$d'),
                  ],
          ),
        ],
      );
      await app.tap('zone-progress');
      expect(find.text('This could not be loaded.'), findsOneWidget);
      broken = false;
      await app.tap('zone-retry');
      expect(find.text('This could not be loaded.'), findsNothing);
      expect(key('progress-levels'), findsOneWidget);
    });

    for (final (lang, thursday) in [('ru', 'Четверг'), ('az', 'Cümə axşamı')]) {
      testWidgets('weekdays begin with a capital letter: $lang', (
        tester,
      ) async {
        await open(
          tester,
          locale: lang,
          at: AppRoutes.grownUpsProgress,
          done: {'bunny_j1': 3},
        );
        expect(find.text(thursday), findsOneWidget);
      });
    }
  });

  group('child profile', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(key('nickname'), text);
      await tester.pump();
    }

    String shown(WidgetTester tester) =>
        tester.widget<TextField>(key('nickname')).controller!.text;

    Color? helpColor(WidgetTester tester) =>
        tester.widget<Text>(key('nickname-help')).style!.color;

    testWidgets('filters, cuts a paste and turns the help dark', (
      tester,
    ) async {
      await open(tester, at: AppRoutes.grownUpsProfile);
      final calm = helpColor(tester);
      await type(tester, 'Əğşйё');
      expect(shown(tester), 'Əğşйё');
      expect(helpColor(tester), calm);
      await type(tester, 'Nika 7 😀');
      expect(shown(tester), startsWith('Nika'));
      expect(shown(tester), isNot(contains(RegExp('[0-9😀]'))));
      expect(helpColor(tester), isNot(calm));
      await type(tester, '');
      await type(tester, 'abcdefghijklmnop');
      expect(shown(tester), 'abcdefghijkl');
      // Full: nothing more goes in, also not in the middle.
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'abcXdefghijkl',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      await tester.pump();
      expect(shown(tester), 'abcdefghijkl');
    });

    testWidgets('waits for the input method', (tester) async {
      await open(tester, at: AppRoutes.grownUpsProfile);
      await tester.showKeyboard(key('nickname'));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'a1',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pump();
      expect(shown(tester), 'a1');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'a1',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      expect(shown(tester), 'a');
    });

    testWidgets('saved on Done, on leaving and on hiding; cleared', (
      tester,
    ) async {
      await open(tester, at: AppRoutes.grownUpsProfile);
      await type(tester, ' Nika  Bo ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.advance(0.2);
      expect(stored().nickname, 'Nika Bo');

      await type(tester, 'Ayan');
      await app.tap('zone-back');
      expect(stored().nickname, 'Ayan');
      expect(find.text('Ayan'), findsOneWidget);

      await app.tap('zone-profile');
      await type(tester, 'Mila');
      await app.hideAndReturn();
      await app.advance(0.5);
      expect(stored().nickname, 'Mila');

      await app.holdGate();
      await app.typeAtGate(app.gateNumber);
      await app.tap('zone-profile');
      await app.tap('nickname-clear');
      expect(stored().nickname, isNull);
      expect(app.feedback.voice.keys.join(), isNot(contains('Mila')));
    });

    testWidgets('a failed save is said, without the name', (tester) async {
      final printed = <String?>[];
      final print = debugPrint;
      debugPrint = (m, {wrapWidth}) => printed.add(m);
      await open(tester, at: AppRoutes.grownUpsProfile);
      await app.container
          .read(appDatabaseProvider)
          .customStatement(
            'CREATE TRIGGER no BEFORE UPDATE ON profile_settings '
            "BEGIN SELECT RAISE(ABORT, 'no'); END",
          );
      await app.container
          .read(appDatabaseProvider)
          .customStatement(
            'CREATE TRIGGER no2 BEFORE INSERT ON profile_settings '
            "BEGIN SELECT RAISE(ABORT, 'no'); END",
          );
      await type(tester, 'Nika');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.advance(0.3);
      debugPrint = print;
      expect(key('zone-save-error'), findsOneWidget);
      expect(shown(tester), isEmpty, reason: 'the stored value');
      expect(printed.join(), isNot(contains('Nika')));
    });

    group('text menu: nothing leads out of the app', () {
      const four = {
        ContextMenuButtonType.cut,
        ContextMenuButtonType.copy,
        ContextMenuButtonType.paste,
        ContextMenuButtonType.selectAll,
      };

      Future<EditableTextState> select(WidgetTester tester) async {
        tester.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            SystemChannels.processText,
            (call) async => call.method == 'ProcessText.queryTextActions'
                ? {'other.app': 'Translate'}
                : null,
          )
          ..setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async =>
                call.method == 'Clipboard.hasStrings' ? {'value': true} : null,
          );
        await open(tester, at: AppRoutes.grownUpsProfile, nickname: 'Nika');
        await tester.showKeyboard(key('nickname'));
        final field = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        field.userUpdateTextEditingValue(
          field.textEditingValue.copyWith(
            selection: const TextSelection(baseOffset: 0, extentOffset: 2),
          ),
          SelectionChangedCause.toolbar,
        );
        await app.advance(0.2);
        return field;
      }

      Widget menu(EditableTextState field) =>
          field.widget.contextMenuBuilder!(field.context, field);

      testWidgets(
        'drawn by Flutter',
        (tester) async {
          final field = await select(tester);
          final usual = {
            for (final i in field.contextMenuButtonItems) i.type,
          };
          expect(usual.difference(four), isNotEmpty, reason: 'it has more');
          // iOS offers "select all" only before anything is selected.
          expect(usual, containsAll(four.take(3)));
          final shown = menu(field) as AdaptiveTextSelectionToolbar;
          expect({
            for (final i in shown.buttonItems!) i.type,
          }, usual.intersection(four));
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );

      testWidgets('drawn by iOS', (tester) async {
        tester.platformDispatcher.supportsShowingSystemContextMenu = true;
        addTearDown(
          tester.platformDispatcher.resetSupportsShowingSystemContextMenu,
        );
        final field = await select(tester);
        expect(
          SystemContextMenu.getDefaultItems(
            field,
          ).whereType<IOSSystemContextMenuItemSearchWeb>(),
          isNotEmpty,
          reason: 'the usual menu has more',
        );
        final shown = menu(field) as SystemContextMenu;
        expect(shown.items, const [
          IOSSystemContextMenuItemCut(),
          IOSSystemContextMenuItemCopy(),
          IOSSystemContextMenuItemPaste(),
        ]);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    });

    testWidgets('animal and age are saved at once', (tester) async {
      await open(tester, at: AppRoutes.grownUpsProfile);
      await app.tap('animal-fox');
      expect(stored().animal?.name, 'fox');
      await app.tap('age-toddler');
      expect(stored().ageMode, AgeMode.toddler);
      expect(find.textContaining('At ages 3–5 the app shows'), findsOneWidget);
    });

    for (final mode in AgeMode.values) {
      testWidgets('album and wardrobe, ${mode.name}', (tester) async {
        app = AppHarness(tester);
        await app.boot(mode: mode, nickname: 'Nika', daysDone: 2);
        for (final route in [AppRoutes.album, AppRoutes.wardrobe]) {
          await app.go(route);
          expect(
            find.text('Nika'),
            mode == AgeMode.junior ? findsOneWidget : findsNothing,
          );
        }
      });
    }
  });

  group('language and sound', () {
    testWidgets('a picked language is heard', (tester) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      await chooseLanguage('en');
      app.feedback.voice.said.clear();
      await app.tap('language-az');
      expect(app.feedback.voice.keys, ['uhu.common.praise.5']);
      expect(app.container.read(voiceLanguageProvider), 'az');
      expect(key('voice-missing'), findsNothing);
    });

    testWidgets('a missing voice is said', (tester) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      await chooseLanguage('en');
      app.feedback.voice.audible = false;
      await app.tap('language-ru', wait: 2);
      expect(key('voice-missing'), findsOneWidget);
    });

    testWidgets('voice off: silence; the whole row is the switch', (
      tester,
    ) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      await app.tap('switch-voice');
      expect(app.container.read(voiceMutedProvider), isTrue);
      app.feedback.voice.said.clear();
      await app.tap('language-ru');
      expect(app.feedback.voice.keys, isEmpty);
    });

    testWidgets('sounds back on give a sample', (tester) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      await app.tap('switch-sounds');
      expect(app.container.read(soundsEnabledProvider), isFalse);
      app.feedback.sfx.played.clear();
      app.feedback.haptics.played.clear();
      await app.tap('switch-sounds');
      expect(app.feedback.sfx.played, [Sfx.lessonFound]);
      expect(app.feedback.haptics.played, [Haptic.light]);
    });

    testWidgets('board letters: on at first, the whole row switches', (
      tester,
    ) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      bool stored() => app.container.read(currentSettingsProvider).coordinates;
      expect(stored(), isTrue);
      await app.tap('switch-coordinates');
      expect(stored(), isFalse);
      await app.tap('switch-coordinates');
      expect(stored(), isTrue);
    });

    testWidgets('screen readers hear working switches', (tester) async {
      await open(tester, at: AppRoutes.grownUpsSettings);
      for (final name in ['sounds', 'voice', 'coordinates']) {
        final row = key('switch-$name');
        await tester.ensureVisible(row);
        await app.advance(0.5);
        expect(
          tester.getSemantics(
            find.descendant(of: row, matching: find.byType(Semantics)).first,
          ),
          isSemantics(
            hasToggledState: true,
            isToggled: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
          reason: name,
        );
      }
    });

    testWidgets('3-5: no switch for board letters', (tester) async {
      await open(
        tester,
        at: AppRoutes.grownUpsSettings,
        mode: AgeMode.toddler,
      );
      expect(key('switch-voice'), findsOneWidget);
      expect(key('switch-coordinates'), findsNothing);
    });

    testWidgets('3-5: the voice is always on', (tester) async {
      await open(
        tester,
        at: AppRoutes.grownUpsSettings,
        mode: AgeMode.toddler,
      );
      expect(find.text('Always on'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      await app.tap('switch-voice');
      expect(app.container.read(voiceMutedProvider), isFalse);
    });
  });

  group('time limit', () {
    testWidgets('choosing one shows today; no limit hides it', (tester) async {
      await open(tester, at: AppRoutes.grownUpsTime, playedSeconds: 10 * 60);
      expect(key('today-card'), findsNothing);
      await app.tap('limit-30');
      expect(stored().dailyLimitMinutes, 30);
      expect(find.text('20 minutes left today'), findsOneWidget);
      expect(find.text('Played today: 10\u00A0min'), findsOneWidget);
      await app.tap('limit-none');
      expect(key('today-card'), findsNothing);
    });

    testWidgets('reached: add, add again, lift, take back', (tester) async {
      // A few seconds of the map come on top.
      await open(
        tester,
        at: AppRoutes.grownUpsTime,
        playedSeconds: 38 * 60 - 30,
      );
      await app.tap('limit-30');
      expect(find.text('Today’s play time is up'), findsOneWidget);
      await app.tap('time-add');
      expect(find.text('16 minutes left today'), findsOneWidget);
      await app.tap('time-add');
      expect(find.text('31 minutes left today'), findsOneWidget);
      await app.tap('time-lift');
      expect(find.text('No limit today'), findsOneWidget);
      expect(
        find.text('The 30-minute limit returns tomorrow.'),
        findsOneWidget,
      );
      expect(app.container.read(screenTimeProvider).limitReached, isFalse);
      await app.tap('time-use-again');
      expect(find.text('31 minutes left today'), findsOneWidget);
    });

    testWidgets('reached on the zone home: one tap after the gate', (
      tester,
    ) async {
      await open(tester, limit: 15, playedSeconds: 20 * 60);
      expect(key('today-card'), findsOneWidget);
      await app.tap('time-lift');
      // The new state is the confirmation.
      expect(find.text('No limit today'), findsWidgets);
      await app.tap('zone-home');
      expect(find.byType(MapScreen), findsOneWidget);
    });

    testWidgets('time in the zone does not count', (tester) async {
      await open(tester, at: AppRoutes.grownUpsTime, limit: 15);
      final before = app.container.read(todayUsageProvider).value!.secondsUsed;
      await app.play(minutes: 5);
      final after = app.container.read(todayUsageProvider).value!.secondsUsed;
      expect(after, before);
    });
  });

  group('delete all data', () {
    late _Eraser eraser;

    Future<void> openDialog(WidgetTester tester) async {
      eraser = _Eraser();
      await open(
        tester,
        at: AppRoutes.grownUpsData,
        overrides: [dataEraserProvider.overrideWithValue(eraser)],
      );
      await app.tap('data-delete');
      await app.advance(0.5);
    }

    testWidgets('a double tap does not confirm; keep the data', (tester) async {
      eraser = _Eraser();
      await open(
        tester,
        at: AppRoutes.grownUpsData,
        overrides: [dataEraserProvider.overrideWithValue(eraser)],
      );
      await tester.ensureVisible(key('data-delete'));
      await tester.tap(key('data-delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(key('delete-confirm'), warnIfMissed: false);
      await tester.pump();
      expect(eraser.erase, isEmpty);
      await app.advance(0.5);
      await app.tap('delete-cancel');
      expect(find.byType(Dialog), findsNothing);
      expect(eraser.erase, isEmpty);
      expect(key('data-delete'), findsOneWidget);
    });

    testWidgets('works, is done, starts again', (tester) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      expect(key('deletion-working'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await app.advance(0.3);
      expect(key('deletion-working'), findsOneWidget, reason: 'no way back');
      eraser.erase.single.complete();
      await app.advance(0.3);
      expect(key('deletion-done'), findsOneWidget);
      expect(eraser.restarts, 0);
      await app.tap('delete-done');
      expect(eraser.restarts, 1);
    });

    testWidgets('failure: try again or close', (tester) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      eraser.erase.single.completeError(StateError('x'));
      await app.advance(0.3);
      expect(key('deletion-failed'), findsOneWidget);
      await app.tap('delete-retry');
      expect(eraser.erase, hasLength(2));
      eraser.erase.last.completeError(StateError('x'));
      await app.advance(0.3);
      await app.tap('delete-close');
      expect(find.byType(Dialog), findsNothing);
      expect(eraser.restarts, 0);
    });

    testWidgets('hidden meanwhile: goes on and starts again by itself', (
      tester,
    ) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      await app.hideAndReturn();
      await app.advance(0.5);
      expect(eraser.restarts, 0);
      eraser.erase.single.complete();
      await app.advance(0.5);
      expect(eraser.restarts, 1);
    });

    testWidgets('failed while hidden: told once on the next visit', (
      tester,
    ) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      await app.hide();
      eraser.erase.single.completeError(StateError('x'));
      await tester.pump();
      app.show();
      await app.advance(0.5);
      expect(key('gate-hold'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await app.holdGate();
      await app.typeAtGate(app.gateNumber);
      await app.tap('zone-data', wait: 1);
      expect(key('deletion-failed'), findsOneWidget);
      await app.tap('delete-close');
      await app.tap('zone-back');
      await app.tap('zone-data', wait: 1);
      expect(find.byType(Dialog), findsNothing);
      await app.tap('data-delete');
      expect(key('deletion-confirm'), findsOneWidget);
    });

    testWidgets('back on the data screen when it fails: told at once', (
      tester,
    ) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      await app.hideAndReturn();
      await app.advance(0.5);
      await app.holdGate();
      await app.typeAtGate(app.gateNumber);
      await app.tap('zone-data', wait: 1);
      eraser.erase.single.completeError(StateError('x'));
      await app.advance(0.5);
      expect(key('deletion-failed'), findsOneWidget);
    });

    testWidgets('hidden after the end: starts again by itself', (tester) async {
      await openDialog(tester);
      await app.tap('delete-confirm');
      eraser.erase.single.complete();
      await app.advance(0.3);
      await app.hideAndReturn();
      await app.advance(0.5);
      expect(eraser.restarts, 1);
    });
  });
}
