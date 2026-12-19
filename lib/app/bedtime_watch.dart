import 'dart:async';

import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/data/screen_time/activity_limit.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Leads from a menu to the bedtime screen when the limit is reached, as
/// soon as no finger is on the screen (docs/ux/parent_zone.md §10.2).
class BedtimeWatch extends ConsumerStatefulWidget {
  const BedtimeWatch({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<BedtimeWatch> createState() => _BedtimeWatchState();
}

class _BedtimeWatchState extends ConsumerState<BedtimeWatch> {
  late final PlayActivities _activities;
  final _fingers = <int>{};

  @override
  void initState() {
    super.initState();
    _activities = ref.read(playActivitiesProvider)..addListener(_checkSoon);
    ref.listenManual(
      screenTimeProvider.select((s) => s.limitReached),
      (_, _) => _checkSoon(),
    );
  }

  @override
  void dispose() {
    _activities.removeListener(_checkSoon);
    super.dispose();
  }

  /// After the current event: a tap that ends now may open another screen.
  void _checkSoon() => scheduleMicrotask(() {
    if (!mounted || _fingers.isNotEmpty || _activities.isRunning) return;
    if (!ref.read(screenTimeProvider).limitReached) return;
    final router = ref.read(routerProvider);
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (isChildScreen(path)) router.go(AppRoutes.bedtime);
  });

  void _lift(PointerEvent event) {
    _fingers.remove(event.pointer);
    _checkSoon();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => _fingers.add(e.pointer),
    onPointerUp: _lift,
    onPointerCancel: _lift,
    child: widget.child,
  );
}
