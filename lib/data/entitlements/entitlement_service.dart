import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Decides access to content tiers (D-005). Stub until purchases exist
/// (Stage 8): with [kUnlockAll] everything is accessible and no paywall or
/// lock is ever shown. Later: rules from `assets/content/entitlements.json`
/// plus purchase state.
class EntitlementService {
  const EntitlementService({this.unlockAll = kUnlockAll});

  /// Build flag; `true` until purchases are wired up.
  final bool unlockAll;

  /// Whether content of [tier] may be played.
  bool canAccess(ContentTier tier) => unlockAll || tier == ContentTier.free;
}

final entitlementServiceProvider = Provider<EntitlementService>(
  (ref) => const EntitlementService(),
);
