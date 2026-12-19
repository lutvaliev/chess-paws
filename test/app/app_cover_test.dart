import 'package:chess_paws/app/app_cover.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The native cover itself (SceneDelegate.swift) needs a device or simulator.
void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('asks for uncovering after a new frame: ${platform.name}', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        AppCover.channel,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      await tester.pumpWidget(const AppCover(child: SizedBox()));
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      expect(calls, isEmpty, reason: 'nothing drawn yet');
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(calls, [if (platform == TargetPlatform.iOS) 'uncover']);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
