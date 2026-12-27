# Lesson content schema — version 1

Status: ready for implementation (Stage 3) · Owner: learning-content-designer
Consumers: flutter-developer (lesson engine, loader, tests), localization-specialist (voice lines), qa-engineer
Related: PROJECT_BRIEF §2, §3.1, §5, §8 · DECISIONS D-004, D-005, D-013, D-017 · `docs/ux/board.md` · `docs/l10n/GLOSSARY.md`

Lessons, chapters and voice lines are **data**. Adding a lesson = adding a JSON file and listing its id
in `chapters.json`; no code change. This document is the contract between the content and the
generic lesson engine in `lib/features/lessons/`.

---

## 1. Files and versioning

| File | Content |
|---|---|
| `assets/content/chapters.json` | Ordered chapters, lesson ids per age mode, access tier, unlock rule |
| `assets/content/lessons/<lessonId>.json` | One lesson (one age mode) |
| `assets/content/voice_lines.json` | Every `uhu.*` key → text per language + translator notes |

- Every file has a top-level `"schemaVersion": 1`. The loader **rejects** files with a higher major
  version than it knows (debug: assert; release: the lesson is hidden from the map, never a crash).
- Additive, optional fields may be added within version 1; unknown fields are ignored by the loader.
  Renaming/removing a field or changing its meaning requires `schemaVersion: 2` and a migration note here.
- All JSON is UTF-8, no comments. Squares are algebraic names (`"c3"`), moves are UCI (`"b1c2"`,
  promotion `"e7e8q"`). Coordinates exist on every board size (a1 = bottom-left from Sun's view,
  a1 is dark — `Square.isDark`), even when they are not displayed.

### Ids and voice-key naming

- Chapter id: short animal/topic word — `board`, `bunny`, `beaver`, later `elephant`, `fox`, `pony`, `lion`, …
- Lesson id: `<chapterId>_<t|j><n>` — `t` = toddler (3–5), `j` = junior (6–10). File name = `<id>.json`.
- Task id: unique within the lesson, snake_case, descriptive (`find_carrot`, `go_around`).
- Voice keys (all start with `uhu.`):
  - `uhu.lesson.<chapterId>.<t|j><n>.<name>` — lesson lines. Conventions for `<name>`:
    `title`, `intro`, `intro_2`, … , `outro`; `<taskId>` = instruction, `<taskId>_hint` = 1st-miss hint,
    `<taskId>_done` = task-specific success line, `<taskId>_<n>` = step n of a `watch` task.
  - `uhu.common.*` — shared praise, hints, transitions.
  - `uhu.map.*` — map: chapter titles, locked clearing.
  - `uhu.board.*` — already defined by `docs/ux/board.md` (check, promotion, turn).

## 2. Age-mode variants: separate files (decision)

Each lesson file targets **one** age mode (`"ageModes": ["toddler"]` or `["junior"]`). A chapter lists
its lessons separately per mode.

Why not one file with per-mode overrides:
- The modes differ in almost everything that matters — board size (3×3–5×5 vs 5×5–8×8), number and
  kind of tasks, pacing, wording (toddler lines ≤ 10 words, no square names), coordinates, rules
  (double step), star thresholds. An override layer would override nearly every field.
- Separate files keep each lesson readable and testable on its own; a content author edits one
  experience at a time; the solvability test needs no merge logic.
- Different lesson *counts* per mode in a chapter are natural (toddler subset of chapters 1–8).

`ageModes` stays an array so a future lesson that is truly identical in both modes can list both.
The loader shows a lesson only in the modes it lists **and** only via a chapter that references it.

## 3. `chapters.json`

```json
{
  "schemaVersion": 1,
  "chapters": [
    {
      "id": "board",
      "order": 1,
      "ageModes": ["toddler", "junior"],
      "titleVoiceKey": "uhu.map.chapter.board",
      "icon": "chapter.board",
      "tier": "free",
      "unlock": "previousLesson",
      "lessons": { "toddler": ["board_t1", "board_t2", "board_t3"], "junior": ["board_j1", "board_j2", "board_j3"] }
    }
  ]
}
```

| Field | Type | Req | Meaning |
|---|---|---|---|
| `id` | string | ✓ | Chapter id (unique) |
| `order` | int ≥ 1 | ✓ | Position on the map (unique). A mode's chapter sequence = chapters listing that mode, sorted by `order` |
| `ageModes` | `["toddler"\|"junior"]` | ✓ | Modes in which the chapter appears. Chapters 11–12 will be junior-only |
| `titleVoiceKey` | voice key | ✓ | Spoken on the map; its text is the visible title in junior mode |
| `icon` | manifest key | ✓ | Chapter emblem on the map (`chapter.<id>`; placeholder painted until art exists) |
| `tier` | `"free"\|"premium"` | ✓ | Content tier. **Access is decided by `EntitlementService`** using `assets/content/entitlements.json` (D-005); this field only labels the content. While `kUnlockAll = true`, every tier is accessible |
| `unlock` | `"previousLesson"\|"always"` | ✓ | See below |
| `lessons` | `{ mode: [lessonId] }` | ✓ | Ordered lesson ids; must have a key for every mode in `ageModes`, each list non-empty |

**Unlock rule `previousLesson`** (per profile, per age mode): a lesson is unlocked when the lesson
before it in the mode's flattened sequence (chapters by `order`, then `lessons[mode]` order) has been
completed at least once (any star count). The very first lesson of a mode is always unlocked.
`always` = every lesson of the chapter is unlocked (for later practice chapters). Switching age mode
keeps each mode's progress separately (progress rows are keyed by `profileId` + `lessonId`, and lesson
ids are mode-specific).

## 4. Lesson file

```json
{
  "schemaVersion": 1,
  "id": "bunny_t2",
  "chapterId": "bunny",
  "ageModes": ["toddler"],
  "titleVoiceKey": "uhu.lesson.bunny.t2.title",
  "estimatedMinutes": 2,
  "intro": ["uhu.lesson.bunny.t2.intro"],
  "tasks": [ … 3–5 tasks … ],
  "reward": { "stars": { "threeMaxHintPoints": 1, "twoMaxHintPoints": 4 } },
  "outro": "uhu.lesson.bunny.t2.outro"
}
```

| Field | Type | Req | Meaning |
|---|---|---|---|
| `id`, `chapterId` | string | ✓ | `chapterId` must exist and list this lesson |
| `ageModes` | array | ✓ | Exactly one mode in all v1 content (§2) |
| `titleVoiceKey` | voice key | ✓ | Lesson name (map clearing / lesson card; caption in junior) |
| `estimatedMinutes` | int 1–3 | ✓ | Authoring target, for the parent zone later; not shown to the child |
| `intro` | voice key[] (1–3) | ✓ | Uhu's explanation, played in order before task 1 |
| `tasks` | Task[] (3–5) | ✓ | Played in order. Pedagogy: first task is usually `watch`, then "try with help", then "do alone" |
| `reward.stars` | object | ✓ | Thresholds, §8 |
| `outro` | voice key | ✓ | Goodbye line after the stars appear |
| `type` | `tasks` \| `game` | — | Default `tasks`. `game`: §4.1 |

### 4.1 Game lessons (`"type": "game"`)

A whole game against a forest opponent instead of tasks: the last step of the `start` chapter
(`start_j4`, the Hedgehog) and of `classic` (`classic_j4`, the Hedgehog with real chess pieces).

```json
{
  "schemaVersion": 1,
  "id": "start_j4",
  "chapterId": "start",
  "ageModes": ["junior"],
  "titleVoiceKey": "uhu.lesson.start.j4.title",
  "estimatedMinutes": 10,
  "type": "game",
  "intro": ["uhu.lesson.start.j4.intro"],
  "game": { "opponent": "hedgehog" },
  "outro": "uhu.lesson.start.j4.outro"
}
```

- `game.opponent` (required) is a `ForestOpponent` name: `hedgehog`, `badger`, `wolf` or `bear`. In a
  free chapter it must be a free opponent (only the Hedgehog).
- `game.pieces` (optional): `animals` or `classic`, the look the game opens with (D-036). Without it the game
  looks like the child's other games. The child can still switch.
- Junior only: younger children have mini-games instead of whole games (PROJECT_BRIEF §3.3).
- `tasks` and `reward` are not allowed. `estimatedMinutes` may be 1–15.
- On the map it is a stone like any other and follows the same unlock rules. Opening it goes to
  `/play/<opponent>?lesson=<id>`: the ordinary game screen, where Uhu says `intro` instead of the
  opponent's introduction, Home and Back lead to the map, and an unfinished game waits there as usual
  (it is the same stored game as the one from the opponent list).
- **Completed when the game ends, whatever the result** (win, loss or draw), always with **3 stars**:
  losing is never punished. After the end line (`uhu.board.game_end.*`) Uhu says `outro`, then any new
  rewards. A win also counts as beating the opponent (`play_<opponent>`), as in a game from the list.
  Leaving before the end completes nothing.

## 5. Task — common fields

```json
{
  "id": "go_around",
  "type": "reachSquare",
  "position": { "placement": "4/4/4/RP2", "sideToMove": "white" },
  "board": { "movable": ["a1"] },
  "decorations": [],
  "voice": { "instruction": "uhu.lesson.beaver.t3.go_around", "hint": "uhu.lesson.beaver.t3.go_around_hint" },
  "solution": ["a1a2", "a2d2", "d2d1"]
}
```

| Field | Type | Req | Meaning |
|---|---|---|---|
| `id` | string | ✓ | Unique within the lesson |
| `type` | enum | ✓ | `watch` · `tapSquares` · `whereCanGo` · `reachSquare` · `collectCarrots` · `capture` (§7) |
| `position` | Position | ✓ | §5.1 |
| `board` | BoardOptions | – | §5.2 |
| `decorations` | Decoration[] | – | §5.3; static overlays authored by hand |
| `voice` | TaskVoice | ✓ except `watch` | §6 |
| `solution` | string[] | ✓ | Intended answer: squares (tap types) or UCI moves (move types, `watch`). Verified by the content test |
| `alternativeSolutions` | string[][] | – | Other intended answers of the **same length** (move types). Required when `acceptPolicy` is `solution` and another shortest line exists |

### 5.1 Position

| Field | Type | Req | Meaning |
|---|---|---|---|
| `placement` | string | ✓ | FEN piece placement for any size 3–8 × 3–8 (rows top → bottom, `/`-separated, size inferred — see `lib/chess/chess.dart`). Uppercase = Sun, lowercase = Moon. `P` Bunny, `R` Beaver, `B` Elephant, `N` Pony, `Q` Fox, `K` Lion |
| `sideToMove` | `"white"\|"black"` | – | Default `"white"` (Sun). Engine sides are `white` = Sun, `black` = Moon |
| `castling` | string | – | FEN castling field, default `"-"`. Only meaningful on 8×8 with kings |
| `enPassant` | string | – | FEN ep square, default `"-"` |
| `rules` | object | – | Overrides of `RuleSet.defaultFor(size)`: `{ "castling": bool, "enPassant": bool, "pawnDoubleStep": bool }`. Small boards default to all off (D-004); set `"pawnDoubleStep": true` to enable the big jump on a small board |

Loader: `Position.fromFen("<placement> <w|b> <castling> <enPassant> 0 1", rules: …)`. Kings are optional
(D-004); with no kings there is no check logic. Every task is played with **`Position.playKeepingTurn`**
(D-013): the child's side keeps the turn, the other side never moves. Pieces of the other side are
targets, obstacles or scenery.

Validation that FEN enforces and authors must respect: a pawn may not stand on its promotion rank;
on 8×8 also not on its own first rank (no Moon Bunny on rank 8, no Sun Bunny on rank 1). On small
boards a Sun Bunny on rank 1 is fine.

### 5.2 BoardOptions

| Field | Type | Default | Meaning |
|---|---|---|---|
| `showCoordinates` | `"auto"\|"on"\|"off"` | `"auto"` | `auto` = none. The switch in the grown-ups' settings covers games, mini-games and daily quests, not lessons (D-037). `on` forces coordinates in junior (lessons that name squares). **Toddler mode never shows coordinates**, whatever the value |
| `orientation` | `"sunAtBottom"\|"moonAtBottom"` | `sunAtBottom` | |
| `movable` | square[] | all pieces of the side to move | → `ChessBoard.movableSquares`. Other own pieces are frozen (touch → friendly wiggle, never a mistake). The set follows the piece as it moves (engine replaces `from` with `to` after each accepted move) |
| `promotion` | `"auto"\|"fox"\|"beaver"\|"elephant"\|"pony"` | `auto` | `auto` = `PromotionPolicy.forAge` (toddler: Fox; junior: the child picks). A promoting move in a solution must be one the board can make; with `auto` in junior, list every animal as an alternative (chapter 11, `special_j2`) |
| `pieces` | `"animals"\|"classic"` | `animals` | How the pieces look and what a screen reader calls them (D-036). Lessons never follow the switch in games: the lines name one or the other. Only the chapter `classic` uses `classic` (test) |

Interactivity is derived from the task type: move types → `interactiveSides` = side to move;
tap types and `watch` → board in **tap mode** (§10) or disabled.

### 5.3 Decorations

`{ "kind": <kind>, "squares": [square, …] }` → the board's `decorations` map. Kinds (v1):

| kind | Manifest key | Look / meaning |
|---|---|---|
| `carrot` | `deco.carrot` | Carrot on the square. **Generic rule (all task types incl. `watch`):** when a piece of the side to move lands on a carrot square, the carrot is collected (pop animation + `uhu.common.carrot.got`/sfx) and removed |
| `flag` | `deco.flag` | Goal flag (reachSquare default target marker) |
| `highlight` | `deco.highlight` | Soft tint marking a street/path/area. Visually distinct from the hint glow (no pulse, no sparkles) |
| `pawprint` | `deco.pawprint` | Engine-added: marks a square already found in `tapSquares` (mode `all`) / `whereCanGo` |

Decorations never block moves; they are purely visual. Content may only author `carrot`, `flag`,
`highlight`; `pawprint` is engine-generated.

## 6. Voice, mistakes and hints (all interactive types)

### TaskVoice

| Field | Req | Default | When |
|---|---|---|---|
| `instruction` | ✓ | — | When the task starts; replayed by the Repeat (ear) button and after ~12 s idle (toddler) / never automatically (junior) |
| `hint` | – | random `uhu.common.try_again.1..3` | After the **1st** mistake of a step |
| `glowHint` | – | `uhu.common.hint.glow` | After the **2nd** mistake of a step, together with the glow |
| `success` | – | random `uhu.common.praise.1..6` (no immediate repeat) | When the task is solved |

### Steps, mistakes, escalation

A task consists of **steps**: one tap (tap types) or one accepted move (move types). A multi-step task
(e.g. collect 3 carrots) has several steps.

- **Mistake** (type-specific definition in §7) → gentle board feedback (bounce / spring-back, never
  red, never a buzzer) and escalation **within the current step**:
  1. 1st mistake → `hint` voice.
  2. 2nd mistake → `glowSquares` = the step's hint squares (§7) + `glowHint` voice.
  3. Further mistakes → glow stays; `uhu.common.hint.glow_again` (at most once every 2 misses so Uhu
     does not nag).
- A correct step clears the glow and resets the step's mistake counter to 0.
- **Never mistakes:** touching a frozen/opponent piece (wiggle), touching a piece with no moves
  (wiggle; may play `uhu.common.hint.cant_move` once per task), dragging off the board, cancelling a
  promotion, tapping a `neutral` or already-found square (`uhu.common.hint.found_already`), tapping
  during voice playback (the board is disabled while Uhu explains in toddler mode).
- **Success is always reachable:** the glow always points to a correct next step, and accept policies
  (§7.7) never let the child reach a dead end.

### Hint points (for stars)

Per step: 1st mistake +1, 2nd mistake +1 (max 2 per step). Further mistakes in the same step add
nothing. Move-count tasks: +1 once if the task is completed in more moves than `par`.
`watch` tasks add nothing. The lesson's hint points = sum over tasks.

## 7. Task types

Board mode per type: **tap mode** = no piece can be picked up; every square tap (empty or occupied)
is reported to the host (needs `onSquareTap`, §10). **Move mode** = normal board with
`interactiveSides` = side to move, `movableSquares`, `acceptMove` from the accept policy.

### 7.1 `watch` — Uhu demonstrates

| Field | Req | Meaning |
|---|---|---|
| `steps` | ✓ (1–5) | `{ "voice": key ✓, "move": uci?, "highlight": square[]?, "pieces": "animals"\|"classic"? }`. `pieces`: as the step begins, the pieces on the board turn into that set and stay so until the task ends |
| `solution` | ✓ | The step moves in order (test checks legality with `playKeepingTurn`); `[]` if none |

Playback: board `enabled = false`. For each step: show `highlight` (as `highlight` decorations,
replacing the previous step's) and play `voice`; when the voice ends, animate `move` (pass the new
position + `lastMove`), pause ~600 ms, next step. Carrot decorations are collected by demo moves. After
the last step, play `uhu.common.watch.your_turn` (only if the next task is interactive) and show the
big Continue button; Repeat replays the whole demo from the start position. No mistakes, no hint points.

### 7.2 `tapSquares` — tap the square(s) that match

| Field | Req | Meaning |
|---|---|---|
| `targets` | ✓ | Correct squares (non-empty) |
| `mode` | ✓ | `"any"` — one correct tap solves; `"all"` — every target must be tapped, any order |
| `neutral` | – | Squares whose taps are ignored (e.g. the Bunny's own square in "tap the Bunny's street"). Must not overlap `targets` |
| `solution` | ✓ | `any`: one target; `all`: all targets |

Board: tap mode. Tapping a piece counts as tapping its square ("tap the Bunny").
- Correct tap: `all` → `pawprint` on the square + short sparkle sfx (praise only at the end); `any` → solved.
- Mistake: a tap on a square not in `targets ∪ neutral ∪ found`.
- Hint squares: `any` → the first target in `targets` order; `all` → the first not-yet-found target.
- Success: `any` after one correct tap; `all` when every target is found.

### 7.3 `whereCanGo` — tap every square the piece can go to

| Field | Req | Meaning |
|---|---|---|
| `piece` | ✓ | Square of the piece (any side) |
| `solution` | ✓ | Expected squares. **The engine computes the truth with `position.reachableSquares(piece)`**; the content test asserts it equals `solution` |

Board: tap mode, no legal-move markers. Same rules as `tapSquares` mode `all` with
`targets = reachableSquares(piece)` and `neutral = [piece]`. On success, the engine may briefly show the
piece's legal markers as confirmation (Stage 3: optional).

### 7.4 `reachSquare` — move a piece to the target

| Field | Req | Meaning |
|---|---|---|
| `piece` | ✓ | Square of the piece that must arrive (tracked as it moves) |
| `target` | ✓ | Goal square (empty) |
| `targetDecoration` | – | `"flag"` (default) · `"carrot"` · `"none"` |
| `par` | – | Move count for 3 stars; default = `solution.length`; must equal the shortest solution |
| `acceptPolicy` | ✓ | §7.7 |
| `solution` | ✓ | Shortest UCI line |

Move mode; `movable` defaults to all pieces of the side to move (so "which Bunny can reach the
carrot?" works: other movable pieces exist, their moves are rejected by the policy).
- Mistake: illegal attempt, or a legal move rejected by `acceptPolicy` (`rejectedByHost`).
- Hint squares: the `to` square of the next move of a shortest line from the **current** position
  (the authored line while the child is on it, otherwise BFS); plus its `from` square when more than
  one own piece is movable.
- Success: the tracked piece stands on `target`.

### 7.5 `collectCarrots` — land on every carrot

| Field | Req | Meaning |
|---|---|---|
| `carrots` | ✓ | Squares (empty at start). Drawn automatically as `carrot` decorations |
| `allowCaptures` | – | Default `true` (a capture is just a move) |
| `par` | – | Default = `solution.length`; must equal the BFS minimum |
| `acceptPolicy` | ✓ | §7.7 |
| `solution` | ✓ | Shortest line |

A carrot is collected when a movable piece's move **ends** on it (sliding over a carrot does not
collect it — that is how real chess moves work, and it teaches stopping). Mistakes and hint squares
as `reachSquare`; BFS state = (position, remaining carrots). Success: no carrots left
(`uhu.common.carrot.all`, then `uhu.common.few_moves` in junior if moves ≤ `par`, then success line).

### 7.6 `capture` — take the target piece(s)

| Field | Req | Meaning |
|---|---|---|
| `targets` | ✓ | Squares of pieces of the other side |
| `mode` | ✓ | `"all"` — take every target, any order; `"any"` — taking one target solves ("which one can be taken?") |
| `solution` | ✓ | One intended line |

Accept rule (fixed, no `acceptPolicy`): a legal move is accepted **iff it captures a remaining
target**; any other legal move is rejected (mistake). Hint squares: `from` + `to` of a capture of a
remaining target that keeps the task solvable (BFS). Success per `mode`. Captured animals "hop off to
rest" (board capture animation), never "eaten".

### 7.7 Accept policies (move types `reachSquare`, `collectCarrots`)

| Policy | Accepts | Use |
|---|---|---|
| `solution` | Only the next move of `solution` or of an `alternativeSolutions` line consistent with the moves so far | Single-move tasks; short pawn tasks where any other move is off-topic. Content test: every shortest winning line must be listed |
| `keepsSolvable` | Any legal move of a movable piece **after which the goal is still reachable** (BFS over `playKeepingTurn`, depth ≤ 12) | Exploration tasks (Beaver routes). Wandering is allowed; it only costs a star if over `par`. Prevents dead ends (e.g. a Bunny hopping past the only path to a carrot) |
| `anyLegal` | Any legal move of a movable piece | Only when every position stays solvable (sandbox-like levels). Not used in v1 content |

BFS is cheap for these tasks (≤ 8×8, 1 mover, ≤ 6 carrots/targets) and runs in the engine (pure Dart,
`lib/features/lessons/` domain layer, no Flutter).

## 8. Reward and stars

```json
"reward": { "stars": { "threeMaxHintPoints": 1, "twoMaxHintPoints": 4 } }
```

- 3 stars if lesson hint points ≤ `threeMaxHintPoints`; 2 stars if ≤ `twoMaxHintPoints`; otherwise
  **1 star**. Never 0 — completing the lesson always gives at least one star, and completion is always
  possible (glow hints + accept policies).
- Defaults used in v1 content: toddler `1 / 4` (one voice nudge still earns 3 stars), junior `0 / 3`
  ("3 stars = no hint needed").
- Replaying keeps the best result. The completion screen celebrates whatever was earned
  (`uhu.common.lesson.stars`) and never mentions missing stars. Stickers/cosmetics (Stage 6) will be an
  additive optional `reward.sticker` field.

## 9. `voice_lines.json`

```json
{
  "schemaVersion": 1,
  "sourceLanguage": "en",
  "lines": {
    "uhu.common.praise.1": { "en": "Great job!", "notes": "Praise after a solved task. …" }
  }
}
```

- `en` is the source script; `ru` and `az` are added by `localization-specialist` (same object, keys
  `ru`, `az`). `notes` is for translators/voice actors only — never shown in the app.
- Junior mode shows the line's text as a caption under Uhu (D-017); toddler mode never shows text.
- Toddler lines: ≤ 10 words, no square names, no "wrong/mistake" vocabulary (GLOSSARY §4).
- Audio file: `assets/audio/{lang}/{key}.m4a`; missing audio → TTS fallback (D-008).

## 10. Board API requirements for the lesson engine

Found while designing against `lib/core/board/` (Stage 2). Items 1–2 are **required** for
`tapSquares` / `whereCanGo`.

1. **`onSquareTap(Square)` host callback (missing).** `BoardController` emits `EmptySquareTouched`,
   but `ChessBoard` swallows it (`chess_board.dart`, `case EmptySquareTouched() …: visual = false`).
   Taps on occupied squares of a non-interactive side produce `onNotYourTurn` with a "not your turn"
   wiggle — wrong feedback for "tap the Bunny's square".
   Proposal: a **tap mode** (e.g. `ChessBoard.tapMode: true` or `InteractiveSides.none` +
   `onSquareTap`) in which no piece is selectable and every on-board tap (empty or occupied) calls
   `onSquareTap` with neutral `select` feedback (a piece does a small happy hop, not the wiggle).
2. **Host-triggered square feedback.** In tap mode the host must show a gentle miss on a square
   (bounce sfx + small square shake/flash, reduced-motion: flash) and a "found" sparkle. Either a
   controller method (`signalMiss(square)`, `signalFound(square)`) or a transient-effect input.
3. **Watch playback** works with today's API (`enabled: false` + new `position`/`lastMove`), but the
   lesson engine needs to know when the move animation finished to start the next step — an
   `onAnimationEnd` callback or a documented fixed duration (§6 of board.md: 220 ms + landing 120 ms).
4. Nice to have: `showMoveMarkers: bool` (default true) to hide legal-move dots for future junior
   puzzle tasks where the dots would give the answer away. Not needed for chapters 1–3.
5. Decorations are `Map<Square, Widget>`; the engine maps decoration kinds → widgets via manifest keys
   `deco.carrot`, `deco.flag`, `deco.highlight`, `deco.pawprint` (to be added to `assets/manifest.yaml`,
   `kind: painted` placeholders), plus chapter emblems `chapter.board`, `chapter.bunny`, `chapter.beaver`.

## 11. Content test (to be written by the developer)

`test/content/lessons_test.dart` must, for every file:
- Parse against this schema (required fields, enums, 3–5 tasks (none in a game lesson), unique ids, every lesson referenced by
  exactly one chapter for each of its modes, every chapter lesson file exists).
- Build each `position` with `Position.fromFen` (no `FenException`); toddler boards ≤ 5×5,
  junior ≥ 5×5; all squares in targets/decorations/highlights on the board.
- Every voice key used exists in `voice_lines.json` with `en`; every `uhu.lesson.*` key is used.
- Per type: `watch` moves legal in order; `tapSquares` solution ⊆ targets (`all`: equal sets);
  `whereCanGo` `reachableSquares == solution`; move types: replay `solution` and every alternative with
  `playKeepingTurn` under the accept rules → goal reached exactly on the last move, every promotion one
  the board can make; `par` equals the BFS minimum; for `acceptPolicy: solution`, every shortest winning line is
  listed.
- Game lessons: no tasks, junior only, a known opponent that is free when the chapter is.

A reference implementation of these checks was used to verify the v1 content (all 17 lessons, 69
tasks pass).
