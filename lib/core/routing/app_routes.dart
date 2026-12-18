/// Route paths. Screens navigate by these constants, never by literals.
///
/// Lives in `core/` so features can navigate without importing `app/`
/// (which imports every feature).
abstract final class AppRoutes {
  static const map = '/';

  /// First launch (D-024).
  static const welcome = '/welcome';

  /// The daily limit is used up (D-027).
  static const bedtime = '/bedtime';

  /// Parent area behind the parental gate.
  static const grownUps = '/grown-ups';

  /// Path parameter of [lessonPattern].
  static const lessonIdParam = 'lessonId';

  /// Lesson route pattern, nested under the map (relative).
  static const lessonPattern = 'lesson/:$lessonIdParam';

  /// A lesson by id (docs/ux/lesson.md). Unknown ids return to the map.
  static String lesson(String id) => '/lesson/${Uri.encodeComponent(id)}';

  /// Temporary board playground (D-014, `kShowPlayground`).
  static const playground = '/playground';
  static const playgroundFull = '/playground/full';
  static const playgroundBeaver = '/playground/beaver';
  static const playgroundPony = '/playground/pony';

  /// Mini-games hub (Stage 4).
  static const minigames = '/minigames';

  /// Path parameter of [minigamePattern].
  static const minigameIdParam = 'levelId';

  /// One mini-game level, nested under the hub.
  static const minigamePattern = 'play/:$minigameIdParam';

  static String minigame(String levelId) =>
      '/minigames/play/${Uri.encodeComponent(levelId)}';

  /// Opponent list of the game against the computer (Stage 5).
  static const play = '/play';

  /// Path parameter: the opponent's id.
  static const opponentIdParam = 'opponentId';

  static String playAgainst(String opponentId) =>
      '/play/${Uri.encodeComponent(opponentId)}';

  /// Sticker album (docs/ux/rewards.md §4).
  static const album = '/album';
  static const wardrobe = '/album/wardrobe';

  /// Path parameter: the sticker's id.
  static const stickerIdParam = 'stickerId';

  static String sticker(String id) =>
      '/album/sticker/${Uri.encodeComponent(id)}';

  /// Today's quest (docs/ux/rewards.md §3).
  static const daily = '/daily';
  static const dailyPlay = '/daily/play';
}
