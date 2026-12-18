import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/widgets/not_found_screen.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/features/bedtime/bedtime_screen.dart';
import 'package:chess_paws/features/daily/daily_play_screen.dart';
import 'package:chess_paws/features/daily/daily_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/minigames/minigame_play.dart';
import 'package:chess_paws/features/minigames/minigame_screen.dart';
import 'package:chess_paws/features/minigames/minigames_hub_screen.dart';
import 'package:chess_paws/features/onboarding/onboarding_screen.dart';
import 'package:chess_paws/features/parent_zone/grown_ups_screen.dart';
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

/// The app router. A provider so tests can override it and later stages can
/// add redirects (parental gate, onboarding) that read other providers.
final routerProvider = Provider<GoRouter>((ref) {
  // Unknown settings (database unreadable) open the map, not the setup.
  final firstLaunch = !(ref.read(bootSettingsProvider)?.onboarded ?? true);
  // Only a change of what bedtime allows re-checks the location, not every
  // second of overtime.
  final bedtimeChanges = ValueNotifier<(bool, bool)>((false, false));
  ref
    ..listen(
      bedtimeProvider.select((b) => (b.due, b.insistent)),
      (_, next) => bedtimeChanges.value = next,
    )
    ..onDispose(bedtimeChanges.dispose);
  final router = GoRouter(
    initialLocation: firstLaunch ? AppRoutes.welcome : AppRoutes.map,
    observers: [ref.read(leavingPagesProvider)],
    refreshListenable: bedtimeChanges,
    redirect: (context, state) =>
        bedtimeRedirect(state.uri.path, ref.read(bedtimeProvider)),
    routes: [
      GoRoute(
        path: AppRoutes.bedtime,
        builder: (context, state) => const BedtimeScreen(),
      ),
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
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.map,
        builder: (context, state) => const MapScreen(),
        // Nested under the map so "back" (also Android back) returns there.
        routes: [
          GoRoute(
            path: AppRoutes.lessonPattern,
            builder: (context, state) => LessonScreen(
              lessonId: state.pathParameters[AppRoutes.lessonIdParam] ?? '',
            ),
          ),
          GoRoute(
            path: 'grown-ups',
            builder: (context, state) => const GrownUpsScreen(),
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
                const JuniorOnly(child: OpponentsScreen()),
            routes: [
              GoRoute(
                path: ':${AppRoutes.opponentIdParam}',
                builder: (context, state) => JuniorOnly(
                  child: GameScreen(
                    opponentId:
                        state.pathParameters[AppRoutes.opponentIdParam] ?? '',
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

/// Where bedtime sends the child (D-027), or `null` to stay. Once the
/// limit is reached the child may finish a lesson, level or game; bedtime
/// comes on the next calm screen, or anywhere after [Bedtime.grace]. The
/// grown-ups' area and the first launch are never interrupted.
String? bedtimeRedirect(String path, Bedtime bedtime) {
  if (!bedtime.due) return path == AppRoutes.bedtime ? AppRoutes.map : null;
  if (path == AppRoutes.bedtime ||
      path == AppRoutes.grownUps ||
      path == AppRoutes.welcome) {
    return null;
  }
  return bedtime.insistent || !_isPlaying(path) ? AppRoutes.bedtime : null;
}

/// A lesson, level or game is under way at [path].
bool _isPlaying(String path) =>
    path.startsWith('/lesson/') ||
    path.startsWith('${AppRoutes.minigames}/play/') ||
    path.startsWith('${AppRoutes.play}/') ||
    path == AppRoutes.dailyPlay ||
    path.startsWith(AppRoutes.playground);

/// A short fade, so the sticker seems to grow out of its tile.
CustomTransitionPage<void> _fadePage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final time = Duration(
    milliseconds: MediaQuery.disableAnimationsOf(context) ? 150 : 250,
  );
  return CustomTransitionPage(
    key: state.pageKey,
    transitionDuration: time,
    reverseTransitionDuration: time,
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    child: child,
  );
}
