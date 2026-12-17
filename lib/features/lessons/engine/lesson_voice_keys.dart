/// Shared voice keys used by the lesson engine (LESSON_SCHEMA §6, mapped
/// per docs/ux/lesson.md §14). Lesson-specific keys come from data.
abstract final class LessonVoiceKeys {
  /// Default 1st-mistake hints (random).
  static const tryAgain = [
    'uhu.common.try_again.1',
    'uhu.common.try_again.2',
    'uhu.common.try_again.3',
  ];

  /// Default 2nd-mistake / idle glow line.
  static const hintGlow = 'uhu.common.hint.glow';

  /// 3rd+ mistakes, every 2nd one, rotating (lesson.md §14).
  static const encourage = [
    'uhu.common.encourage.1',
    'uhu.common.hint.glow_again',
    'uhu.common.try_again.2',
  ];

  /// An own piece with no moves was touched (once per task).
  static const cantMove = 'uhu.common.hint.cant_move';

  /// Task praise pool (random, never the same twice in a row).
  static const praise = [
    'uhu.common.praise.1',
    'uhu.common.praise.2',
    'uhu.common.praise.3',
    'uhu.common.praise.4',
    'uhu.common.praise.5',
    'uhu.common.praise.6',
  ];

  static const carrotAll = 'uhu.common.carrot.all';
  static const fewMoves = 'uhu.common.few_moves';

  /// After a demo, before a task on the same position.
  static const yourTurn = 'uhu.common.watch.your_turn';

  /// Idle on the intro's Play button.
  static const tapPlay = 'uhu.common.tap_play';

  /// Reward: stars, then the lesson outro, then a choice line.
  static const lessonStars = 'uhu.common.lesson.stars';
  static const lessonChoose = 'uhu.common.lesson.choose';
  static const lessonToMap = 'uhu.common.lesson.to_map';

  /// Lesson could not be loaded / run.
  static const oopsMap = 'uhu.common.oops_map';
}
