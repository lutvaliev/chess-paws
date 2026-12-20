# UX spec — Lesson screen and voice contract (Stage 3)

Status: ready for implementation · Owner: ux-designer · Consumers: flutter-developer, learning-content-designer, localization-specialist, qa-engineer
Related: PROJECT_BRIEF §2, §3.1, §5, §8 · DECISIONS D-008, D-012, D-013, D-017 · docs/ux/board.md · docs/ux/map.md · docs/content/LESSON_SCHEMA.md

## 1. Purpose

One generic screen (`/lesson/:lessonId`) runs any lesson from data: **Uhu intro → 3–5 tasks → reward
(1–3 stars, never 0)**. Toddler lessons last 1–3 minutes. The screen owns voice, mistake counting,
idle help and progress saving; the `ChessBoard` (board.md) only renders and reports events.
Task types and field names are defined by `LESSON_SCHEMA.md`; this spec defines how each type looks
and feels. If the schema names differ, the schema wins on names, this spec on behaviour.

## 2. Flow

```
map stone tap → [Intro] → Play → [Task 1] → success → [Task 2] … → [Task N] → [Reward] → Next / Map
                    ↑ Home at any point → map (no confirmation; half-done lesson is not saved)
```

- **Intro**: lesson hero shown big, Uhu speaks `intro` line(s). Then a big **Play** button.
  - Decision: *Play button, not auto-start*. It gives the child one clear action, confirms attention,
    and lets a parent pause. Toddler: Play appears when the intro voice ends (first play of this lesson)
    or immediately (replay of a completed lesson). Junior: Play is visible from the start; tapping it
    stops the intro voice (skip).
  - Idle 10 s after Play appeared → `uhu.common.tap_play` + Play bounces bigger once. Same idle rules as §6.
- **Task**: position appears, Uhu says the task instruction, child acts, success celebration
  (≤ 1.5 s), next task. Tasks always run in data order; there is no skipping in toddler mode.
- **Reward**: stars fill one by one, Uhu praise, buttons. Result is **saved when the reward screen
  opens** (before animations), so leaving during the animation keeps it. Best stars are kept.
- **Leaving**: Home (top-left) or Android back → stop voice, go to map, nothing saved for a half-done
  lesson. **No confirmation in either age mode**: a confirm dialog is a reading/decision task, and the
  loss is at most ~2 minutes; the same stone still bounces on the map, so returning is one tap. Home is
  kept 16 pt away from the board edge to reduce accidental hits.
- App to background mid-lesson: voice stops, idle timers pause; on resume the current instruction is
  replayed after 500 ms. Lesson state lives in memory; if the OS killed the app, the map opens.

## 3. Layout

Column inside SafeArea, top to bottom:

| Zone | Toddler | Junior |
|---|---|---|
| Top bar: Home (left) · **progress paws** (centre) · Repeat (right) | 64 pt buttons, height 72 | 48 pt buttons, height 56 |
| Uhu row: Uhu (left) + speech bubble (right of him) | Uhu 96 pt; bubble only for pictograms (§8.4) | Uhu 64 pt; subtitle bubble, up to 3 lines |
| Task strip (only for counters, e.g. carrot basket) | 48 pt, centred | 40 pt |
| Board | rest of height, rules of board.md §4 (toddler ≤ 5×5, squares ≥ 64) | same |
| Bottom space | 16 pt + safe area | 16 pt + safe area |

- On 375×667 toddler: board area ≈ 367 × 430 → 5×5 at 73 pt.
- Tablets (≥ 600 pt wide): Uhu row height grows (Uhu 128 / 96), content column max 720 pt, centred.
- Junior 8×8 on 375 pt: if the board would drop below board.md's sizes, the Uhu row collapses to
  Uhu 48 pt and bubble max 2 lines (scrollable text inside the bubble, never clipped).
- Intro and Reward reuse the same top bar; the board zone is replaced by their own content.

### 3.1 Progress paws (non-reader progress indicator)

Row of N paw prints (N = number of tasks), centred in the top bar, not interactive.
Paw = 4 toe ovals + pad; toddler 28 pt with 12 pt gaps, junior 20 pt with 8 pt gaps (5 paws fit in
231 pt between 64-pt buttons on 375 pt). States: **done** = fill `sunBadge` #FFE066 + #3A2E2A 2 pt
outline; **current** = outline 2.5 pt + slow breathing 1.0↔1.1 (1600 ms; reduced motion static, thicker
outline); **upcoming** = outline #3A2E2A @ 35 %. On success the current paw gets "stamped": scale
1.4 → 1.0, 250 ms easeOutBack, fill appears (reduced motion: fill fades in 150 ms).
Paws are not carrots on purpose: carrots are task objects (collectCarrots) and piece values.
Semantics: `lessonProgress` ("Task 2 of 4").

### 3.2 Uhu and the bubble

- Uhu = `UhuPlaceholder`. While a voice line plays: "talking" bob (translateY ±3 pt, 280 ms loop) and
  3 small sound arcs next to his head (fade in/out). Reduced motion: arcs static while speaking, no bob.
- Tap Uhu = Repeat (§8.2).
- **Subtitles (junior, default on; setting in debug sheet now, parent zone later)**: bubble with the
  current line's text, 18 pt, #3A2E2A on #FFFDF5 (≈ 13:1), radius 16, tail pointing to Uhu, max 3
  lines. Text appears when the line starts; stays until the next line or 4 s after it ends (then
  fades to 0 over 300 ms, Uhu row keeps its height so the board never jumps). Respects text scaling up
  to 1.5×; longer lines get a smaller font (never below 12 pt, no word is broken), then the bubble scrolls.
  The intro has no board yet, so its bubble may grow down to 5 lines. Subtitles off → bubble hidden except for the no-voice path.
- **Toddler: never any text** — not in the bubble, not on buttons, not on the reward screen.

## 4. Intro

- Uhu row as usual; board zone shows the lesson's **hero** (`hero` from data, e.g. Beaver; chapter 1 =
  mini checker) at 160 pt (tablet 220), on a light stone disc, doing a happy hop when Uhu names it.
  If the intro has a demonstration, it is modelled as a first `watch` task instead (keeps one mechanism).
- Play button: circle 96 pt toddler / 72 pt junior, fill #7DB55B, outline #3A2E2A 3 pt, white rounded
  triangle; below the hero, centred. Appears with scale 0 → 1 easeOutBack 300 ms (reduced: fade);
  idle bounce like the current map stone. Tap: `sfx.lesson.play`, light haptic, hero hops off, first task
  position fades in (250 ms).

## 5. Tasks

General rules for every task:
1. Position appears (crossfade 250 ms; reduced motion 150). Board `enabled` per §7.
2. Instruction plays (`instruction` key from data). It becomes the **last instruction** for Repeat.
3. When it ends, the "actor" (movable piece, or the board for tap tasks) does one **invite bounce**
   (−8 % square, 300 ms; reduced motion: 1 outline flash) = "your turn".
4. Mistakes and idle help per §6. Success per §5.7.

Board API note for the builder: `tapSquares` and `whereCanGo` need square taps on a board with no
movable pieces. The board currently has no `onSquareTap`; add one (tap on any square, after the
board's own select/deselect handling, `interactiveSides = none`) rather than overlaying gesture
detectors. Decorations use the existing `decorations` map.

### 5.1 tapSquares — "tap the light squares", "tap the street"
- Board shows the (often empty) position; `interactiveSides = none`.
- Correct tap: a paw-print stamp appears on the square (60 % of square, team-neutral #C9A86A,
  scale 1.3→1.0 200 ms), `sfx.lesson.found`, light haptic. Stamps stay until the task ends.
- Already-stamped square: little twinkle, no sound beyond `sfx.board.select`, not a mistake.
- Wrong square: square does a soft ripple (inner ring expands and fades, 250 ms), `sfx.board.bounce`,
  light haptic, counts as a mistake.
- Done when all targets are stamped. Remaining count is not shown as a number (toddler); junior may
  show it in the task strip as N small empty circles filling with stamps.

### 5.2 reachSquare — "bring the Beaver to the flag"
- Decoration: **flag** on the target: pole (rect 6 % × 50 % square, #8A5A35) + pennant triangle
  #FF7A59 with #3A2E2A outline, waving (skew ±4°, 1200 ms; reduced: static).
- Moves are filtered with `acceptMove` when the data limits moves (e.g. "in one move"); a rejected move
  feels like an illegal attempt (board.md) and counts as a mistake. If the data allows several moves,
  legal non-goal moves are fine (no mistake) and the instruction is not repeated.
- Success: piece lands on the flag, flag pops up into a little firework of 8 dots (400 ms).

### 5.3 collectCarrots — "collect all carrots"
- Decorations: **carrot** per square: orange cone #F2913A with 3 lines #D9762A, 3 green leaf ovals
  #5E9C4A, outline #3A2E2A; idle sway ±3° (reduced: static).
- Task strip shows a **basket** (woven brown arc 44 pt) with N small carrot slots.
- Landing on a carrot: carrot jumps (arc 400 ms) into the basket slot, `sfx.lesson.carrot`, light
  haptic; reduced motion: carrot fades out, basket slot fills. Legal moves without a carrot are not
  mistakes. Illegal attempts are.
- Done when the basket is full.

### 5.4 capture — "help the Fox catch the Moon Bunny"
- Target opponent pieces get a soft pulsing ring (the capture-ring style of board.md, slower 1400 ms).
  Opponent side is not interactive (D-013 `playKeepingTurn`).
- Capture uses the board's friendly capture ("hops off to rest"). Multiple targets: each capture is a
  sub-success (`sfx.lesson.found`, no voice); last one = task success.

### 5.5 whereCanGo — "tap every square the Pony can jump to"
- Piece shown, not movable (`interactiveSides = none`; touching it wiggles, no mistake).
- Correct tap: paw print in the piece's team color (Sun `sunScarf`, Moon `moonFur`) + a dotted line
  from the piece to the square that fades after 600 ms (reduced: no line). `sfx.lesson.found`.
- Wrong tap: ripple + `sfx.board.bounce`, mistake. Done when all are found; then the piece does a quick
  demo hop to each stamped square and back (150 ms each; reduced motion: all stamps sparkle once).

### 5.6 watch — demonstration
- No input. Board `enabled = false`; touches wiggle without events, never mistakes, do not stop it.
- Uhu says `uhu.common.watch` (or the task's line), then the data's move list plays with a **paw
  cursor** (white paw 40 % of a square, #3A2E2A outline, soft shadow): cursor glides to the piece
  (600 ms easeInOutCubic) → tap ripple + `sfx.lesson.demo_tap` → piece selects with legal markers →
  cursor glides to the target (600 ms) → tap ripple → piece moves (normal move animation) → 600 ms
  pause. Per move ≈ 2.2 s. The task's narration may play during the moves (it is the instruction).
- Reduced motion: no glide; cursor appears on the piece (fade 150), then on the target, piece crossfades.
- End: position resets to the start if the next task needs it. Auto-advance 800 ms after both the
  demo and its voice have ended — no button. Then `uhu.common.your_turn` precedes the next task's
  instruction only if the next task uses the same position.
- Repeat during/after watch replays the whole demonstration with its line.

### 5.7 Success (every task)
Total ≤ 1.5 s from the success event to the next task's position:
- 0 ms: target squares sparkle (8 small 4-point stars, 600 ms); actor piece happy hop (2 hops, 400 ms);
  `sfx.lesson.task_done`; medium haptic; current progress paw is stamped.
- Uhu: one short praise from the pool `uhu.common.praise.1–6` (random, never the same twice in a row,
  each ≤ 1.2 s). The praise is **not** a Repeat target.
- 1200 ms: board crossfades to the next task (or to Reward after the last task).
- Reduced motion: sparkle static 600 ms, no hop; same timings.
The next instruction is queued behind the praise (§8.1).

## 6. Mistakes, hints and idle help

Counted per task. A **mistake** = `onIllegalAttempt` (incl. `acceptMove` rejects) or a wrong square in
tap tasks. Not mistakes: wiggles (`onNotYourTurn`, `onPieceHasNoMoves`), off-board drops, re-tapping a
found square, any touch while the board is disabled.

| # | Board | Voice |
|---|---|---|
| 1st mistake | board's bounce feedback | task `hint` line if the data has one, else `uhu.board.try_again` |
| 2nd mistake | `glowSquares` = task hint squares (data) or, if absent, the target squares / one goal-reaching square; stays until task success | `uhu.board.hint_glow` |
| 3rd+ | bounce only; glow stays | every 2nd further mistake: `uhu.common.encourage.1–3` (rotating). Never louder, never more frequent |

**Idle help** (no touch, timers start when the instruction ends; pause while any voice plays, while
an animation sequence runs, and in background; any touch resets them; nothing is visible counting down):
- 12 s → replay the instruction + invite bounce (does not change last instruction).
- +20 s more → turn on the glow (as 2nd mistake) + `uhu.board.hint_glow`. Idle glow is not a mistake.
- Afterwards silence. Uhu dozes (eyes half-closed, slow breathing) and wakes on any touch.

**Stars** (formula belongs to content/schema; UX constraints): 1–3, never 0; computed from mistakes,
not time; idle help and Repeat never cost stars; replay keeps the best result.

## 7. Board interactivity while Uhu speaks

| Phase | Toddler | Junior |
|---|---|---|
| Intro | no board | no board |
| Task instruction | `enabled = false` until the line ends **or 4 s**, whichever is first; touches wiggle, do not stop the voice, are not mistakes | enabled immediately; touches do not stop the voice; a move during the line is judged normally |
| Hint / praise / encouragement / idle replay | enabled | enabled |
| Watch | disabled | disabled |
| Success celebration (≤ 1.5 s) | disabled | disabled |

Why: 3–5-year-olds act on the first noun they hear; letting them move before "…to the **flag**" turns
the instruction into mistakes and premature glows. The 4 s cap prevents a long or slow (TTS) line
from blocking play. No dimming in the disabled state (board.md §7); Uhu's talking bob is the cue.

## 8. Voice behaviour contract (`VoiceService` + screens)

### 8.1 Line kinds and playback rules
Kinds: **instruction** (map guidance, intro, task instruction, reward choice), **feedback** (hint,
glow hint, encourage, locked/ask-grown-up), **praise** (task praise, lesson-done praise, star moments).
1. One voice channel. A new line **interrupts** the current one (fade-out 80 ms), except:
2. An **instruction** requested while a **praise** plays is **queued** and starts when the praise ends
   (queue length 1, latest request wins). Nothing else is ever queued.
3. Feedback never interrupts an instruction that started < 1 s ago (it is dropped, the board feedback
   still happens) — avoids "Bring the Bea— Hmm, not there".
4. Leaving the screen (Home, back, route change) stops voice immediately and clears the queue.
5. Debounce: the same key requested again within 500 ms is ignored.

### 8.2 Repeat (ear button, tap on Uhu)
- Replays the **last instruction** of the current screen from the beginning, interrupting anything.
  Never replays praise or feedback. Intro: replays the intro. Reward: `uhu.lesson.reward.choose`.
- If the voice is unavailable, Repeat re-shows the bubble (§8.4) with a pop animation.
- Feedback: button press `sfx.ui.tap` + light haptic.

### 8.3 Ducking
While voice plays, SFX play at 40 % volume (−8 dB), restored 200 ms after the line ends; background
music (later) at 30 %. SFX are never skipped because of voice. Voice audio session per D-017.

### 8.4 No voice available (D-008 / D-017)
`VoiceService` reports per line: `played` / `unavailable` (no file and no TTS voice for the locale —
typical for `az`; never another language's voice), and `voiceOff` (junior setting, later).
When a line cannot be heard:
- Uhu row shows the **speech bubble with a pictogram** (toddler and junior). Junior also shows the
  text in the bubble regardless of the subtitle setting.
- Pictogram by line purpose (`pictogram` field from data if present, else by task type):

| Pictogram id | Drawing | Used for |
|---|---|---|
| `tapSquare` | finger-tip circle over a square with a ripple ring | tapSquares, whereCanGo |
| `moveToFlag` | piece silhouette → curved arrow → flag | reachSquare |
| `collect` | curved arrow → carrot → basket | collectCarrots |
| `capture` | arrow onto a piece with a small cloud puff | capture |
| `watch` | big open eye | watch |
| `tryAgain` | curved arrow looping back + sparkle | hints |
| `glow` | square with 4 sparkles | glow hint |
| `praise` | big filled star | praise |
| `play` | play triangle | intro end, tap_play, map idle (stone + finger) |

- Bubble stays visible for `max(2 s, 60 ms × characters)` = the line's simulated duration; all
  timers (§6, §7, success timing) use this duration, so pacing feels the same as with voice.
- Uhu does a "pointing" wing gesture at the bubble instead of the talking bob.
- The debug sheet's "Simulate no voice" forces this path (map.md §8).

## 9. Reward screen

- Board zone replaced by: glade background disc, Uhu 160 pt (tablet 200) centre, above him **3 star
  slots** in an arc (96 pt toddler / 80 junior). Junior: `lessonComplete` text under the stars (24 pt
  bold, #3A2E2A on the light background, AA).
- Stars fill one by one: each earned star flies from Uhu to its slot (scale 0.4→1.2→1.0, 400 ms
  easeOutBack), 450 ms apart, `sfx.lesson.star.1/2/3` (rising pitch), light haptic each. Unearned slots
  remain neutral outlines (no "missing" animation, no sad sound). Reduced motion: stars fade in 300 ms
  apart, no flight.
- After the last star: `sfx.lesson.complete`, falling leaves 1500 ms (reduced: none), Uhu praise
  (lesson `outro` key, else `uhu.common.lesson_done.1–3`), then `uhu.lesson.reward.choose`.
- Buttons appear 300 ms after the last star (not after the voice — the child may leave any time):
  - **Next lesson** (right, primary): circle 96 / 72 pt, #7DB55B, a stepping-stone with a right arrow,
    gentle bounce. Shown only if the next lesson in map order is available (not sleeping, not premium)
    and in the **same chapter**. Tap → next lesson's intro.
  - **Map** (left): circle 80 / 56 pt, cream #F3EBCB, house-on-path icon. Tap → map (map plays stars,
    Uhu hop, chapter wake-up per map.md §5).
  - When the lesson completed a chapter, only Map is shown, enlarged to 96 / 72 and bouncing.
- No "play again for 3 stars" nudge, no star-count comparison.

## 10. States

| State | Behaviour |
|---|---|
| Loading (lesson JSON) | Top bar + Uhu visible at once; board zone empty meadow; > 300 ms → Uhu thinking sway |
| Error (missing/invalid lesson, unsolvable task at runtime) | Uhu + `uhu.common.oops` + Map button only (no retry loop); debug: assert with lesson id |
| Voice loading | never blocks: board timers start on `played` or after the fallback duration |
| Empty (lesson with 0 tasks) | content validation prevents it; release: go straight to Reward with 1 star |

## 11. Accessibility

- Top-bar order: Home, progress (`lessonProgress`), Repeat. Uhu row: Uhu (button "Listen again"),
  bubble text as a live region (polite) when subtitles are shown.
- Instructions are also announced to screen readers via a live region with the line's text (from
  `voice_lines.json`), so a blind child with TTS voice can follow even with subtitles off.
- Board semantics per board.md §9; decorations add to the square label ("carrot", "flag", "found").
- Reduced motion: every animation has the alternative listed above; no flight, glide, hop, sway.
- Text scaling: only junior bubble and reward title have text; up to 1.5×, never clipped.

## 12. Keys

### ARB strings (English source — add az, ru)

| Key | English |
|---|---|
| `lessonProgress` | Task {current} of {total} |
| `lessonPlay` | Start |
| `lessonNext` | Next lesson |
| `lessonBackToMap` | Back to the map |
| `lessonComplete` | Lesson complete! |
| `lessonStars` | {count, plural, =1{1 star} other{{count} stars}} |
| `lessonUhuSays` | Uhu says: {text} |
| `lessonDecorCarrot` | carrot |
| `lessonDecorFlag` | flag |
| `lessonDecorFound` | found |
| `lessonBasket` | {count} of {total} carrots collected |

Reused: `homeButtonLabel`, `repeatButtonLabel`, `retryButtonLabel`, board keys.

### Voice lines (screen-level; lesson-specific lines are content)

| Key | English script |
|---|---|
| `uhu.common.tap_play` | Ready? Tap the green button to start! |
| `uhu.common.watch` | Watch carefully! |
| `uhu.common.your_turn` | Now you try! |
| `uhu.common.praise.1` | Yes! |
| `uhu.common.praise.2` | Great job! |
| `uhu.common.praise.3` | Wow, you did it! |
| `uhu.common.praise.4` | Super! |
| `uhu.common.praise.5` | Hooray! |
| `uhu.common.praise.6` | Exactly right! |
| `uhu.common.encourage.1` | You can do it! |
| `uhu.common.encourage.2` | Let's look at the sparkling square together. |
| `uhu.common.encourage.3` | Almost! Try once more. |
| `uhu.common.lesson_done.1` | You finished the lesson! I'm so proud of you! |
| `uhu.common.lesson_done.2` | Wonderful! You learned something new today! |
| `uhu.common.lesson_done.3` | Hooray! What a clever chess friend you are! |
| `uhu.lesson.reward.choose` | Tap the arrow for the next lesson, or the little house to go back to the map. |

Reused: `uhu.board.try_again`, `uhu.board.hint_glow`, `uhu.common.oops` (map.md).

### Sound effects (`assets/audio/sfx/<id>.m4a`, rules as board.md §6)

| id | Character to synthesize |
|---|---|
| `sfx.lesson.play` | bright "pop-whoosh" start (sine pop 400→800 Hz + soft swish, 250 ms) |
| `sfx.lesson.found` | single glassy bell "ting" (E6, 200 ms decay) |
| `sfx.lesson.carrot` | crunchy-soft "pluck" (short noise click + 700 Hz blip, 150 ms) |
| `sfx.lesson.task_done` | 3-note rising marimba (C5–E5–G5, 400 ms) |
| `sfx.lesson.demo_tap` | very soft "tap" (woodblock 1000 Hz, 40 ms, −6 dB vs select) |
| `sfx.lesson.star.1` / `.2` / `.3` | sparkling chime, pitch rising per star (G5 / B5 / D6), 350 ms each |
| `sfx.lesson.complete` | happy fanfare: 5-note arpeggio + soft cymbal swell (≤ 1400 ms) |

## 13. Acceptance checklist (QA)

- Toddler: no visible text on intro, tasks, reward; all buttons ≥ 64 pt (Play/Next 96).
- Every task type completes with tap-tap and drag (move tasks) and with taps (tap tasks).
- 1st mistake → hint voice; 2nd → glow + `hint_glow`; wiggles/off-board drops never count.
- Idle 12 s → instruction replay; +20 s → glow; then silence. Timers pause during voice.
- Repeat always replays the current instruction, never praise; works when voice is unavailable.
- Praise → next instruction is queued, not cut; hint during the first 1 s of an instruction is dropped.
- Home mid-lesson: immediate exit, no dialog, nothing saved; reward screen saves on open; best stars kept.
- "Simulate no voice": pictogram bubbles appear and pacing matches §8.4.
- Reduced motion: no flights, hops, glides, falling leaves; all states still visible.
- All keys in §12 exist in az, ru, en.

## 14. Key mapping (voice lines)

Owner: localization-specialist. `assets/content/voice_lines.json` is the single source for voice
scripts (en/ru/az). Where a key above duplicates a line the content designer already created, the
**existing key is used** and the UX key is not added. Code must use the right-hand column.

| UX key (this doc / board.md) | Use instead | Why |
|---|---|---|
| `uhu.common.your_turn` | `uhu.common.watch.your_turn` | Same meaning ("Now it's your turn!") |
| `uhu.common.praise.1–6` | `uhu.common.praise.1–6` (existing texts) | Same pool; the content designer's six texts are kept |
| `uhu.common.encourage.1` | `uhu.common.encourage.1` (added) | New: "You can do it!" |
| `uhu.common.encourage.2` | `uhu.common.hint.glow_again` | Same meaning (sparkling square, together) |
| `uhu.common.encourage.3` | `uhu.common.try_again.2` | Identical text ("Almost! Let's try once more.") |
| `uhu.common.lesson_done.1–3` | `uhu.common.lesson.stars`, then the lesson `outro` | `outro` is required in every lesson (LESSON_SCHEMA §4), so the fallback pool is never needed; `lesson.stars` already says "you learned something new" |
| `uhu.lesson.reward.choose` | `uhu.common.lesson.choose` (added) | `uhu.lesson.*` is reserved for lesson content; the content checker rejects unused `uhu.lesson.*` keys |
| — (Map button only) | `uhu.common.lesson.to_map` (added) | §9: when Next is hidden, "tap the arrow" would point to nothing |
| `uhu.common.oops` in §10 (no retry button) | `uhu.common.oops_map` (added) | `uhu.common.oops` says "tap the round arrow", which only exists on the map |
| `uhu.board.try_again` | `uhu.common.try_again.1–3` (random) | Same meaning; LESSON_SCHEMA §6 default |
| `uhu.board.hint_glow` | `uhu.common.hint.glow` | Same meaning; LESSON_SCHEMA §6 default |

So the 3rd+ mistake rotation (§6) is: `uhu.common.encourage.1` → `uhu.common.hint.glow_again` →
`uhu.common.try_again.2`. The reward voice order (§9) is: `uhu.common.lesson.stars` → lesson `outro`
→ `uhu.common.lesson.choose` (both buttons) or `uhu.common.lesson.to_map` (Map only).

Texts were shortened to ≤ 10 words because toddlers hear them too; the final scripts live in
`voice_lines.json`, not in the tables above. Open question for UX/content: `uhu.common.lesson.again`
("Want to play it again?") exists, but §9 has no replay button — it is currently unused.
