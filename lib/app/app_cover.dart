import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// On iOS a plain view covers the app while it is in the background, so the
/// app switcher shows neither the parent zone nor the nickname (D-027; see
/// `ScreenCover` in `ios/Runner/SceneDelegate.swift`). This widget says when
/// the app has drawn itself again and the cover may go.
class AppCover extends StatefulWidget {
  const AppCover({required this.child, super.key});

  static const channel = MethodChannel('chess_paws/cover');

  final Widget child;

  @override
  State<AppCover> createState() => _AppCoverState();
}

class _AppCoverState extends State<AppCover> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    _lifecycle = AppLifecycleListener(onShow: () => unawaited(_uncover()));
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _uncover() async {
    // The first frame is built when the second one ends; by then it has been
    // handed to the screen.
    for (var i = 0; i < 2; i++) {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    try {
      await AppCover.channel.invokeMethod<void>('uncover');
    } on Exception catch (e) {
      // The native side takes the cover away by itself after a moment.
      debugPrint('App cover: ${e.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
