import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/board/chess_board.dart';
import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/board/painters/animal_shapes.dart';
import 'package:chess_paws/core/theme/chess_paws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _margin = 20; // units around the piece box
const _perUnit = 4; // pixels
const int _side = (100 + 2 * _margin) * _perUnit;

/// The pixels of a piece, with [_margin] units of space around its box.
Future<Uint8List> render(Piece piece, Costume? costume) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..translate(_margin * 4.0, _margin * 4.0);
  AnimalPiecePainter(
    piece: piece,
    colors: ChessPawsColors.glade,
    costume: costume,
  ).paint(canvas, const Size.square(100.0 * _perUnit));
  final image = await recorder.endRecording().toImage(_side, _side);
  final data = await image.toByteData();
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Box positions of the pixels in which [a] and [b] differ.
List<Offset> changed(Uint8List a, Uint8List b) => [
  for (var i = 0; i < a.length; i += 4)
    if (a[i] != b[i] || a[i + 1] != b[i + 1] || a[i + 2] != b[i + 2])
      Offset(
        (i ~/ 4 % _side + 0.5) / _perUnit - _margin,
        (i ~/ 4 ~/ _side + 0.5) / _perUnit - _margin,
      ),
];

void main() {
  test('costume ids match rewards.json', () {
    final rewards =
        jsonDecode(File('assets/content/rewards.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(
      [for (final c in Costume.values) c.id],
      unorderedEquals([
        for (final c in rewards['costumes'] as List<dynamic>)
          (c as Map<String, dynamic>)['id'],
      ]),
    );
    expect(Costume.byId(null), isNull);
    expect(Costume.byId('cape'), isNull);
  });

  for (final type in PieceType.values) {
    test('$type: costumes keep badge and eyes free (§7.4)', () async {
      final shape = animalShape(
        type,
        piecePalette(ChessPawsColors.glade, Side.white),
      );
      final plain = await render(Piece(Side.white, type), null);
      for (final costume in Costume.values) {
        final pixels = changed(
          plain,
          await render(Piece(Side.white, type), costume),
        );
        expect(pixels, isNotEmpty, reason: costume.id);
        final top = pixels.map((p) => p.dy).reduce((a, b) => a < b ? a : b);
        expect(top, greaterThanOrEqualTo(-1), reason: '${costume.id}: top');
        for (final eye in shape.eyes) {
          final nearest = pixels
              .map((p) => (p - eye).distance)
              .reduce((a, b) => a < b ? a : b);
          expect(nearest, greaterThan(4), reason: '${costume.id}: eye');
        }
        if (costume == Costume.scarfRed) {
          // Only the band and its tail change color.
          expect(
            pixels.every((p) => p.dy > 50 && p.dy < 90),
            isTrue,
            reason: 'mane and paddle tail keep their color',
          );
        } else {
          final nearest = pixels
              .map((p) => (p - shape.badgeCenter).distance)
              .reduce((a, b) => a < b ? a : b);
          expect(nearest, greaterThan(14), reason: '${costume.id}: badge');
        }
      }
    });

    test('$type: Moon wears nothing', () async {
      final plain = await render(Piece(Side.black, type), null);
      for (final costume in Costume.values) {
        expect(
          changed(plain, await render(Piece(Side.black, type), costume)),
          isEmpty,
          reason: costume.id,
        );
      }
    });
  }

  test('another costume repaints the piece', () {
    AnimalPiecePainter painter(Costume? costume) => AnimalPiecePainter(
      piece: Piece.whiteKing,
      colors: ChessPawsColors.glade,
      costume: costume,
    );
    expect(
      painter(Costume.hatStraw).shouldRepaint(painter(Costume.hatWinter)),
      isTrue,
    );
    expect(painter(null).shouldRepaint(painter(Costume.hatStraw)), isTrue);
    expect(
      painter(Costume.hatStraw).shouldRepaint(painter(Costume.hatStraw)),
      isFalse,
    );
  });

  group('CostumeScope', () {
    List<Costume?> worn(WidgetTester tester) => [
      for (final paint in tester.widgetList<CustomPaint>(
        find.byType(CustomPaint),
      ))
        if (paint.painter case final AnimalPiecePainter p) p.costume,
    ];
    final promotion = ChessBoard(
      position: Position.fromFen('7k/P7/8/8/8/8/8/K7 w - - 0 1'),
    );

    testWidgets('dresses the board and the promotion chooser', (tester) async {
      usePhoneScreen(tester);
      Widget app(String? id) => testApp(
        CostumeScope(costumeId: id, child: promotion),
        TestFeedback(),
      );
      await tester.pumpWidget(app('hat_straw'));
      expect(worn(tester), List.filled(3, Costume.hatStraw));

      for (final square in ['a7', 'a8']) {
        await tester.tapAt(
          tester.getCenter(find.byKey(ValueKey('sem-$square'))),
        );
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('promote-q')), findsOneWidget);
      expect(worn(tester), List.filled(7, Costume.hatStraw));
    });

    testWidgets('no scope or an unknown id: nothing is worn', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(testApp(promotion, TestFeedback()));
      expect(worn(tester), [null, null, null]);
      await tester.pumpWidget(
        testApp(
          CostumeScope(costumeId: 'cape', child: promotion),
          TestFeedback(),
        ),
      );
      expect(worn(tester), [null, null, null]);
    });
  });
}
