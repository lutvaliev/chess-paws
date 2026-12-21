/// Build-time feature flags.
library;

import 'package:flutter/foundation.dart';

/// Shows the temporary board playground (D-014) in debug builds only, so it
/// can never ship in a release build.
const bool kShowPlayground = kDebugMode;

/// Unlocks all content tiers until purchases are wired up (D-005). While
/// `true`, no paywall, price or premium lock is ever shown.
const bool kUnlockAll = true;

// The owner fills in these three before release (`dart run
// tools/release_check.dart` fails while one is empty). They are shown to
// parents on the in-app privacy page as plain text, never as a link; while
// any is empty, the contact section is left out.

/// Developer name (person or company) on the privacy page.
const String kDeveloperName = '';

/// Privacy contact address on the privacy page.
const String kContactEmail = '';

/// The date the privacy policy takes effect, as parents should read it.
const String kPrivacyEffectiveDate = '';
