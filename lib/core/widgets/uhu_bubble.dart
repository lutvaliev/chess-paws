import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:flutter/material.dart';

/// Line height of all text in Uhu's bubbles.
const double bubbleLineHeight = 1.25;

/// Smallest font a bubble shrinks to before it scrolls.
const double bubbleMinFontSize = 12;

/// The largest font size from [largest] down to [bubbleMinFontSize] at which
/// [text] fits in [width] × [height] without breaking a word. [style]: the
/// one it is shown in, with its font.
double fitBubbleFont(
  String text,
  TextScaler scaler, {
  required TextStyle style,
  required double width,
  required double height,
  required double largest,
}) {
  for (var size = largest; size >= bubbleMinFontSize; size -= 1) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: size, height: bubbleLineHeight),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final fits = painter.height <= height && painter.minIntrinsicWidth <= width;
    painter.dispose();
    if (fits) return size;
  }
  return bubbleMinFontSize;
}

/// Uhu's speech bubble of the album, the wardrobe and the daily quest: text
/// for 6–10, a [picture] for 3–5 when a line cannot be heard (lesson.md
/// §8.4). Never taller than [maxHeight]: long text gets a smaller font.
class UhuBubble extends StatelessWidget {
  const UhuBubble({
    required this.maxHeight,
    this.text,
    this.picture,
    super.key,
  });

  final String? text;
  final Widget? picture;
  final double maxHeight;

  static const double _font = 17;
  static const double _chrome = 2 * 8 + 2 * 2;

  /// Height for [lines] lines of text with the text size of [context].
  static double heightFor(BuildContext context, int lines) =>
      scalerOf(context).scale(_font) * bubbleLineHeight * lines + _chrome + 2;

  /// Screens support text up to 1.5× (rewards.md §10).
  static TextScaler scalerOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    final scaler = scalerOf(context);
    final style = DefaultTextStyle.of(context).style.merge(
      const TextStyle(
        height: bubbleLineHeight,
        fontWeight: FontWeight.w600,
        color: ForestPalette.ink,
      ),
    );
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ForestPalette.bubble,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ForestPalette.ink, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: text == null
                ? picture
                : LayoutBuilder(
                    builder: (context, c) => SingleChildScrollView(
                      child: Text(
                        text,
                        textScaler: scaler,
                        style: style.copyWith(
                          fontSize: fitBubbleFont(
                            text,
                            scaler,
                            style: style,
                            width: c.maxWidth - 2,
                            height: maxHeight - _chrome,
                            largest: _font,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
