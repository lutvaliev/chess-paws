import 'dart:io';
import 'dart:ui' as ui;

import 'package:chess_paws/app/theme.dart';
import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/play/saved_games_repository.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/features/map/debug_menu.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers/app_harness.dart';
import '../../test/helpers/fake_voice.dart';
import '../../test/helpers/fakes.dart';
import '../../test/helpers/real_text.dart';

/// Draws the store screenshots: the real app in every state worth showing,
/// under a short caption. Not part of `flutter test`. Run it with
///
///     tools/store_screenshots/make.sh
///
/// The pictures go to build/store, by store and language. They hold no child's data.
const _out = 'build/store';

/// One store size: the canvas in real pixels, the app's screen in points.
typedef _Shape = ({String name, Size canvas, Size screen, List<String> langs});

const List<_Shape> _shapes = [
  (
    name: 'appstore_iphone_6.9',
    canvas: Size(1320, 2868),
    screen: Size(402, 800),
    langs: ['en', 'ru'], // The App Store has no Azerbaijani listing.
  ),
  (
    name: 'appstore_ipad_13',
    canvas: Size(2064, 2752),
    screen: Size(820, 960),
    langs: ['en', 'ru'],
  ),
  (
    name: 'play_phone',
    canvas: Size(1080, 1920),
    screen: Size(384, 610),
    langs: ['en', 'ru', 'az'],
  ),
  (
    name: 'play_tablet',
    canvas: Size(1440, 2560),
    screen: Size(800, 1270),
    langs: ['en', 'ru', 'az'],
  ),
];

/// What one picture shows.
class _Scene {
  const _Scene(
    this.name,
    this.captions,
    this.show, {
    this.mode = AgeMode.junior,
  });

  final String name;
  final Map<String, String> captions;
  final AgeMode mode;
  final Future<void> Function(AppHarness app) show;
}

/// Every lesson up to the fifth chapter, so the map and the album have
/// something to show.
const _done = {
  'board_j1': 3,
  'board_j2': 3,
  'board_j3': 2,
  'bunny_j1': 3,
  'bunny_j2': 3,
  'bunny_j3': 3,
  'beaver_j1': 3,
  'beaver_j2': 2,
  'beaver_j3': 3,
  'elephant_j1': 3,
  'elephant_j2': 3,
  'elephant_j3': 3,
  'fox_j1': 3,
  'carrots_j1': 3,
  'carrots_j2': 3,
  'hide_j1': 3,
  'play_hedgehog': 3,
};

final _scenes = [
  _Scene('1_map', const {
    'en': 'Learn chess on a walk\nthrough the forest',
    'ru': 'Учим шахматы\nна прогулке по лесу',
    'az': 'Meşədə gəzə-gəzə\nşahmat öyrənirik',
  }, (app) async {}),
  _Scene(
    '2_little_ones',
    const {
      'en': 'Ages 3–5:\nno reading needed',
      'ru': '3–5 лет:\nчитать не нужно',
      'az': '3–5 yaş:\noxumaq lazım deyil',
    },
    mode: AgeMode.toddler,
    (app) async {
      await app.go(AppRoutes.minigame('carrots_t3'), wait: 3);
    },
  ),
  _Scene(
    '3_game',
    const {
      'en': 'Real games\nwith forest friends',
      'ru': 'Настоящие партии\nс лесными друзьями',
      'az': 'Meşə dostları ilə\nəsl oyunlar',
    },
    (app) async {
      await app.container
          .read(savedGamesRepositoryProvider)
          .save(
            kDefaultProfileId,
            'hedgehog',
            Game.fromUci(
              Position.initial(),
              'e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5c6 d7c6 f3e5 f8d6 e5f3 g8f6'
                  .split(' '),
            ),
          );
      await app.go(AppRoutes.playAgainst('hedgehog'), wait: 3);
    },
  ),
  _Scene(
    '4_minigames',
    const {
      'en': 'Seven mini-games',
      'ru': 'Семь мини-игр',
      'az': 'Yeddi mini-oyun',
    },
    (app) async {
      await app.go(AppRoutes.minigames, wait: 2);
    },
  ),
  _Scene(
    '5_album',
    const {
      'en': 'Earn stickers\nand costumes',
      'ru': 'Наклейки и наряды\nза игру',
      'az': 'Oynadıqca stikerlər\nvə geyimlər',
    },
    (app) async {
      await app.go(AppRoutes.album, wait: 2);
    },
  ),
  _Scene(
    '6_grown_ups',
    const {
      'en': 'For grown-ups:\nyour child’s progress',
      'ru': 'Взрослым:\nпрогресс ребёнка',
      'az': 'Böyüklər üçün:\nuşağın irəliləyişi',
    },
    (app) async {
      await app.openZone(AppRoutes.grownUpsProgress);
      await app.advance(1);
    },
  ),
];

void main() {
  setUpAll(() async {
    debugDisableIdleLoops = true;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadRealFont();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  testWidgets('play feature graphic', (tester) async {
    debugDisableShadows = false;
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1024, 500);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const _FeatureGraphic(),
      ),
    );
    await _save(tester, await _capture(tester), 'play_feature_1024x500');
    debugDisableShadows = true;
  });

  for (final shape in _shapes) {
    for (final lang in shape.langs) {
      for (final scene in _scenes) {
        testWidgets('${shape.name} $lang ${scene.name}', (tester) async {
          debugDisableShadows = false;
          final app = AppHarness(
            tester,
            feedback: TestFeedback(
              voice: FakeVoice(
                lineDuration: const Duration(seconds: 60),
                texts: voiceTexts(lang),
              ),
            ),
          );
          await app.boot(
            mode: scene.mode,
            locale: Locale(lang),
            size: shape.screen,
            animal: ForestAnimal.bunny,
            done: scene.mode == AgeMode.junior
                ? _done
                : const {'board_t1': 3, 'carrots_t1': 3, 'carrots_t2': 3},
            limit: 30,
            playedSeconds: 12 * 60,
          );
          await scene.show(app);
          _hideDebugButton();

          // Drawn at the size it has on the card, so nothing is resized.
          final shown = (shape.canvas.width * 0.84).roundToDouble();
          final ratio = shown / shape.screen.width;
          tester.view
            ..devicePixelRatio = ratio
            ..physicalSize = shape.screen * ratio;
          await app.advance(0.5);
          for (final button in find.byType(DebugMenuButton).evaluate()) {
            final left = tester.getTopLeft(find.byWidget(button.widget)).dx;
            expect(left, greaterThanOrEqualTo(shape.screen.width));
          }
          final picture = await _capture(tester);
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = shape.canvas;
          await tester.pumpWidget(
            _Card(
              caption: scene.captions[lang]!,
              picture: picture,
              shown: shown,
            ),
          );
          final image = await _capture(tester);
          await _save(
            tester,
            image,
            '${shape.name}/$lang/${scene.name}',
          );
          debugDisableShadows = true;
        });
      }
    }
  }
}

/// `make.sh` takes the alpha channel away afterwards: stores refuse it.
Future<void> _save(WidgetTester tester, ui.Image image, String name) =>
    tester.runAsync(() async {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_out/$name.png');
      await file.create(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
    });

/// Release builds have no developer menu; tests are debug builds.
void _hideDebugButton() {
  for (final button in find.byType(DebugMenuButton).evaluate()) {
    final render = button.renderObject!;
    (render.parentData! as StackParentData).right = -100;
    render.parent!.markNeedsLayout();
  }
}

/// The whole screen as it is now, in real pixels.
Future<ui.Image> _capture(WidgetTester tester) async {
  final view = tester.binding.renderViews.single;
  // The only way to the root layer; there is no boundary around the app.
  // ignore: invalid_use_of_protected_member
  final layer = view.layer! as OffsetLayer;
  final size = tester.view.physicalSize;
  return (await tester.runAsync(() => layer.toImage(Offset.zero & size)))!;
}

/// The caption over the app, which runs off the lower edge.
class _Card extends StatelessWidget {
  const _Card({
    required this.caption,
    required this.picture,
    required this.shown,
  });

  final String caption;
  final ui.Image picture;
  final double shown;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final u = c.maxWidth / 100;
      final height = shown * picture.height / picture.width;
      final radius = Radius.circular(5 * u);
      return Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF195B50),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 7 * u),
                  child: Center(
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w800,
                        fontSize: 7 * u,
                        height: 1.15,
                        color: ForestPalette.cream,
                      ),
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: radius),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x55000000),
                      blurRadius: 4 * u,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(top: radius),
                  child: RawImage(
                    image: picture,
                    width: shown,
                    height: height,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The banner of Google Play. No words but the name: it is the same in every
/// language.
class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  static const List<PieceType> _animals = [
    PieceType.pawn,
    PieceType.rook,
    PieceType.king,
    PieceType.queen,
    PieceType.bishop,
    PieceType.knight,
  ];

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF195B50),
    child: Stack(
      children: [
        const Positioned(
          left: -120,
          right: -120,
          top: 330,
          height: 420,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ForestPalette.leafLight,
              borderRadius: BorderRadius.all(Radius.elliptical(632, 210)),
            ),
          ),
        ),
        const Positioned(left: 110, top: 45, child: UhuView(size: 230)),
        const Positioned(
          left: 385,
          top: 95,
          child: Text(
            'Chess Paws',
            style: TextStyle(
              fontSize: 104,
              fontWeight: FontWeight.w800,
              color: ForestPalette.cream,
            ),
          ),
        ),
        Positioned(
          left: 100,
          right: 100,
          top: 318,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final type in _animals)
                AnimalPiece(piece: Piece(Side.white, type), size: 124),
            ],
          ),
        ),
      ],
    ),
  );
}
