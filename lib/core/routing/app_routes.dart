/// Route paths. Screens navigate by these constants, never by literals.
///
/// Lives in `core/` so features can navigate without importing `app/`
/// (which imports every feature).
abstract final class AppRoutes {
  static const map = '/';

  /// First launch (D-024).
  static const welcome = '/welcome';

  /// Parent area behind the parental gate.
  static const grownUps = '/grown-ups';
  static const grownUpsProgress = '/grown-ups/progress';
  static const grownUpsProfile = '/grown-ups/profile';
  static const grownUpsSettings = '/grown-ups/settings';
  static const grownUpsTime = '/grown-ups/time';
  static const grownUpsData = '/grown-ups/data';

  /// The end of the day (docs/ux/parent_zone.md §9). While the limit is
  /// reached, every child screen leads here by itself: see `router.dart`.
  static const bedtime = '/bedtime';

  /// Query parameter of [bedtime]: a [BedtimeEntry] name.
  static const bedtimeEntryParam = 'entry';

  static String bedtimeAfter(BedtimeEntry entry) =>
      '$bedtime?$bedtimeEntryParam=${entry.name}';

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

  /// Query parameter of [playAgainst]: the game lesson this game plays.
  static const gameLessonParam = 'lesson';

  /// A game against [opponentId]; with [lessonId], the game of that game
  /// lesson (LESSON_SCHEMA §4.1), which leads back to the map.
  static String playAgainst(String opponentId, {String? lessonId}) => Uri(
    path: '/play/$opponentId',
    queryParameters: lessonId == null ? null : {gameLessonParam: lessonId},
  ).toString();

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

/// Why the bedtime screen opens; decides what Uhu says.
enum BedtimeEntry {
  /// From a menu, after a finished activity or at app start.
  usual,

  /// A lesson, mini-game or quest was interrupted.
  played,

  /// A game against the computer was interrupted; it is stored.
  gameWaits,

  /// Back from the parental gate: Uhu is asleep already.
  quiet,
}
