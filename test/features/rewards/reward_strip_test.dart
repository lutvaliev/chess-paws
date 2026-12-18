import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/widgets/game_end_overlay.dart';
import 'package:chess_paws/core/game/opponent.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/widgets/reward_strip.dart';
import 'package:chess_paws/data/content/minigame_models.dart';
import 'package:chess_paws/data/content/minigame_repository.dart';
import 'package:chess_paws/data/content/reward_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/rewards/reward_reveal.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/features/minigames/widgets/minigame_reward.dart';
import 'package:chess_paws/features/play_vs_ai/forest_opponent.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fakes.dart';

const _cards = [
  RewardCard.sticker(artKind: 'animal', id: 'bunny', nameKey: 'n.sticker'),
  RewardCard.costume(id: 'hat_straw', nameKey: 'n.costume'),
  RewardCard.theme(id: 'winter', nameKey: 'n.theme'),
  RewardCard.sticker(artKind: 'leaf', id: 'leaf_1', nameKey: 'n.leaf'),
  RewardCard.sticker(artKind: 'leaf', id: 'leaf_2', nameKey: 'n.leaf2'),
];

/// Answers with the given moves in order.
class _Scripted implements Opponent {
  _Scripted(this.replies);

  final List<String> replies;

  @override
  Future<Move> requestMove(Game game) async =>
      Move.fromUci(replies.removeAt(0));
}

class _BrokenRewards implements RewardsRepository {
  @override
  Future<RewardProgress> loadProgress(String profileId) async =>
      throw StateError('broken database');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container(TestFeedback feedback) =>
    ProviderContainer(overrides: feedback.overrides);

/// Squares to tap for the level's own solution.
Future<List<String>> _solution(AppHarness app, String id) async {
  final level = (await app.container.read(
    minigameContentProvider.future,
  )).levels[id]!;
  return [
    for (final move in (level as CollectCarrotsLevel).solutionMoves) ...[
      '${move.from}',
      '${move.to}',
    ],
  ];
}

void main() {
  Widget strip(int count, TestFeedback feedback) => testApp(
    Center(child: RewardStrip(cards: _cards.sublist(0, count), cardSize: 96)),
    feedback,
  );

  for (final (count, shown) in [
    (0, 0),
    (1, 1),
    (2, 2),
    (3, 3),
    (4, 3),
    (5, 3),
  ]) {
    testWidgets('$count rewards: $shown cards', (tester) async {
      final feedback = TestFeedback();
      usePhoneScreen(tester, size: const Size(320, 568));
      await tester.pumpWidget(strip(count, feedback));
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(RewardReveal), findsNWidgets(shown));
      expect(
        feedback.sfx.played.where((s) => s == Sfx.lessonFound),
        hasLength(shown),
      );
      expect(
        find.bySemanticsLabel(
          RegExp('${count - 2} more surprises in the album'),
        ),
        count > 3 ? findsOneWidget : findsNothing,
      );
      if (count > 0) {
        final last = find.byKey(ValueKey('reward-card-${shown - 1}'));
        await tester.tap(last);
        expect(
          feedback.voice.keys.last,
          count > 3 ? kNewRewardsKey : _cards[shown - 1].nameKey,
        );
        expect(tester.getRect(last).right, lessThanOrEqualTo(320));
        await tester.pump(const Duration(seconds: 2));
      }
    });
  }

  testWidgets('keeps its place until it starts', (tester) async {
    await tester.pumpWidget(
      testApp(
        const Center(
          child: RewardStrip(cards: _cards, cardSize: 96, started: false),
        ),
        TestFeedback(),
      ),
    );
    expect(find.byType(RewardReveal), findsNothing);
    expect(tester.getSize(find.byType(RewardStrip)).height, 96);
  });

  group('after a mini-game', () {
    Future<void> win(AppHarness app) async {
      // carrots_t1: solved by its own solution.
      await app.go(AppRoutes.minigame('carrots_t1'), wait: 3);
      final squares = await _solution(app, 'carrots_t1');
      for (final square in squares) {
        await app.tester.tapAt(
          app.tester.getCenter(find.byKey(ValueKey('sem-$square')).last),
        );
        await app.advance(0.4);
      }
    }

    testWidgets('the costume appears and the buttons work at once', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(mode: AgeMode.toddler, reduced: false);
      await win(app);
      for (var i = 0; i < 40 && find.byType(RewardReveal).evaluate().isEmpty;) {
        await tester.pump(const Duration(milliseconds: 50));
        i++;
      }
      // Still popping in.
      expect(find.byType(RewardReveal), findsOneWidget);
      expect(visibleText(tester), isEmpty);
      await tester.tap(find.bySemanticsLabel('Play again'));
      await app.advance(1);
      expect(find.byType(MinigameReward), findsNothing);
      final saved = await app.container
          .read(progressRepositoryProvider)
          .load(kDefaultProfileId);
      expect(saved['carrots_t1']!.bestStars, 3);
    });

    testWidgets('a broken evaluation loses neither stars nor buttons', (
      tester,
    ) async {
      final app = AppHarness(tester);
      await app.boot(
        mode: AgeMode.toddler,
        overrides: [
          rewardLedgerProvider.overrideWith(
            (ref) => RewardLedger(
              repository: ref.watch(rewardsRepositoryProvider),
              catalog: () async => throw StateError('broken'),
            ),
          ),
        ],
      );
      await win(app);
      await app.advance(2);
      expect(find.byType(MinigameReward), findsOneWidget);
      expect(find.byType(RewardReveal), findsNothing);
      final saved = await app.container
          .read(progressRepositoryProvider)
          .load(kDefaultProfileId);
      expect(saved['carrots_t1']!.bestStars, 3);
      expect(find.bySemanticsLabel('Play again'), findsOneWidget);
    });
  });

  group('more than three at once', () {
    /// Four stickers for the one result [id].
    RewardCatalog four(String id) => RewardCatalog(
      stickers: [
        for (final animal in ['bunny', 'beaver', 'fox', 'lion'])
          StickerReward(
            id: 'x_$animal',
            nameVoiceKey: 'uhu.sticker.$animal.name',
            hintVoiceKey: 'uhu.sticker.$animal.hint',
            factVoiceKey: 'uhu.sticker.$animal.fact',
            rule: CompletedRule({
              for (final mode in AgeMode.values) mode: [id],
            }),
            ageModes: AgeMode.values.toSet(),
            art: StickerArt(StickerArtKind.animal, animal),
          ),
      ],
    );

    for (final size in const [Size(320, 568), Size(375, 667)]) {
      testWidgets('in a lesson, $size', (tester) async {
        final app = AppHarness(tester);
        await app.boot(
          mode: AgeMode.toddler,
          size: size,
          overrides: [
            rewardCatalogProvider.overrideWith((ref) async => four('board_t1')),
          ],
        );
        await app.go(AppRoutes.lesson('board_t1'), wait: 4);
        await app.tap('lesson-play', wait: 5);
        for (final task in [
          ['c3'],
          ['a1'],
          ['a3', 'b1', 'c2'],
        ]) {
          for (final square in task) {
            await app.tap('sem-$square', wait: 0.1);
          }
          await app.advance(2.5);
        }
        await app.advance(3);
        expect(tester.takeException(), isNull);
        expect(find.byType(RewardReveal), findsNWidgets(3));
        expect(
          find.bySemanticsLabel('2 more surprises in the album'),
          findsOneWidget,
        );
        expect(app.feedback.voice.keys, contains(kNewRewardsKey));
        for (final key in ['reward-map', 'reward-replay', 'reward-next']) {
          final rect = tester.getRect(find.byKey(ValueKey(key)));
          expect(rect.bottom, lessThanOrEqualTo(size.height), reason: key);
        }
      });
    }

    /// Scholar's mate against the badger.
    Future<AppHarness> winGame(
      WidgetTester tester, {
      required Size size,
      RewardCatalog? catalog,
    }) async {
      final app = AppHarness(tester);
      await app.boot(
        size: size,
        // The first costume is already there.
        done: {'board_j1': 3},
        overrides: [
          opponentFactoryProvider.overrideWithValue(
            (_) => _Scripted(['e7e5', 'b8c6', 'g8f6']),
          ),
          if (catalog != null)
            rewardCatalogProvider.overrideWith((ref) async => catalog),
        ],
      );
      await app.go(AppRoutes.playAgainst('badger'));
      for (final move in ['e2e4', 'd1h5', 'f1c4', 'h5f7']) {
        tester.widget<ChessBoard>(find.byType(ChessBoard)).onMove!(
          Move.fromUci(move),
        );
        await app.advance(1.5);
      }
      await app.advance(2);
      expect(find.byType(GameEndOverlay), findsOneWidget);
      expect(tester.takeException(), isNull);
      return app;
    }

    void expectOwnButton(WidgetTester tester, Pattern label) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
    }

    for (final size in const [Size(320, 568), Size(375, 667)]) {
      testWidgets('a won game, one reward, $size', (tester) async {
        final app = await winGame(tester, size: size);
        expect(find.byType(RewardReveal), findsOneWidget);
        expectOwnButton(tester, RegExp('^New: [^\n]+\$'));
        await app.tap('reward-card-0');
        expect(app.feedback.voice.keys.last, 'uhu.sticker.badger.name');
        // Playing again clears it.
        await tester.tap(
          find.descendant(
            of: find.byType(GameEndOverlay),
            matching: find.byTooltip('Start again'),
          ),
        );
        await app.advance(1);
        expect(find.byType(RewardReveal), findsNothing);
      });

      testWidgets('a won game, four rewards, $size', (tester) async {
        await winGame(tester, size: size, catalog: four('play_badger'));
        expect(find.byType(RewardReveal), findsNWidgets(3));
        expectOwnButton(tester, '2 more surprises in the album');
        final home = find.descendant(
          of: find.byType(GameEndOverlay),
          matching: find.byTooltip('Home'),
        );
        expect(home.hitTestable(), findsOneWidget);
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            'goldens/game_end_rewards_${size.width.round()}.png',
          ),
        );
      });
    }
  });

  test('a failing save: no rewards and no error', () async {
    final app = TestFeedback();
    final container = _container(app);
    addTearDown(container.dispose);
    final news = await container
        .read(rewardLedgerProvider)
        .record(() async => throw StateError('disk full'));
    expect(news, isEmpty);
  });

  test('progress cannot be read: the result is saved all the same', () async {
    final feedback = TestFeedback();
    final container = _container(feedback);
    addTearDown(container.dispose);
    var saved = false;
    final ledger = RewardLedger(
      repository: _BrokenRewards(),
      catalog: () => container.read(rewardCatalogProvider.future),
    );
    expect(await ledger.record(() async => saved = true), isEmpty);
    expect(saved, isTrue);
  });

  test('two wins at the same time both save and never throw', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = _container(TestFeedback());
    addTearDown(container.dispose);
    final progress = container.read(progressRepositoryProvider);
    final ledger = container.read(rewardLedgerProvider);
    await Future.wait([
      for (final id in ['bunny_t1', 'bunny_t1'])
        ledger.record(
          () => progress.recordCompletion(
            profileId: kDefaultProfileId,
            lessonId: id,
            stars: 3,
          ),
        ),
    ]);
    expect((await progress.load(kDefaultProfileId)).keys, ['bunny_t1']);
  });
}
