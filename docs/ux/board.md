# UX spec — Chess board & animal pieces (Stage 2)

Status: ready for implementation · Owner: ux-designer · Consumers: flutter-developer, localization-specialist, qa-engineer
Related: PROJECT_BRIEF §1, §2, §6, §8 · DECISIONS D-004, D-012, D-013, D-030 · CLAUDE.md §3

## 1. Purpose

One reusable `ChessBoard` widget that every later feature uses: lessons (3×3–8×8, often one side only),
mini-games, play vs AI, hotseat. It renders a position, lets the child move pieces by **tap-tap and
drag** (both always on), and gives instant sound + animation + haptic feedback for every touch.
Plus a temporary **Playground** screen so the product owner can try it.

The board is **dumb about goals**: it knows the position, which side(s) may be touched, and the legal
moves (from `lib/chess/`). It reports events upward; the host (lesson engine, `GameSession`,
playground) applies moves, counts mistakes, plays voice lines and passes the new position back.
The board itself never speaks (no voice lines) — it only plays short SFX.

## 2. Widget contract (behavioural, not Dart)

Inputs
- `position` — any size 3–8 files × 3–8 ranks, rectangular allowed.
- `lastMove` — move that produced `position` (drives move/capture/castle/promotion animation and the
  last-move highlight). If `position` changes without `lastMove`, pieces appear without animation.
- `orientation` — `sunAtBottom` (default) or `moonAtBottom`. Pieces always stay upright.
- `interactiveSides` — `sun` / `moon` / `both` / `none`. A piece is touchable only if its side is
  interactive **and** it is that side's turn (single-side tasks keep the turn, D-013).
- `ageMode` — `toddler` (3–5) / `junior` (6–10).
- `showCoordinates` — junior only; default **off** (setting later in parent zone/settings).
- `glowSquares` — squares that get the "try here" glow (host turns it on after 2 mistakes).
- `decorations` — reserved slot for per-square overlays (carrots, flags) used by later mini-games.
- `promotionPolicy` — `ask` (junior default) / `autoFox` (toddler default) / fixed piece (lesson data).
- `enabled` — false while Uhu is talking over an intro, during game end, etc.

Outputs (events)
- `onMove(move)` — a legal move was made (after promotion choice, if any).
- `onIllegalAttempt(from, to)` — child tried a non-legal destination. Host counts mistakes.
- `onNotYourTurn(square)` — child touched a piece that may not move now.
- `onSelect(square)` / `onDeselect()` — for lesson voice cues ("Now tap where the Pony jumps").

## 3. Visual system

### 3.1 Colors (updates to `ChessPawsColors`)

Measured problems with the Stage 0 palette:
- `sunTeam` #F2A33A vs `darkSquare` #8DB46A: luminance contrast **1.14:1** — a Sun piece nearly
  disappears on dark squares in grayscale and for deuteranopes (orange ≈ olive green).
- `sunTeam` vs `moonTeam`: only 2.5:1 — teams too close in grayscale.

Decision: keep the existing tokens for UI (team badges, buttons) and add **piece tokens** that put
Sun pieces clearly *light* and Moon pieces clearly *dark*, plus a thick dark outline on every piece.
Teams then differ by **hue + lightness + accessory shape** (three independent cues).

| Token | Value | Use | Check |
|---|---|---|---|
| `pieceOutline` | #3A2E2A | 1 outline for all pieces, eyes | ≥ 5:1 vs both squares |
| `sunFur` | #FFC861 | Sun piece body/head | vs `moonFur` 4.2:1 (grayscale safe) |
| `sunMuzzle` | #FFF3D6 | Sun muzzle, belly, tail tip | — |
| `sunScarf` | #E07A1F | Sun scarf | — |
| `sunBadge` | #FFE066 | Sun badge (sun disc + rays), outlined | — |
| `moonFur` | #5B4BC4 | Moon piece body/head | — |
| `moonMuzzle` | #CFC8FF | Moon muzzle, belly, tail tip | — |
| `moonScarf` | #2E2670 | Moon scarf | — |
| `moonBadge` | #F4EFD8 | Moon badge (crescent), outlined | — |
| `coordinate` | #29431A | coordinate labels | 9.19:1 on light, 4.64:1 on dark (AA) |
| `moveDot` | #2F4A1F @ 65 % + 1.5 pt `lightSquare` rim | legal-move dot / capture ring | ≈ 3:1 (rim covers dark squares) |
| `selection` | `hint` #FFE066 @ 80 % + 3 pt inner border #E0A800 | selected square | — |
| `lastMove` | #FFD27A @ 40 % | from + to squares of last move | — |
| `checkHalo` | #FF8A65 → transparent radial | king in check | shape cue = double ring |

Squares stay `lightSquare` #F3EBCB / `darkSquare` #8DB46A (1.98:1 — enough for a decorative pattern).
Board sits in a rounded wooden frame: 6 pt wide, #B07A4A, corner radius 12, soft shadow.

### 3.2 Piece placeholders (CustomPaint, D-012, D-030)

**Hybrid pieces (owner's decision, D-030):** every piece has the **classic chess silhouette** of its
kind, so a child recognises it on a real board at home, with the animal's face and details on it. The
animal names stay (Lion, Fox, Beaver, Little elephant, Pony, Bunny), and so do the Sun/Moon team cues.

Drawn in a 100×100 unit box = one square; scale to the square. Shared anatomy:
- **Body** (all but the rook): a wide foot (y 84–94), a stem that narrows at the waist, `*Fur` fill.
- **Collar**: the team scarf as a band across the neck (y 70–78), with a short tail hanging right,
  `*Scarf` fill. The rook wears it as a band around the tower.
- **Badge** on the collar front, centred at (50, 77), diameter 24 (≥ 9 pt at a 40 pt square):
  Sun = disc with 8 short triangular rays; Moon = crescent opening right. Both outlined.
- **Face** on the head, with the animal's muzzle in `*Muzzle`.
- **Eyes**: `pieceOutline` dots Ø 7 with a white glint (glint omitted when square < 44 pt). Always
  friendly: no eyebrows, no teeth except the beaver's.
- **Outline**: `pieceOutline`, stroke = 4 % of square (min 1.5 pt), round joins; drawn around the
  union silhouette so the shape reads in grayscale.
- **Shadow**: soft ellipse under the foot, black 15 %.

The classic silhouette tells the piece apart; the animal detail tells the character. Both must read
at 40 pt, even as a black blob:

| Piece | Classic silhouette (must survive) | Animal | Animal details | Height |
|---|---|---|---|---|
| King | tallest; **cross** on top of a crown band with points | Lion | mane: ring of 12 round bumps behind the face; muzzle with tiny nose | 94 |
| Queen | crown of **five points with round tips** | Fox | two pointed ears rising beside the crown; bushy tail curling up the right side with a pale tip; pointed muzzle | 92 |
| Rook | **tower with three battlements**, wider foot | Beaver | flat paddle tail to the left; two small round ears; two white front teeth | 80 |
| Bishop | **pointed mitre with the slit** | Little elephant | two big round ears on both sides; trunk curling out to the right | 90 |
| Knight | **horse head and neck in profile facing left** on the foot | Pony | mane tufts along the neck, one ear, muzzle | 88 |
| Pawn | smallest; **round ball head** on the foot | Bunny | two long upright ears, slightly splayed; cotton tail at the left | 78 |

Heights keep the classic order: king > queen > bishop ≈ knight > rook > pawn.

Confusion pairs to test at 40 pt: king vs queen (cross vs round crown tips), bishop vs pawn (pointed
mitre vs round head with ears). QA: render all 12 pieces at 40 pt on both square colors and in
grayscale; each must be named correctly by someone who has seen them once.

Costumes (rewards.md §7.4): the king's cross and the queen's crown leave no room on top, so their
hats sit tilted beside the crown; the other hats sit on the battlements, the mitre, the pony's head
and the bunny's head between the ears.

Placeholders are registered in `assets/manifest.yaml` (e.g. `piece.sun.fox`) so final Rive/PNG art
replaces them with no code change. Final art keeps the same classic silhouettes, animal details and
team cues.

## 4. Layout and sizing

Board sizing rule (all modes): `square = floor(min(availableWidth / files, availableHeight / ranks))`,
board centred. Horizontal margin 4 pt on phones, 24 pt on tablets. Square size capped at **112 pt**
(tiny boards on tablets would look like toys otherwise). Board max side 720 pt.

### 3–5 mode (toddler)
- No coordinates, no text anywhere. Square ≥ **64 pt**; on a 375-pt phone that allows up to 5 files
  (5 × 64 = 320). Lessons in toddler mode use ≤ 5×5 (brief §2). If a host asks for more, the board
  still renders and logs a debug warning.
- Typical: 3×3 → 112 pt squares (capped), 5×5 on 375 pt → 73 pt squares.

### 6–10 mode (junior)
- Optional coordinates (off by default) are drawn **inside** the edge squares so they cost no width:
  rank digits top-left of the left file, file letters bottom-right of the bottom rank, 11 pt bold,
  `coordinate` color, scale with square (not with system text scale beyond 1.3×). Letters a–h and
  digits 1–8 in all languages (international notation). They follow orientation when flipped.
- **Full 8×8 on a 375-pt phone**: squares are 367 / 8 ≈ **45.8 pt**, below the 48-pt rule. It cannot
  be met without shrinking the board off-screen, so we compensate:
  1. Board uses the full width (4 pt margins, frame drawn *outside* only on tablets; on phones the
     frame is 2 pt).
  2. Squares are contiguous: there is no dead zone — a slightly-off tap lands on the neighbour, and
     tap-tap selection always shows a highlight before anything moves, so a mis-tap is harmless.
  3. Drag pickup accepts a touch anywhere in the square plus 6 pt slop beyond the piece square edge
     when that neighbouring square is empty.
  4. Dragged piece is drawn lifted **0.6 square above** the finger at 1.3× so the finger does not
     hide it; the **drop target is the square under the finger**, outlined while hovering.
  5. Undo exists in junior mode games (later stages) for any accidental move.
  On ≥ 414-pt phones squares are ≥ 50 pt; on tablets ≥ 80 pt.

### Surrounding layout (any board screen)
- Top bar (always same place): **Home** button top-left, **Repeat (ear)** button top-right,
  64×64 pt in toddler mode, 48×48 in junior, inside SafeArea.
- **Turn badges** (hotseat / vs AI only): a team badge pill above the board (team at the top) and
  below (team at the bottom), 48 pt tall. Active: full color, scale 1.1, slow "breathing" (scale
  1.0↔1.05, 1600 ms, easeInOutSine). Inactive: 45 % opacity. Shape (sun/crescent) carries meaning, not color.
- Board vertically centred in the remaining space.

## 5. Interaction

### 5.1 Tap-tap
1. Tap own movable piece → **select** (lift, selection square, legal markers appear).
2. Tap a legal square → move. Tap an opponent piece on a capture ring → capture.
3. Tap another own piece → selection switches (no error).
4. Tap the selected piece again, or anywhere off the board → deselect (piece lowers).
5. Tap a non-legal square (empty or own-blocked) while selected → **gentle miss**: the piece does a
   small hop in place, legal markers pulse once, selection stays. Emits `onIllegalAttempt`.
6. Tap an opponent piece that is not capturable while selected → same gentle miss.

### 5.2 Drag & drop
- Touch-down on own movable piece = select immediately (same feedback as tap). Movement > 8 pt starts
  a drag; otherwise it is a tap.
- During drag: piece follows the finger with no lag (lifted offset §4), hovered square gets a 3 pt
  outline (`selection` border color), legal markers stay visible.
- Drop on legal square → move (snap animation). Drop on the origin square → piece lands, stays
  selected (continue with tap-tap). Drop on a non-legal square → **spring back** + `onIllegalAttempt`.
- Drop **off the board** (or drag cancelled by system/second finger/position change) → piece returns
  home with the same spring but **no** mistake event and the quieter `return` sound. Not a mistake.
- Only one pointer controls the board; a second finger is ignored.

### 5.3 Pieces that may not move now
Touching an opponent's piece (hotseat, wrong turn) or any piece of a non-interactive side: no
selection; the piece does a **friendly wiggle** ("not my turn yet"), the active turn badge bounces
once, `wiggle` sound, selection haptic. Emits `onNotYourTurn`; the host may play
`uhu.board.turn.<team>`. Never counted as a mistake. Pieces of the non-interactive side in
single-side tasks also wiggle (gives feedback; no lecture).

### 5.4 Special moves
- **Castling** (8×8 only, D-004): king target square shows a normal dot. Also accepted: dropping or
  tapping the king onto its own castling rook → castles. King and rook animate together.
- **En passant**: dot on the target square; the captured bunny vanishes from its own square with the
  capture animation.
- **Promotion**:
  - Toddler mode: **auto-Fox** (queen). Reason: a 4-way choice with no reading adds a decision a
    3–5-year-old cannot evaluate; the magic transformation itself is the reward. Lesson data may fix
    another piece.
  - Junior mode: when the bunny lands on the last rank, a chooser appears anchored over the board:
    rounded card, dimmed scrim (black 30 %) behind it, **4 big animal portraits in one row** (Fox,
    Beaver, Elephant, Pony), each ≥ 72×72 pt with the moving team's colors and badge. No text; Uhu
    plays `uhu.board.promote.choose`; Repeat replays it. One tap chooses (no confirm). Tapping the
    scrim or Home cancels → bunny springs back to its origin square, no mistake event. No item is
    pre-selected or highlighted as "recommended" (no nudging).
- **Check**: the checked king's square gets the `checkHalo` + double ring; the Lion does a small
  surprised hop. Not red, no siren, no shaking board. Host may play `uhu.board.check`. Legal-move
  filtering already prevents illegal king exposure — such attempts are a normal gentle miss.

### 5.5 Hints and last move
- **Last move**: from + to squares tinted `lastMove` until the next move.
- **Glow "try here"** (`glowSquares`, used by lessons after 2 mistakes): square fill `hint` pulsing
  45 %↔90 %, 1000 ms loop, easeInOutSine, white 3 pt inner border and 4 small 4-point sparkles at the
  corners twinkling. Distinct from selection by pulse + sparkles. Cleared by the host after a move.

### 5.6 Input during animations
A new touch while a move animation runs completes the running animation instantly, then handles the
touch. Nothing is queued; nothing is lost.

## 6. Feedback table

Durations in ms. Haptics: `selection` = selectionClick, `light` = lightImpact, `medium` = mediumImpact.
Haptics and sounds respect the app's "sounds" toggle (later settings) and system settings.

| Event | Animation (normal) | Reduced motion | Sound id | Haptic |
|---|---|---|---|---|
| Select / drag start | piece scale 1.0→1.12, rise 6 % square, shadow grows; 140, easeOutBack. Selection square fades in 120. Markers fade in 120 | no scale/rise; selection square + outline thickens to 6 % instantly | `sfx.board.select` | selection |
| Deselect | reverse of select, 120, easeOut | instant | — | — |
| Move (tap-tap) | slide 220, easeInOutCubic; landing squash (x 1.06 / y 0.92 → 1.0) 120, easeOut | crossfade out at origin / in at target, 150 | `sfx.board.move` | light |
| Move (drop) | snap from finger to square centre 120, easeOut; landing squash 120 | snap instantly, no squash | `sfx.board.move` | light |
| Capture | mover as Move; captured piece pops 1.0→1.15→0 with fade, 220, easeIn, + 6 soft cloud puffs drifting out 300 (it hops off to rest, never "dies") | captured piece fades out 150; no puffs | `sfx.board.capture` | medium |
| Castling | king slides 260 easeInOutCubic; rook starts 60 later, hops over in a low arc (peak 20 % square), 260 | both crossfade 150 | `sfx.board.castle` | medium |
| Promotion | bunny shrinks to 0.6 with a 180° spin and sparkle swirl 300 → crossfade to new animal → scale 0.6→1.15→1.0 easeOutBack 250 | crossfade bunny→animal 250, static sparkle | `sfx.board.promote` | medium, then light at the end |
| Check | halo + double ring fade in 200, ring pulses twice (scale 1.0→1.15, 600 each) then stays static; lion hop 10 % square 200 easeOutQuad | static halo + ring | `sfx.board.check` | light |
| Illegal drop | spring back to origin 280, easeOutBack (slight overshoot); landing wobble ±4° 160 | instant return; piece outline flashes `hint` once 200 | `sfx.board.bounce` | light |
| Illegal tap target | selected piece hops 8 % square 180 easeOutQuad; markers pulse scale 1.0→1.25→1.0 300 | markers flash once 200 | `sfx.board.bounce` | light |
| Drag off-board / cancel | spring back as illegal drop | instant return | `sfx.board.return` | — |
| Not your turn | wiggle rotate 0→+6→−6→+4→0°, 300, easeInOut; active turn badge bounces 1.0→1.15→1.0 240 | outline flashes twice 300; badge flashes | `sfx.board.wiggle` | selection |
| Glow hint appears | see §5.5 | static 70 % fill + static sparkles | `sfx.board.hint` (once) | — |
| Hover square in drag | 3 pt outline, 80 fade | same | — | selection when entering a *legal* square |
| Game end (playground) | §8 | §8 | `sfx.board.win` / `sfx.board.draw` | medium |

### Placeholder sounds (language-neutral, `assets/audio/sfx/<id>.m4a` via manifest)
All short (≤ 400 ms unless noted), soft attack, no harsh highs, peak ≤ −12 dBFS, mixed quieter than voice.

| id | Character to synthesize |
|---|---|
| `sfx.board.select` | soft high wooden "tik" (woodblock ~1200 Hz, 60 ms decay) |
| `sfx.board.move` | soft lower wooden "tok" (~600 Hz woodblock, 90 ms) |
| `sfx.board.capture` | bubbly "pop" (sine sweep 300→900 Hz, 120 ms) + tiny airy puff |
| `sfx.board.castle` | two toks "tok-tok" (600 then 750 Hz, 100 ms apart) + soft bell ping |
| `sfx.board.promote` | rising 3-note magic chime (C6–E6–G6 bell, 450 ms total) with shimmer |
| `sfx.board.check` | gentle questioning 2-note marimba "oh-oh?" going **up** (G4→C5, 300 ms) — curious, not alarming |
| `sfx.board.bounce` | soft rubbery "boing" (sine 250→180 Hz with slight vibrato, 200 ms), low volume. Never a buzzer |
| `sfx.board.return` | very soft "fwip" (filtered noise swish, 150 ms) |
| `sfx.board.wiggle` | tiny low "hm-hm" wooden double knock (400 Hz, two 40 ms hits) |
| `sfx.board.hint` | soft sparkle glissando (high bells, 350 ms) |
| `sfx.board.win` | happy 5-note arpeggio + light cymbal swell (≤ 1200 ms) |
| `sfx.board.draw` | warm two-chord "ta-daa" major, soft (≤ 900 ms) |

## 7. States

| State | Behaviour |
|---|---|
| Empty (no pieces / no movable piece) | Board renders; touches on squares give `select` tick only; host decides what to do |
| Loading | Board is built from in-memory data; nothing async. If piece art (later Rive) is still loading, draw the vector placeholder |
| Disabled (`enabled=false`) | Pieces idle; touches give the wiggle without events; no dimming (dimming looks like punishment) |
| Error (invalid position from host) | Debug: assert. Release: render the board without pieces and report to the host; never crash |
| Success | Owned by host (lesson complete, mate). Board only plays move feedback |

## 8. Playground screen (temporary)

Purpose: let the product owner try the board. Remove (or hide behind a flag `kShowPlayground`,
default on until Stage 3 review) later.

Entry: on the Map screen, one round icon button **96×96 pt**, bottom-centre above the safe area,
icon = small 3×3 checker with a paw print on top. Sound `sfx.board.select` + selection haptic on tap.
Semantics: `playgroundOpen`.

Playground menu (`/playground`):
- Top bar: Home top-left (back to map), Repeat top-right (plays `uhu.playground.intro`).
- Three icon-only cards stacked vertically, full width − 32 pt, height 140 pt, radius 24, 16 pt gap,
  each a drawn mini-illustration (no text):
  - (a) **Full game**: mini 8×8 checker with a Sun badge at the bottom and a Moon badge at the top.
  - (b) **Beaver**: mini 5×5 checker with one Sun Beaver.
  - (c) **Pony**: mini 4×4 checker with one Sun Pony.
  Tap: card presses (scale 0.96, 100 ms), `sfx.board.select`, light haptic, then navigates.

Board screens:
- (a) `/playground/full` — standard start position, 8×8, hotseat via `Game` (D-013),
  `interactiveSides=both`, junior mode, turn badges shown, Sun at bottom. Bottom toolbar (48 pt
  icons): **Flip board** (two curved arrows; animates a 300 ms crossfade, reduced motion instant)
  and **Restart** (circular arrow → asks with two icons ✓ / ✕ in a small popover; no timer).
  Game end: overlay card over the board — checkmate: winner's team badge large (120 pt) with
  confetti 1200 ms (reduced motion: no confetti), the other team's lion does a friendly bow; draw
  (stalemate, threefold, fifty-move, insufficient material): both badges side by side. Buttons:
  Restart, Home. No "you lost" language — both teams are celebrated.
- (b) `/playground/beaver` — 5×5, one Sun Beaver on **c3**, no kings, `Position.playKeepingTurn`,
  toddler mode (64 pt+, no coordinates). Moves forever; no goal. Restart button.
- (c) `/playground/pony` — 4×4, one Sun Pony on **b2** (4 legal jumps), same rules as (b).

## 9. Accessibility

- Every square is a semantics node: label + state hint + action. **Coordinates are always included in
  the semantic label** (also in toddler mode): it is not visible text, and a screen-reader user needs
  position to play. Pieces carry team + animal.
- Traversal: as displayed — top rank to bottom rank, left to right (respects flip). Turn badges and
  top bar are outside the board traversal (before / after).
- Screen reader flow: double-tap a piece → "selected"; legal squares get hint "can move here" /
  "can capture"; double-tap a target → move; a live-region announcement describes the result. Drag is
  never required.
- Reduced motion: §6 column; turn-badge breathing and glow pulse become static.
- Text scaling: coordinates scale with the square, capped at 1.3× system scale. No other text on board.
- Color independence: teams = hue + lightness + badge shape; check = halo + double ring + lion hop;
  glow = pulse + sparkles; selection = lift + border.
- Haptics are supplemental, never the only cue.

### String keys (ARB, English source — translate to az, ru)

| Key | English |
|---|---|
| `teamSun` | Sun |
| `teamMoon` | Moon |
| `pieceLion` | Lion |
| `pieceFox` | Fox |
| `pieceBeaver` | Beaver |
| `pieceElephant` | Little elephant |
| `piecePony` | Pony |
| `pieceBunny` | Bunny |
| `boardSquareEmpty` | {square}, empty |
| `boardSquareOccupied` | {square}, {team} {animal} |
| `boardHintSelected` | selected |
| `boardHintCanMove` | can move here |
| `boardHintCanCapture` | can capture |
| `boardHintTryHere` | try here |
| `boardHintInCheck` | in check |
| `boardHintLastMove` | last move |
| `boardActionSelect` | Select |
| `boardActionMoveHere` | Move here |
| `boardAnnounceMove` | {team} {animal} to {square} |
| `boardAnnounceCapture` | {team} {animal} takes {otherAnimal} on {square} |
| `boardAnnounceCastle` | {team} castles |
| `boardAnnouncePromote` | Bunny becomes {animal} |
| `boardAnnounceCheck` | {team} Lion is in check |
| `boardAnnounceTurn` | {team}'s turn |
| `boardAnnounceTryAgain` | Not there. Try another square. |
| `boardPromotionChooser` | Who should the Bunny become? |
| `navHome` | Home |
| `navRepeat` | Repeat |
| `playgroundOpen` | Playground |
| `playgroundFullGame` | Full game for two players |
| `playgroundBeaver` | Beaver on a small board |
| `playgroundPony` | Pony on a small board |
| `playgroundRestart` | Start again |
| `playgroundRestartConfirm` | Yes, start again |
| `playgroundRestartCancel` | No, keep playing |
| `playgroundFlip` | Turn the board around |
| `gameEndWinner` | {team} team wins! |
| `gameEndDraw` | It's a draw. Well played, both teams! |

Notes for localization: `{square}` is a notation token like `e4` (not translated); `{animal}` and
`{team}` need case/gender agreement in ru and az — use ICU `select` on a piece/team id rather than
string concatenation where grammar requires it.

### Voice-line keys (played by hosts, not by the board)

| Key | English script |
|---|---|
| `uhu.board.turn.sun` | Sun team, it's your turn! |
| `uhu.board.turn.moon` | Moon team, it's your turn! |
| `uhu.board.check` | Oh! The Lion is in danger. Let's help him! |
| `uhu.board.promote.choose` | The Bunny reached the edge! Who should it become? |
| `uhu.board.try_again` | Hmm, not there. Let's try another square! |
| `uhu.board.hint_glow` | Look — that square is sparkling! |
| `uhu.board.game_end.win` | Hooray! What a game! |
| `uhu.board.game_end.draw` | Nobody won — both teams played so well! |
| `uhu.playground.intro` | Welcome to the playground! Pick a board and try it out. |

Scripts (en/ru/az) live in `assets/content/voice_lines.json`. `uhu.board.try_again` and
`uhu.board.hint_glow` are not separate lines: use `uhu.common.try_again.1–3` and `uhu.common.hint.glow`
(see lesson.md §14). `game_end.draw` and `playground.intro` were lightly edited for TTS and length.

## 10. Acceptance checklist (QA)

- Tap-tap and drag both complete every move type (normal, capture, castling both ways incl. king→rook,
  en passant, promotion in both age modes) on 8×8; single-side moves on 4×4 / 5×5.
- No touch is silent: every touch produces sound or animation (plus haptic where listed).
- Illegal attempts never move the position, emit exactly one `onIllegalAttempt`; off-board drops emit none.
- Opponent-piece touches wiggle and emit `onNotYourTurn`; never select.
- 3×3, 3×8, 8×3, 5×5, 8×8 render correctly on 375×667, 430×932 and 820×1180 pt; toddler squares ≥ 64 pt
  up to 5 files on 375 pt.
- Flip keeps pieces upright, coordinates and semantics order follow.
- Reduce-motion on: no slide, spin, pulse, confetti or wiggle movement; all events still clearly visible.
- 12 pieces identifiable at 40 pt, in grayscale and with a deuteranopia filter.
- All keys in §9 exist in az, ru, en.
