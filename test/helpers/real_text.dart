import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's own font, so widths are those on a phone. Call it in
/// `setUpAll`; it stays for the rest of the test file. (Goldens use the test
/// font: never call this in a golden file.)
Future<void> loadRealFont() async {
  final loader = FontLoader('Nunito');
  for (final weight in [500, 600, 700, 800]) {
    final bytes = File('assets/fonts/Nunito-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// What is wrong with the text now on screen: cut after the last line, a
/// word broken in the middle, or words outside the screen.
/// Looks only inside [within], if given.
List<String> textProblems(WidgetTester tester, {Finder? within}) {
  final screen =
      Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
  final problems = <String>[];
  final texts = within == null
      ? find.byType(RichText)
      : find.descendant(of: within, matching: find.byType(RichText));
  for (final element in texts.evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is! RenderParagraph || !paragraph.hasSize) continue;
    final text = paragraph.text.toPlainText();
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text)) continue;
    if (paragraph.didExceedMaxLines) problems.add('cut: "$text"');
    for (final word in RegExp(
      r"[\p{L}\p{N}'’]+",
      unicode: true,
    ).allMatches(text)) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
      );
      if ({for (final b in boxes) b.top.round()}.length > 1) {
        problems.add('broken word "${word[0]}" in "$text"');
      }
      for (final b in boxes) {
        final left = paragraph.localToGlobal(Offset(b.left, b.top)).dx;
        final right = paragraph.localToGlobal(Offset(b.right, b.top)).dx;
        if (left < screen.left - 0.5 || right > screen.right + 0.5) {
          problems.add('outside the screen: "${word[0]}" in "$text"');
        }
      }
    }
  }
  return problems;
}

/// Uhu's real lines in [lang], for `FakeVoice(texts: ...)`: the bubbles of
/// the 6-10 mode show them.
Map<String, String> voiceTexts(String lang) {
  final json =
      jsonDecode(File('assets/content/voice_lines.json').readAsStringSync())
          as Map<String, Object?>;
  return {
    for (final MapEntry(:key, :value)
        in (json['lines']! as Map<String, Object?>).entries)
      key: (value! as Map<String, Object?>)[lang]! as String,
  };
}
