import 'dart:async';
import 'dart:math' as math;

import 'package:chess_paws/core/board/painters/animal_piece_painter.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/settings/forest_animal.dart';
import 'package:chess_paws/core/widgets/forest/chapter_emblem.dart';
import 'package:chess_paws/core/widgets/forest/forest_art.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/motion.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/core/widgets/setup_choices.dart';
import 'package:flutter/material.dart';

/// Where everything of the scene stands (docs/ux/parent_zone.md §9.1). The
/// origin is the top left of the scene, which is [width] wide.
@immutable
class BedtimeLayout {
  factory BedtimeLayout({
    required Size screen,
    required double width,
    required double scene,
    required AgeMode mode,
  }) {
    final toddler = mode == AgeMode.toddler;
    final (uhu, front, other) = screen.shortestSide >= 600
        ? (toddler ? 144.0 : 128.0, 160.0, 96.0)
        : screen.height < 620 || screen.width < 360
        ? (80.0, 88.0, 52.0)
        : (toddler ? 112.0 : 96.0, 112.0, 64.0);
    // What all of it needs under each other; less room (large text) makes
    // everything smaller together.
    final needed = uhu * 1.5 + front + other * 1.15 + 40;
    final k = math.min(1, scene / needed).toDouble();
    return BedtimeLayout._(
      width: width,
      scene: scene,
      uhu: uhu * k,
      front: front * k,
      others: other * k,
    );
  }

  const BedtimeLayout._({
    required this.width,
    required this.scene,
    required this.uhu,
    required this.front,
    required this.others,
  });

  final double width;

  /// Height of the scene. The hill goes on below it, under the words.
  final double scene;
  final double uhu;

  /// Sizes of the child's animal and of each of the others.
  final double front;
  final double others;

  double get hillTop => scene * 0.55;

  /// The child's animal, in the middle in front.
  Rect get frontRect => Rect.fromLTWH(
    (width - front) / 2,
    scene - front - 10,
    front,
    front,
  );

  /// One on each side of the front animal, three behind. None overlaps
  /// another one: every face can be seen, whoever sleeps in front.
  List<Rect> get otherRects {
    final f = frontRect;
    final side = f.bottom - others;
    final behind = f.top - others * 1.08;
    final step = others + 6;
    Rect at(double x, double y) => Rect.fromCenter(
      center: Offset(x, y + others / 2),
      width: others,
      height: others,
    );
    return [
      for (var i = -1; i <= 1; i++)
        at(width / 2 + i * step, i == 0 ? behind : behind + others * 0.08),
      at(f.left - others / 2, side),
      at(f.right + others / 2, side),
    ];
  }

  /// The "Zzz" of the child's animal: beside its head, above the neighbour
  /// on the right.
  Rect get zzzRect {
    final f = frontRect;
    final top = otherRects[2].bottom;
    final height = math.min(front * 0.34, otherRects[4].top - top - 2);
    return Rect.fromLTWH(f.right, top, height * 0.8, height);
  }

  Rect get blanket {
    final all = otherRects.reduce((a, b) => a.expandToInclude(b));
    final top = all.top + others * 0.62;
    return Rect.fromLTRB(
      math.max(6, all.left - others * 0.35),
      top,
      math.min(width - 6, all.right + others * 0.35),
      frontRect.bottom + 8,
    );
  }

  /// Uhu's picture; he sits on the branch below it.
  Rect get uhuRect => Rect.fromLTWH(
    (width - uhu) / 2,
    math.max(
      4,
      math.min(scene / 3 - uhu * 0.62, otherRects[1].top - uhu * 1.35),
    ),
    uhu,
    uhu,
  );
}

/// Dusk over a hill, Uhu on a branch and six animals asleep. 6–10: two lines
/// on the hill below them.
class BedtimeScene extends StatelessWidget {
  const BedtimeScene({
    required this.mode,
    required this.animal,
    required this.awake,
    required this.title,
    required this.text,
    required this.onUhu,
    required this.onTouch,
    super.key,
  });

  final AgeMode mode;

  /// The child's animal, in front.
  final ForestAnimal animal;

  /// Uhu speaks; otherwise he sleeps too.
  final bool awake;
  final String? title;
  final String? text;
  final VoidCallback onUhu;

  /// Anything else was touched.
  final VoidCallback onTouch;

  /// The scene shrinks this far for large text before the screen scrolls.
  static const double leastScene = 180;
  static const double _maxWidth = 720;
  static const _titleStyle = TextStyle(
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: ForestPalette.cream,
  );
  static const _textStyle = TextStyle(
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: ForestPalette.cream,
  );

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final text = this.text;
    return LayoutBuilder(
      builder: (context, c) {
        final bottom = MediaQuery.paddingOf(context).bottom;
        final width = math.min(c.maxWidth, _maxWidth);
        // Only a long nickname in very large text is wider than the screen.
        final widest = text == null
            ? 0.0
            : longestWordWidth(context, text, _textStyle);
        final textStyle = widest <= width - 40
            ? _textStyle
            : _textStyle.copyWith(
                fontSize: _textStyle.fontSize! * (width - 41) / widest,
              );
        final words = title == null || text == null
            ? bottom + 8
            : _height(context, title, _titleStyle, width - 40) +
                  _height(context, text, textStyle, width - 40) +
                  4 +
                  12 +
                  math.max(bottom, 20);
        final scene = math.max(leastScene, c.maxHeight - words);
        final layout = BedtimeLayout(
          screen: MediaQuery.sizeOf(context),
          width: width,
          scene: scene,
          mode: mode,
        );
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            width: c.maxWidth,
            height: scene + words,
            child: CustomPaint(
              painter: _DuskPainter(layout),
              child: Column(
                children: [
                  SizedBox(
                    width: width,
                    height: scene,
                    child: ExcludeSemantics(
                      child: _Sleepers(
                        layout: layout,
                        animal: animal,
                        awake: awake,
                        onUhu: onUhu,
                        onTouch: onTouch,
                      ),
                    ),
                  ),
                  if (title != null && text != null)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTouch,
                        // Said by the heading of the screen.
                        excludeFromSemantics: true,
                        child: ExcludeSemantics(
                          child: Container(
                            width: width,
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                            child: Column(
                              children: [
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: _titleStyle,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  text,
                                  key: const ValueKey('bedtime-see-you'),
                                  textAlign: TextAlign.center,
                                  style: textStyle,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static double _height(
    BuildContext context,
    String text,
    TextStyle style,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height + 1;
  }
}

class _Sleepers extends StatefulWidget {
  const _Sleepers({
    required this.layout,
    required this.animal,
    required this.awake,
    required this.onUhu,
    required this.onTouch,
  });

  final BedtimeLayout layout;
  final ForestAnimal animal;
  final bool awake;
  final VoidCallback onUhu;
  final VoidCallback onTouch;

  @override
  State<_Sleepers> createState() => _SleepersState();
}

class _SleepersState extends State<_Sleepers> with TickerProviderStateMixin {
  /// The front animal breathes for a while, then everything is still.
  static const _breathing = Duration(seconds: 30);

  late final AnimationController _sleep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  late final AnimationController _touch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    animationBehavior: AnimationBehavior.preserve,
  );
  Timer? _still;

  /// The animal that answers the last touch; 0 = the front one.
  var _touched = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!idleLoopsEnabled(context)) {
      _still?.cancel();
      _sleep.value = 0;
    } else if (_still == null) {
      _sleep.repeat(reverse: true).ignore();
      _still = Timer(_breathing, () {
        if (mounted) _sleep.animateBack(0).ignore();
      });
    }
  }

  @override
  void dispose() {
    _still?.cancel();
    _sleep.dispose();
    _touch.dispose();
    super.dispose();
  }

  List<Rect> get _places => [
    widget.layout.frontRect,
    ...widget.layout.otherRects,
  ];

  void _tap(Offset at) {
    final places = _places;
    _touched = math.max(0, places.indexWhere((r) => r.contains(at)));
    _touch.forward(from: 0).ignore();
    widget.onTouch();
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final places = _places;
    final animals = [
      widget.animal,
      for (final a in ForestAnimal.values)
        if (a != widget.animal) a,
    ];
    final uhu = layout.uhuRect;

    Widget sleeper(int i) => Positioned.fromRect(
      key: ValueKey('sleeper-${animals[i].name}'),
      rect: places[i],
      child: AnimatedBuilder(
        animation: Listenable.merge([_sleep, _touch]),
        builder: (context, _) {
          final answering = _touch.isAnimating && _touched == i;
          final breath = i == 0
              ? 0.02 * Curves.easeInOut.transform(_sleep.value)
              : 0.0;
          final answer = answering && !reduced
              ? 0.04 * math.sin(_touch.value * math.pi)
              : 0.0;
          return Transform.scale(
            scale: 1 + breath + answer,
            alignment: Alignment.bottomCenter,
            child: AnimalPiece(
              piece: animals[i].piece,
              size: places[i].width,
              asleep: true,
              outline: answering && reduced ? ForestPalette.cream : null,
            ),
          );
        },
      ),
    );

    return GestureDetector(
      key: const ValueKey('bedtime-scene'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => _tap(details.localPosition),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = animals.length - 1; i >= 0; i--) sleeper(i),
          Positioned.fromRect(
            rect: layout.zzzRect,
            child: const CustomPaint(
              painter: ZzzPainter(color: ForestPalette.cream),
            ),
          ),
          Positioned(
            left: uhu.left,
            top: uhu.top,
            child: UhuView(
              key: const ValueKey('bedtime-uhu'),
              size: layout.uhu,
              speaking: widget.awake,
              dozing: !widget.awake,
              arcColor: ForestPalette.cream,
              onTap: widget.onUhu,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sky, small stars, the hill with three trees, Uhu's branch and the leaf
/// blanket.
class _DuskPainter extends CustomPainter {
  const _DuskPainter(this.layout);

  final BedtimeLayout layout;

  /// Parts of the scene's width and of the sky above the branch; none behind
  /// Uhu.
  static const _stars = [
    (0.06, 0.20, 2.5),
    (0.14, 0.64, 2.0),
    (0.20, 0.38, 3.0),
    (0.27, 0.10, 2.0),
    (0.31, 0.78, 2.0),
    (0.08, 0.92, 2.5),
    (0.70, 0.14, 2.5),
    (0.76, 0.56, 2.0),
    (0.83, 0.28, 3.0),
    (0.90, 0.74, 2.5),
    (0.95, 0.12, 2.0),
    (0.70, 0.88, 2.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final left = (size.width - layout.width) / 2;
    final top = layout.hillTop;
    final rise = layout.scene * 0.1;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ForestPalette.duskSky,
    );
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(
        Offset(size.width * x, layout.uhuRect.center.dy * y),
        r,
        Paint()..color = ForestPalette.starFill,
      );
    }

    // Height of the hill's edge at [x].
    double edge(double x) {
      final t = x / size.width * 2 - 1;
      return top + rise * t * t;
    }

    final hill = Path()
      ..moveTo(0, edge(0))
      ..quadraticBezierTo(
        size.width / 2,
        2 * top - edge(0),
        size.width,
        edge(size.width),
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final tree = layout.scene / 400;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()
        ..colorFilter = ColorFilter.mode(
          ForestPalette.duskSky.withValues(alpha: 0.35),
          BlendMode.srcATop,
        ),
    );
    for (final (sprite, x, scale) in const [
      (ForestSprite.fir, 0.08, 2.0),
      (ForestSprite.fir, 0.20, 1.4),
      (ForestSprite.broadleaf, 0.89, 1.9),
    ]) {
      final at = left + layout.width * x;
      sprite.paint(
        canvas,
        Offset(at, edge(at) + 8),
        scale: scale * tree.clamp(0.5, 1.5),
      );
    }
    canvas
      ..restore()
      ..drawPath(hill, Paint()..color = ForestPalette.duskHill);

    _paintBranch(canvas, left);
    final blanket = layout.blanket.shift(Offset(left, 0));
    canvas
      ..drawOval(blanket, Paint()..color = ForestPalette.leafLight)
      ..drawOval(
        blanket,
        Paint()
          ..color = ForestPalette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  /// Comes in from the left edge and ends a little behind Uhu.
  void _paintBranch(Canvas canvas, double left) {
    final uhu = layout.uhuRect.shift(Offset(left, 0));
    final y = uhu.bottom - uhu.height * 0.02;
    final end = uhu.right + uhu.width * 0.35;
    final branch = Path()
      ..moveTo(-4, y + uhu.height * 0.22)
      ..quadraticBezierTo(uhu.left * 0.6, y + uhu.height * 0.04, end, y);
    final thick = math.max(6, uhu.width * 0.1).toDouble();
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas
      ..drawPath(branch, stroke(ForestPalette.ink, thick + 3))
      ..drawPath(branch, stroke(ForestPalette.trunk, thick));
    for (final (x, up, turn) in [
      (uhu.left - uhu.width * 0.45, true, -0.5),
      (uhu.right + uhu.width * 0.18, true, -0.7),
      (end, false, 0.5),
    ]) {
      canvas
        ..save()
        ..translate(x, y + (up ? -thick * 0.6 : thick * 0.5))
        ..rotate(turn);
      final leaf = Rect.fromLTWH(
        0,
        -uhu.width * 0.06,
        uhu.width * 0.24,
        uhu.width * 0.12,
      );
      canvas
        ..drawOval(leaf, Paint()..color = ForestPalette.leafDark)
        ..drawOval(leaf, stroke(ForestPalette.ink, 1.5))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DuskPainter old) =>
      old.layout.width != layout.width ||
      old.layout.scene != layout.scene ||
      old.layout.uhu != layout.uhu ||
      old.layout.front != layout.front;
}
