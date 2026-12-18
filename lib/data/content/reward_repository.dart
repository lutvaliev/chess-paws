import 'package:chess_paws/data/content/reward_models.dart';
import 'package:chess_paws/data/content/reward_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/content/reward_models.dart';

/// Loads `assets/content/rewards.json`.
class RewardContentRepository {
  RewardContentRepository(this._bundle, {void Function(String)? warn})
    : _warn = warn ?? debugPrint;

  final AssetBundle _bundle;
  final void Function(String message) _warn;

  static const rewardsKey = 'assets/content/rewards.json';

  /// Never throws: an unreadable file gives an empty catalog.
  Future<RewardCatalog> load() async {
    try {
      final catalog = parseRewards(
        await _bundle.loadString(rewardsKey, cache: false),
      );
      for (final problem in catalog.problems) {
        _warn('Content: reward skipped: $problem');
      }
      return catalog;
    } on Object catch (e) {
      _warn('Content: no rewards: $e');
      return RewardCatalog(problems: ['$e']);
    }
  }
}

/// All rewards in the app bundle.
final rewardCatalogProvider = FutureProvider<RewardCatalog>(
  (ref) => RewardContentRepository(rootBundle).load(),
);
