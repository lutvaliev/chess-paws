/// Short, language-neutral sound effects (docs/ux/board.md §6).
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
  draw('sfx.board.draw')
  ;

  const Sfx(this.key);

  /// Manifest key, e.g. `sfx.board.select`.
  final String key;
}
