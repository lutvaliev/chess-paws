import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/uhu_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A tappable sticker, costume or theme with its name (6–10). A [hidden]
/// one answers with a small tilt and the sleeping sound.
class RewardTile extends ConsumerStatefulWidget {
  const RewardTile({
    required this.label,
    required this.hidden,
    required this.onTap,
    required this.art,
    this.name,
    this.checked,
    super.key,
  });

  final String label;
  final bool hidden;

  /// Plays its own sound, except for [hidden] tiles.
  final VoidCallback onTap;

  /// [solidEdge]: the answer to a tap on a hidden tile without motion.
  final Widget Function({required bool solidEdge}) art;

  /// Shown under the art.
  final String? name;

  /// Not `null`: a choice out of a group.
  final bool? checked;

  static const nameStyle = TextStyle(
    fontSize: 14,
    height: bubbleLineHeight,
    fontWeight: FontWeight.w700,
    color: ForestPalette.ink,
  );
  static const double nameGap = 4;
  static const nameLines = 3;

  static TextPainter _measure(
    BuildContext context,
    String name,
    double width,
  ) => TextPainter(
    text: TextSpan(
      text: name,
      style: DefaultTextStyle.of(context).style.merge(nameStyle),
    ),
    textDirection: TextDirection.ltr,
    textScaler: UhuBubble.scalerOf(context),
    maxLines: nameLines,
  )..layout(maxWidth: width);

  /// Height a [name] takes under art of this [width].
  static double nameHeight(BuildContext context, String? name, double width) {
    if (name == null) return 0;
    final painter = _measure(context, name, width);
    final height = painter.height;
    painter.dispose();
    return height + nameGap;
  }

  /// The largest number of columns, [most] or fewer, at which no name
  /// breaks inside a word or is cut.
  static int columnsFor(
    BuildContext context,
    Iterable<String> names, {
    required int most,
    required double width,
    required double gap,
  }) {
    var widest = 0.0;
    for (final word in names.expand((name) => name.split(' '))) {
      final painter = _measure(context, word, double.infinity);
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    bool isCut(String name, double tile) {
      final painter = _measure(context, name, tile);
      final cut = painter.didExceedMaxLines;
      painter.dispose();
      return cut;
    }

    for (var n = most; n > 1; n--) {
      // A little less: a word as wide as the tile may still break.
      final tile = (width - gap * (n - 1)) / n - 2;
      if (widest <= tile && !names.any((name) => isCut(name, tile))) return n;
    }
    return 1;
  }

  @override
  ConsumerState<RewardTile> createState() => _RewardTileState();
}

class _RewardTileState extends ConsumerState<RewardTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _answer = AnimationController(vsync: this);
  var _pressed = false;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.hidden) {
      ref.read(sfxServiceProvider).play(Sfx.mapSleeping);
      ref.read(hapticsServiceProvider).play(Haptic.selection);
      _answer.duration = Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 300 : 240,
      );
      unawaited(_answer.forward(from: 0));
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final name = widget.name;
    return Semantics(
      button: true,
      checked: widget.checked,
      inMutuallyExclusiveGroup: widget.checked == null ? null : true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _tap,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.96 : 1,
          duration: const Duration(milliseconds: 100),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _answer,
                builder: (context, _) => Transform.rotate(
                  angle: reduced
                      ? 0
                      : 3 *
                            math.pi /
                            180 *
                            math.sin(_answer.value * 2 * math.pi),
                  child: widget.art(
                    solidEdge: reduced && _answer.isAnimating,
                  ),
                ),
              ),
              if (name != null)
                Padding(
                  padding: const EdgeInsets.only(top: RewardTile.nameGap),
                  child: Text(
                    name,
                    maxLines: RewardTile.nameLines,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: UhuBubble.scalerOf(context),
                    style: RewardTile.nameStyle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Starts a group: a heading for 6–10, a dotted trail line for 3–5 (spoken
/// by the screen reader in both modes).
class GroupStart extends StatelessWidget {
  const GroupStart({
    required this.title,
    required this.showText,
    this.first = false,
    super.key,
  });

  final String title;
  final bool showText;

  /// No trail line above the first group.
  final bool first;

  static const _style = TextStyle(
    fontSize: 18,
    height: bubbleLineHeight,
    fontWeight: FontWeight.w800,
    color: ForestPalette.ink,
  );

  static double heightFor(
    BuildContext context, {
    required bool showText,
    required bool first,
  }) => showText
      ? UhuBubble.scalerOf(context).scale(18) * bubbleLineHeight + 16
      : first
      ? 8
      : 24;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: title,
    excludeSemantics: true,
    child: SizedBox(
      height: heightFor(context, showText: showText, first: first),
      width: double.infinity,
      child: showText
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: UhuBubble.scalerOf(context),
                style: _style,
              ),
            )
          : first
          ? null
          : const CustomPaint(painter: _TrailPainter()),
    ),
  );
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ForestPalette.pathScuff;
    final count = (size.width / 14).floor();
    final start = (size.width - (count - 1) * 14) / 2;
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(Offset(start + i * 14, size.height / 2), 3, paint);
    }
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) => false;
}

/// The 24 pt fade at the bottom that shows there is more.
class BottomFade extends StatelessWidget {
  const BottomFade({required this.child, super.key});

  static const double height = 24;

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      const Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: height,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00FFFBF2), ForestPalette.cream],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
