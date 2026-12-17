/// Build-time feature flags.
library;

import 'package:flutter/foundation.dart';

/// Shows the temporary board playground (D-014) in debug builds only, so it
/// can never ship in a release build.
const bool kShowPlayground = kDebugMode;
