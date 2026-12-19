import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Colors of a [WideButton].
enum WideButtonStyle {
  /// The main action.
  main(ForestPalette.playGreen, Colors.white),

  /// Beside a main action.
  secondary(ForestPalette.bubble, ForestPalette.ink, ForestPalette.inkSoft),

  /// Leads to deleting something.
  danger(ForestPalette.bubble, ForestPalette.danger, ForestPalette.danger),

  /// Deletes now.
  dangerNow(ForestPalette.danger, Colors.white)
  ;

  const WideButtonStyle(this.fill, this.ink, [this.edge]);

  final Color fill;
  final Color ink;
  final Color? edge;
}

/// The one main action of a 6–10 screen: a green button with a picture and
/// words, at least 56 pt high. It grows with the text, words are never cut.
class WideButton extends ConsumerWidget {
  const WideButton({
    required this.text,
    required this.onPressed,
    this.icon,
    this.style = WideButtonStyle.main,
    this.fullTextScale = false,
    this.autofocus = false,
    super.key,
  });

  final String text;

  /// `null`: words only.
  final Widget? icon;

  /// `null`: not now.
  final VoidCallback? onPressed;
  final WideButtonStyle style;

  /// Text up to 200 % and the full width (screens for adults).
  final bool fullTextScale;
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: fullTextScale ? double.infinity : 360,
    ),
    child: FilledButton(
      autofocus: autofocus,
      style: FilledButton.styleFrom(
        backgroundColor: style.fill,
        foregroundColor: style.ink,
        disabledBackgroundColor: style.fill,
        disabledForegroundColor: style.ink,
        side: style.edge == null
            ? null
            : BorderSide(color: style.edge!, width: 2),
        minimumSize: const Size(double.infinity, 56),
        padding: EdgeInsets.symmetric(
          horizontal:
              fullTextScale && MediaQuery.textScalerOf(context).scale(1) > 1.5
              ? 8
              : 16,
          vertical: 8,
        ),
      ),
      onPressed: onPressed == null
          ? null
          : () {
              ref.read(sfxServiceProvider).play(Sfx.uiTap);
              ref.read(hapticsServiceProvider).play(Haptic.light);
              onPressed!();
            },
      child: icon == null ? _words(context) : _withIcon(context, icon!),
    ),
  );

  static const _textStyle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w800,
  );

  Widget _words(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    textScaler: fullTextScale ? null : UhuBubble.scalerOf(context),
    style: _textStyle,
  );

  Widget _withIcon(BuildContext context, Widget icon) => LayoutBuilder(
    builder: (context, c) {
      final size = IconTheme.of(context).size ?? 24;
      // Above the words when large text leaves no room beside them.
      final above =
          fullTextScale &&
          longestWordWidth(context, text, _textStyle) > c.maxWidth - size - 20;
      return above
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: icon),
                const SizedBox(height: 4),
                _words(context),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(child: icon),
                const SizedBox(width: 10),
                Flexible(child: _words(context)),
              ],
            );
    },
  );
}
