import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/not_found_screen.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/daily/daily_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/minigames/minigame_play.dart';
import 'package:chess_paws/features/minigames/minigame_screen.dart';
import 'package:chess_paws/features/minigames/minigames_hub_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/child_profile_screen.dart';
import 'package:chess_paws/features/parent_zone/data_screen.dart';
import 'package:chess_paws/features/parent_zone/grown_ups_screen.dart';
import 'package:chess_paws/features/parent_zone/language_sound_screen.dart';
import 'package:chess_paws/features/parent_zone/progress_screen.dart';
import 'package:chess_paws/features/parent_zone/time_limit_screen.dart';
import 'package:chess_paws/features/parent_zone/zone_home_screen.dart';
import 'package:chess_paws/features/play_vs_ai/game_screen.dart';
import 'package:chess_paws/features/play_vs_ai/opponents_screen.dart';
import 'package:chess_paws/features/playground/full_game_screen.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:chess_paws/features/playground/playground_menu_screen.dart';
import 'package:chess_paws/features/playground/sandbox_screen.dart';
import 'package:chess_paws/features/rewards/album_screen.dart';
import 'package:chess_paws/features/rewards/sticker_screen.dart';
import 'package:chess_paws/features/rewards/wardrobe_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

export 'package:chess_paws/core/routing/app_routes.dart';

/// Whether [path] is closed while the daily limit is reached: everything
/// except the first launch, the parent zone and bedtime itself.
bool isChildScreen(String path) =>
    path != AppRoutes.welcome &&
    path != AppRoutes.bedtime &&
    !path.startsWith(AppRoutes.grownUps);

/// Restoration id of the router's navigator. Together with
/// [appRestorationScopeId] on the app, the system keeps the current location
/// when it ends the process in the background, and hands it back when the
/// child returns: the same screen opens again, from its start (no state
/// inside a screen is restored). A normal launch gets no saved state and
/// opens `initialLocation`. No release route
/// uses `extra`, which go_router would keep too.
const routerRestorationScopeId = 'router';

/// Restoration id of the whole app (`MaterialApp.restorationScopeId`).
const appRestorationScopeId = 'app';

/// The app router. While the daily limit is reached every way to a child
/// screen ends at bedtime, also at app start (docs/ux/parent_zone.md §10).
final routerProvider = Provider<GoRouter>((ref) {
  // Unknown settings (database unreadable) open the map, not the setup.
  final firstLaunch = !(ref.read(bootSettingsProvider)?.onboarded ?? true);
  // Only the first location a router resolves can come from the system's
  // saved state (see [routerRestorationScopeId]).
  var firstResolution = true;
  final router = GoRouter(
    initialLocation: firstLaunch ? AppRoutes.welcome : AppRoutes.map,
    restorationScopeId: routerRestorationScopeId,
    observers: [ref.read(leavingPagesProvider)],
    redirect: (context, state) {
      final path = state.uri.path;
      final first = firstResolution;
      firstResolution = false;
      // The parent zone is never restored: a launch that would begin in it
      // (only a restored one can) opens the map. go_router runs this
      // redirect again for the map, so bedtime still wins. This checks the
      // base location only: enter the zone with `go`, never `push`, or a
      // restored pushed page would skip this check.
      if (first && path.startsWith(AppRoutes.grownUps)) return AppRoutes.map;
      final reached = ref.read(screenTimeProvider).limitReached;
      if (path == AppRoutes.bedtime) return reached ? null : AppRoutes.map;
      return reached && isChildScreen(path) ? AppRoutes.bedtime : null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        // The ungated setup is for the first launch only (D-024); the debug
        // menu passes `extra` to see it again.
        redirect: (context, state) {
          if (kShowPlayground && state.extra == true) return null;
          final settings =
              ref.read(storedSettingsProvider).value ??
              ref.read(bootSettingsProvider);
          return (settings?.onboarded ?? false) ? AppRoutes.map : null;
        },
        builder: (context, state) =>
            const ScreenTimeExempt(child: OnboardingScreen()),
      ),
      GoRoute(
        path: AppRoutes.bedtime,
        pageBuilder: (context, state) => _fadePage(
          context,
          state,
          ScreenTimeExempt(
            child: BedtimeScreen(
              entry:
                  BedtimeEntry.values.asNameMap()[state
                      .uri
                      .queryParameters[AppRoutes.bedtimeEntryParam]] ??
                  BedtimeEntry.usual,
            ),
          ),
          time: const Duration(milliseconds: 600),
          reducedTime: const Duration(milliseconds: 200),
        ),
      ),
      GoRoute(
        path: AppRoutes.map,
        pageBuilder: (context, state) => _MapPage(
          key: state.pageKey,
          restorationId: state.pageKey.value,
          child: const _MapPlace(),
        ),
        // Nested under the map so "back" (also Android back) returns there.
        routes: [
          GoRoute(
            path: AppRoutes.lessonPattern,
            builder: (context, state) => LessonScreen(
              lessonId: state.pathParameters[AppRoutes.lessonIdParam] ?? '',
            ),
          ),
          // The gate stands in front of the whole zone, so also of its
          // sub-screens, dialogs and the license page.
          ShellRoute(
            builder: (context, state, child) => ScreenTimeExempt(
              child: GrownUpsScreen(
                location: state.uri.path,
                child: child,
              ),
            ),
            routes: [
              GoRoute(
                path: 'grown-ups',
                builder: (context, state) => const ZoneHomeScreen(),
                routes: [
                  GoRoute(
                    path: 'progress',
                    builder: (context, state) => const ProgressScreen(),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ChildProfileScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const LanguageSoundScreen(),
                  ),
                  GoRoute(
                    path: 'time',
                    builder: (context, state) => const TimeLimitScreen(),
                  ),
                  GoRoute(
                    path: 'data',
                    builder: (context, state) => const DataScreen(),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'minigames',
            builder: (context, state) => const MinigamesHubScreen(),
            routes: [
              GoRoute(
                path: AppRoutes.minigamePattern,
                builder: (context, state) => MinigameScreen(
                  levelId:
                      state.pathParameters[AppRoutes.minigameIdParam] ?? '',
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'play',
            builder: (context, state) =>
                const SettingsReady(child: OpponentsScreen()),
            routes: [
              GoRoute(
                path: ':${AppRoutes.opponentIdParam}',
                builder: (context, state) => SettingsReady(
                  child: GameScreen(
                    opponentId:
                        state.pathParameters[AppRoutes.opponentIdParam] ?? '',
                    lessonId:
                        state.uri.queryParameters[AppRoutes.gameLessonParam],
                  ),
                ),
              ),
            ],
          ),
          // Before the album: the tabs replace each other, so "back" from
          // the wardrobe leads to the map.
          GoRoute(
            path: 'album/wardrobe',
            builder: (context, state) => const WardrobeScreen(),
          ),
          GoRoute(
            path: 'album',
            builder: (context, state) => const AlbumScreen(),
            routes: [
              GoRoute(
                path: 'sticker/:${AppRoutes.stickerIdParam}',
                pageBuilder: (context, state) => _fadePage(
                  context,
                  state,
                  StickerScreen(
                    stickerId:
                        state.pathParameters[AppRoutes.stickerIdParam] ?? '',
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'daily',
            builder: (context, state) => const DailyScreen(),
            routes: [
              GoRoute(
                path: 'play',
                // Features do not import each other: the mini-game's play
                // part is handed to the daily quest here.
                builder: (context, state) =>
                    const DailyPlayScreen(levelBuilder: MinigamePlay.new),
              ),
            ],
          ),
          if (kShowPlayground)
            GoRoute(
              path: 'playground',
              builder: (context, state) => const PlaygroundMenuScreen(),
              routes: [
                GoRoute(
                  path: 'full',
                  builder: (context, state) => const FullGameScreen(),
                ),
                GoRoute(
                  path: 'beaver',
                  builder: (context, state) =>
                      const SandboxScreen(board: SandboxBoard.beaver),
                ),
                GoRoute(
                  path: 'pony',
                  builder: (context, state) =>
                      const SandboxScreen(board: SandboxBoard.pony),
                ),
              ],
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        NotFoundScreen(onHome: () => context.go(AppRoutes.map)),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// The map. Below the parent zone while the limit is reached there is only
/// dusk: the map must not be seen on the way there and back.
class _MapPlace extends ConsumerWidget {
  const _MapPlace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final covered = !(ModalRoute.isCurrentOf(context) ?? true);
    final reached = ref.watch(screenTimeProvider.select((s) => s.limitReached));
    return covered && reached
        ? const ColoredBox(color: ForestPalette.duskSky)
        : const MapScreen();
  }
}

/// Fades in (after bedtime and the first launch); pages above it move as
/// usual.
class _MapPage extends MaterialPage<void> {
  const _MapPage({required super.child, super.key, super.restorationId});

  @override
  Route<void> createRoute(BuildContext context) => _MapRoute(
    this,
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 200 : 300),
  );
}

class _MapRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  _MapRoute(_MapPage page, this._time) : super(settings: page);

  final Duration _time;

  @override
  Duration get transitionDuration => _time;

  @override
  bool get maintainState => true;

  @override
  Widget buildContent(BuildContext context) => (settings as _MapPage).child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation,
    child: super.buildTransitions(
      context,
      kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    ),
  );
}

/// A page that fades in. By default short, so the sticker seems to grow out
/// of its tile.
CustomTransitionPage<void> _fadePage(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  Duration time = const Duration(milliseconds: 250),
  Duration reducedTime = const Duration(milliseconds: 150),
}) {
  final duration = MediaQuery.disableAnimationsOf(context) ? reducedTime : time;
  return CustomTransitionPage(
    key: state.pageKey,
    restorationId: state.pageKey.value,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    child: child,
  );
}
