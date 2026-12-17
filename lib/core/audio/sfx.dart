/// Short, language-neutral sound effects (docs/ux/board.md §6,
/// docs/ux/lesson.md §12, docs/ux/map.md §11).
///
/// Each value's [key] is a logical key in `assets/manifest.yaml`.
enum Sfx {
  select('sfx.board.select'),
  move('sfx.board.move'),
  capture('sfx.board.capture'),
  castle('sfx.board.castle'),
  promote('sfx.board.promote'),
  check('sfx.board.check'),
  bounce('sfx.board.bounce'),
  returnHome('sfx.board.return'),
  wiggle('sfx.board.wiggle'),
  hint('sfx.board.hint'),
  win('sfx.board.win'),
  draw('sfx.board.draw'),

  /// Lesson Play button.
  lessonPlay('sfx.lesson.play'),

  /// A correct square in a tap task / a sub-goal reached.
  lessonFound('sfx.lesson.found'),

  /// A carrot was collected.
  lessonCarrot('sfx.lesson.carrot'),

  /// A lesson task was solved.
  lessonTaskDone('sfx.lesson.task_done'),

  /// The demo paw cursor "taps" in a watch task.
  lessonDemoTap('sfx.lesson.demo_tap'),

  /// Reward stars, rising pitch.
  lessonStar1('sfx.lesson.star.1'),
  lessonStar2('sfx.lesson.star.2'),
  lessonStar3('sfx.lesson.star.3'),

  /// Lesson finished (reward screen).
  lessonComplete('sfx.lesson.complete'),

  /// Generic button press.
  uiTap('sfx.ui.tap'),

  /// Map: tap on a sleeping (progress-locked) stone or glade.
  mapSleeping('sfx.map.sleeping'),

  /// Map: tap on premium content.
  mapLocked('sfx.map.locked'),

  /// Map: Uhu hops to the next stone.
  mapHop('sfx.map.hop'),

  /// Map: a chapter wakes up.
  mapWake('sfx.map.wake')
  ;

  const Sfx(this.key);

  /// Manifest key, e.g. `sfx.board.select`.
  final String key;
}
