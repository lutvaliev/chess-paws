import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Knows whether a closed page is still on its way out. While it is, taps
/// already reach the screen below, so the second tap of a double tap would
/// press something the child has not seen yet.
class LeavingPages extends NavigatorObserver {
  /// With reduced motion a page is gone at once: still longer than the pause
  /// inside a double tap.
  static const shortest = Duration(milliseconds: 400);

  final _leaving = <Route<dynamic>>{};
  Timer? _timer;

  bool get isLeaving => _leaving.isNotEmpty || (_timer?.isActive ?? false);

  /// Only real pops come here, never a back swipe that was cancelled.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;
    _timer?.cancel();
    _timer = Timer(shortest, () {});
    _leaving.add(route);
    // Completes when the page is disposed, whatever happens to its animation.
    unawaited(route.completed.whenComplete(() => _leaving.remove(route)));
  }

  /// Ends the pause; nobody needs it any more.
  void dispose() => _timer?.cancel();
}

final leavingPagesProvider = Provider<LeavingPages>((ref) {
  final pages = LeavingPages();
  ref.onDispose(pages.dispose);
  return pages;
});

/// Takes no taps while a page above is leaving.
class CalmAfterLeaving extends ConsumerStatefulWidget {
  const CalmAfterLeaving({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<CalmAfterLeaving> createState() => _CalmAfterLeavingState();
}

class _CalmAfterLeavingState extends ConsumerState<CalmAfterLeaving> {
  late final LeavingPages _pages;

  @override
  void initState() {
    super.initState();
    _pages = ref.read(leavingPagesProvider);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Gate(pages: _pages, child: widget.child);
}

class _Gate extends SingleChildRenderObjectWidget {
  const _Gate({required this.pages, super.child});

  final LeavingPages pages;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGate(pages);

  @override
  void updateRenderObject(BuildContext context, _RenderGate renderObject) =>
      renderObject.pages = pages;
}

/// Asks at the moment of the tap, so no rebuild can come too late and leave
/// the screen blocked.
class _RenderGate extends RenderProxyBox {
  _RenderGate(this.pages);

  LeavingPages pages;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      pages.isLeaving
      ? size.contains(position)
      : super.hitTest(result, position: position);
}
