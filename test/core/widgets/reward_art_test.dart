import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/board/costume.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/game_picture.dart';
import 'package:chess_paws/core/widgets/neutral_paw.dart';
import 'package:chess_paws/core/widgets/opponent_face.dart';
import 'package:chess_paws/core/widgets/rewards/reward_frame.dart';
import 'package:chess_paws/core/widgets/rewards/sticker.dart';
import 'package:chess_paws/core/widgets/rewards/wardrobe_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rewards =
      jsonDecode(File('assets/content/rewards.json').readAsStringSync())
          as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String key) =>
      (rewards[key] as List<dynamic>).cast();
  final stickers = [
    for (final s in list('stickers'))
      (
        kind: (s['art'] as Map<String, dynamic>)['kind'] as String,
        id: (s['art'] as Map<String, dynamic>)['id'] as String,
      ),
  ];

  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(key: const ValueKey('art'), child: child),
      ),
    ),
  );

  Future<String> pixels(WidgetTester tester) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('art')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData();
      image.dispose();
      return data!.buffer.asUint8List();
    });
    return base64Encode(bytes!);
  }

  testWidgets('every sticker of rewards.json has its own picture', (
    tester,
  ) async {
    for (final state in StickerState.values) {
      final seen = <String, String>{};
      for (final (:kind, :id) in stickers) {
        expect(Sticker.knows(kind, id), isTrue, reason: '$kind.$id');
        await show(
          tester,
          Sticker(kind: kind, id: id, size: 100, state: state),
        );
        expect(find.byType(NeutralPaw), findsNothing, reason: '$kind.$id');
        final same = seen[await pixels(tester)];
        expect(same, isNull, reason: '$kind.$id looks like $same ($state)');
        seen[await pixels(tester)] = '$kind.$id';
      }
    }
  });

  testWidgets('unknown art shows the neutral paw', (tester) async {
    final unknown = <Widget>[
      for (final state in StickerState.values)
        for (final (kind, id) in const [
          ('dragon', 'bunny'),
          ('animal', 'dragon'),
          ('chapter', 'dragon'),
          ('minigame', 'dragon'),
          ('opponent', 'dragon'),
          ('leaf', 'leaf_99'),
          ('', ''),
        ])
          Sticker(kind: kind, id: id, size: 100, state: state),
      const GamePicture(gameId: 'dragon'),
      const OpponentFace(id: 'dragon', size: 60),
      const CostumeTileArt(costumeId: 'cape', size: 100),
      const ThemeTileArt(themeId: 'lava', size: 100),
    ];
    for (final widget in unknown) {
      await show(tester, widget);
      expect(tester.takeException(), isNull);
      expect(find.byType(NeutralPaw), findsOneWidget);
    }
  });

  testWidgets('costume and theme tiles differ from each other', (tester) async {
    final seen = <String>{};
    final tiles = <Widget>[
      for (final id in [null, for (final c in list('costumes')) c['id']])
        CostumeTileArt(
          costumeId: id as String?,
          animal: ForestAnimal.fox,
          size: 100,
        ),
      for (final t in list('themes'))
        ThemeTileArt(themeId: t['id'] as String, size: 100),
    ];
    for (final tile in tiles) {
      await show(tester, tile);
      expect(find.byType(NeutralPaw), findsNothing);
      expect(seen.add(await pixels(tester)), isTrue, reason: '$tile');
    }
  });

  testWidgets('undiscovered costumes have clearly different outlines', (
    tester,
  ) async {
    final shapes = <String, Set<int>>{};
    for (final costume in Costume.values) {
      await show(
        tester,
        CostumeTileArt(
          costumeId: costume.id,
          size: 100,
          state: RewardTileState.undiscovered,
        ),
      );
      final rgba = base64Decode(await pixels(tester));
      shapes[costume.id] = {
        // Dark pixels inside the dashed frame.
        for (var i = 0; i < rgba.length; i += 4)
          if (rgba[i] < 0xA0 &&
              i ~/ 4 % 100 > 8 &&
              i ~/ 4 % 100 < 92 &&
              i ~/ 400 > 8 &&
              i ~/ 400 < 92)
            i ~/ 4,
      };
    }
    for (final MapEntry(key: a, value: shapeA) in shapes.entries) {
      expect(shapeA, isNotEmpty, reason: a);
      for (final MapEntry(key: b, value: shapeB) in shapes.entries) {
        if (a == b) continue;
        final common = shapeA.intersection(shapeB).length;
        expect(
          common / shapeA.union(shapeB).length,
          lessThan(0.75),
          reason: '$a and $b',
        );
      }
    }
  });

  testWidgets('the new star is only on new rewards', (tester) async {
    for (final state in StickerState.values) {
      await show(
        tester,
        Sticker(kind: 'leaf', id: 'leaf_1', size: 100, state: state),
      );
      expect(
        find.byType(NewStar),
        state == StickerState.isNew ? findsOneWidget : findsNothing,
      );
    }
  });

  test('all reward art is registered in the manifest', () {
    final manifest = AssetManifest.parse(
      File('assets/manifest.yaml').readAsStringSync(),
    );
    final keys = [
      for (final (:kind, :id) in stickers) 'sticker.$kind.$id',
      for (final c in list('costumes')) 'costume.${c['id']}',
      for (final t in list('themes')) 'theme.${t['id']}',
      'reward.quest_leaf',
      'reward.new_star',
      'reward.album',
      'reward.wardrobe',
    ];
    for (final key in keys) {
      expect(manifest[key]?.kind, 'painted', reason: key);
    }
  });
}
