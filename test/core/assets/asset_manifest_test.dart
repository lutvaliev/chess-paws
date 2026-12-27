import 'dart:io';

import 'package:chess_paws/chess/chess.dart';
import 'package:chess_paws/core/assets/asset_manifest.dart';
import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/board/board_types.dart';
import 'package:chess_paws/core/board/piece_set.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssetManifest.parse', () {
    test('maps keys to bundle paths', () {
      final m = AssetManifest.parse('''
version: 1
assets:
  sfx.board.move:
    kind: audio
    path: audio/sfx/move.m4a
    status: placeholder
  piece.sun.fox:
    kind: painted
''');
      expect(m.bundlePathFor('sfx.board.move'), 'assets/audio/sfx/move.m4a');
      expect(m['piece.sun.fox']?.kind, 'painted');
      expect(m['piece.sun.fox']?.status, 'placeholder');
      expect(m.bundlePathFor('piece.sun.fox'), isNull);
      expect(m.bundlePathFor('missing'), isNull);
    });

    test('empty assets', () {
      expect(AssetManifest.parse('version: 1\nassets: {}\n').entries, isEmpty);
      expect(AssetManifest.parse('version: 1\n').entries, isEmpty);
    });

    test('rejects malformed documents', () {
      expect(() => AssetManifest.parse('- a\n- b\n'), throwsFormatException);
      expect(
        () => AssetManifest.parse('assets: [1, 2]\n'),
        throwsFormatException,
      );
      expect(
        () => AssetManifest.parse('assets:\n  a:\n    path: x\n'),
        throwsFormatException,
      );
      expect(
        () => AssetManifest.parse('assets: {a: [}'),
        throwsFormatException,
      );
    });
  });

  group('assets/manifest.yaml', () {
    final manifest = AssetManifest.parse(
      File('assets/manifest.yaml').readAsStringSync(),
    );

    test('every sound effect has an entry and a file', () {
      for (final sfx in Sfx.values) {
        final path = manifest.bundlePathFor(sfx.key);
        expect(path, isNotNull, reason: sfx.key);
        expect(File(path!).existsSync(), isTrue, reason: path);
      }
    });

    test('every referenced file exists and is bundled', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final MapEntry(:key, :value) in manifest.entries.entries) {
        final path = value.bundlePath;
        if (path == null) continue;
        expect(File(path).existsSync(), isTrue, reason: key);
        final dir = path.substring(0, path.lastIndexOf('/') + 1);
        expect(pubspec, contains('- $dir'), reason: '$dir not in pubspec');
      }
    });

    test('all pieces of both sets are registered', () {
      for (final side in Side.values) {
        for (final type in PieceType.values) {
          for (final pieces in PieceSet.values) {
            final key = pieceAssetKey(Piece(side, type), pieces);
            expect(manifest[key], isNotNull, reason: key);
          }
        }
      }
    });
  });
}
