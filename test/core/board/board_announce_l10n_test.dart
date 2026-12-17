// Screen-reader output of the board in all three locales: square labels,
// hints, live-region announcements (only when a screen reader is on).
import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/turn_badge.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

class _Host extends StatefulWidget {
  const _Host(this.initial, {this.ageMode = AgeMode.junior});
  final Position initial;
  final AgeMode ageMode;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Position position = widget.initial;
  Move? last;

  @override
  Widget build(BuildContext context) => ChessBoard(
    position: position,
    lastMove: last,
    ageMode: widget.ageMode,
    onMove: (m) => setState(() {
      position = position.play(m);
      last = m;
    }),
  );
}

void main() {
  late List<String> announcements;

  setUp(() => announcements = []);

  Future<void> pump(
    WidgetTester tester,
    Position position, {
    Locale locale = const Locale('en'),
    bool screenReader = true,
    AgeMode ageMode = AgeMode.junior,
  }) async {
    usePhoneScreen(tester);
    useReducedMotion(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(
          disableAnimations: true,
          accessibleNavigation: screenReader,
        );
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          final data = map['data']! as Map<Object?, Object?>;
          announcements.add(data['message']! as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    final feedback = TestFeedback();
    await tester.pumpWidget(
      ProviderScope(
        overrides: feedback.overrides,
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: _Host(position, ageMode: ageMode)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder square(String name) => find.byKey(ValueKey('sem-$name'));

  Future<void> tapSquare(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(square(name)));
    await tester.pumpAndSettle();
  }

  SemanticsData sem(WidgetTester tester, String name) =>
      tester.getSemantics(square(name)).getSemanticsData();

  testWidgets('en: a miss and a move with check are announced', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      Position.fromFen('4k3/8/8/8/8/8/8/R3K3 w - - 0 1'),
    );
    await tapSquare(tester, 'a1');
    await tapSquare(tester, 'b2');
    expect(announcements.last, 'Not there. Try another square.');
    await tapSquare(tester, 'a8');
    expect(announcements.last, 'Sun Beaver to a8. Moon Lion is in check');
    handle.dispose();
  });

  testWidgets('no announcements without a screen reader', (tester) async {
    await pump(tester, Position.initial(), screenReader: false);
    await tapSquare(tester, 'e2');
    await tapSquare(tester, 'e5');
    await tapSquare(tester, 'e4');
    expect(announcements, isEmpty);
  });

  for (final lang in ['ru', 'az']) {
    testWidgets('$lang: labels, hints and announcements are translated', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        Position.initial(),
        locale: Locale(lang),
        ageMode: AgeMode.toddler,
      );
      final en = lookupAppLocalizations(const Locale('en'));
      final l10n = lookupAppLocalizations(Locale(lang));
      // Every square: coordinate first, translated content.
      for (var f = 0; f < 8; f++) {
        for (var r = 0; r < 8; r++) {
          final name = Square(f, r).name;
          final label = sem(tester, name).label;
          expect(label, startsWith('$name, '));
          expect(label, isNot(contains('Sun')));
          expect(label, isNot(contains('Moon')));
          expect(label, isNot(contains('empty')));
        }
      }
      expect(sem(tester, 'e4').label, l10n.boardSquareEmpty('e4'));

      await tapSquare(tester, 'e2');
      final e2 = sem(tester, 'e2');
      expect(e2.hint, l10n.boardHintSelected);
      final e4 = sem(tester, 'e4');
      expect(e4.hint, l10n.boardHintCanMove);
      expect(e4.hint, isNot(en.boardHintCanMove));

      await tapSquare(tester, 'e5');
      expect(announcements.last, l10n.boardAnnounceTryAgain);
      await tapSquare(tester, 'e4');
      expect(announcements.last, contains('e4'));
      expect(announcements.last, isNot(contains('Bunny')));
      expect(sem(tester, 'e4').hint, l10n.boardHintLastMove);
      handle.dispose();
    });

    testWidgets('$lang: turn badges have translated labels', (tester) async {
      final handle = tester.ensureSemantics();
      usePhoneScreen(tester);
      useReducedMotion(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(
            body: Column(
              children: [
                TurnBadge(side: Side.black, active: false),
                TurnBadge(side: Side.white, active: true),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(lang));
      expect(find.bySemanticsLabel(l10n.boardAnnounceTurn('sun')), findsOne);
      expect(find.bySemanticsLabel(l10n.teamMoon), findsOne);
      handle.dispose();
    });
  }
}
