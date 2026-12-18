import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one main action of a 6–10 screen: a green button with a picture and
/// words, at least 56 pt high. It grows with the text, words are never cut.
class WideButton extends ConsumerWidget {
  const WideButton({
    required this.text,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  final String text;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 360),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: ForestPalette.playGreen,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      onPressed: () {
        ref.read(sfxServiceProvider).play(Sfx.uiTap);
        ref.read(hapticsServiceProvider).play(Haptic.light);
        onPressed();
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(child: icon),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              textScaler: UhuBubble.scalerOf(context),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}
