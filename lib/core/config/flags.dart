/// Build-time feature flags.
library;

import 'package:flutter/foundation.dart';

/// Shows the temporary board playground (D-014) in debug builds only, so it
/// can never ship in a release build.
const bool kShowPlayground = kDebugMode;

/// Unlocks all content tiers until purchases are wired up (D-005). While
/// `true`, no paywall, price or premium lock is ever shown.
const bool kUnlockAll = true;

/// Privacy contact shown to parents on the in-app privacy page. Empty until
/// the owner fills it in before release; while empty, the contact section is
/// left out. Shown as plain text only: never a link.
const String kContactEmail = '';
