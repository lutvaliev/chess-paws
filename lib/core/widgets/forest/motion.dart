import 'package:flutter/widgets.dart';

/// Test hook: when `true`, endless idle loops (bounces, breathing, sways)
/// stay still so `pumpAndSettle` can settle. Like `timeDilation`, only
/// tests change it. One-shot animations are unaffected.
bool debugDisableIdleLoops = false;

/// Whether endless idle loops may run here: not with reduced motion
/// (`MediaQuery.disableAnimations`) and not in tests that disable them.
bool idleLoopsEnabled(BuildContext context) =>
    !debugDisableIdleLoops && !MediaQuery.disableAnimationsOf(context);
