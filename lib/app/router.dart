import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/widgets/not_found_screen.dart';
import 'package:chess_paws/features/lessons/lesson_screen.dart';
import 'package:chess_paws/features/map/map_screen.dart';
import 'package:chess_paws/features/minigames/minigame_screen.dart';
import 'package:chess_paws/features/minigames/minigames_hub_screen.dart';
import 'package:chess_paws/features/play_vs_ai/game_screen.dart';
import 'package:chess_paws/features/play_vs_ai/opponents_screen.dart';
import 'package:chess_paws/features/playground/full_game_screen.dart';
import 'package:chess_paws/features/playground/playground_controllers.dart';
import 'package:chess_paws/features/playground/playground_menu_screen.dart';
import 'package:chess_paws/features/playground/sandbox_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

export 'package:chess_paws/core/routing/app_routes.dart';

/// The app router. A provider so tests can override it and later stages can
/// add redirects (parental gate, onboarding) that read other providers.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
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
