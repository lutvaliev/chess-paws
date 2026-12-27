# Mini-game content schema — version 1

Status: Stage 4 · Owner: learning-content-designer
Consumers: flutter-developer (engines, loader, UI), localization-specialist, qa-engineer
Related: PROJECT_BRIEF §3.2, §9 · DECISIONS D-004, D-005, D-013, D-021 · LESSON_SCHEMA.md

Mini-games are **data**. Adding a level = adding a JSON file and listing its id in
`minigames.json`; no code change. Engines are reusable; levels carry parameters.

---

## 1. Files

| File | Content |
|---|---|
| `assets/content/minigames.json` | Catalog of games, age modes, tiers, level ids |
| `assets/content/minigames/<levelId>.json` | One level |
| `assets/content/voice_lines.json` | Shared; keys under `uhu.minigame.*` and `uhu.common.*` |

- Top-level `"schemaVersion": 1`. Loader rejects a higher major version (hide the
  level; never crash).
- Squares are algebraic (`"c3"`), moves are UCI (`"b1c2"`, promotion `"e7e8q"`).
- Level id: `<gameShort>_<t|j><n>` — `t` toddler, `j` junior. File = `<id>.json`.

## 2. `minigames.json`

```json
{
  "schemaVersion": 1,
  "games": [
    {
      "id": "collect_carrots",
      "type": "collectCarrots",
      "ageModes": ["toddler", "junior"],
      "tier": "free",
      "titleVoiceKey": "uhu.minigame.collect_carrots.title",
      "icon": "minigame.collect_carrots",
      "levels": {
        "toddler": ["carrots_t1", "carrots_t2", "carrots_t3"],
        "junior": ["carrots_j1", "carrots_j2", "carrots_j3"]
      }
    }
  ]
}
```

| Field | Meaning |
|---|---|
| `id` | Game id (unique) |
| `type` | Engine: `collectCarrots` · `hideLion` · `bunnyBattle` · `whereCanGo` · `countThreats` · `mateInOne` · `mateInTwo` |
| `ageModes` | Modes that show this game |
| `tier` | `free` / `premium` (access via `EntitlementService`, D-005) |
| `titleVoiceKey` | Hub title (spoken; caption in junior) |
| `icon` | Manifest key (placeholder until art) |
| `levels` | Ordered level ids per mode listed in `ageModes` |

Unlock: levels unlock in order per game + age mode (same `previousLesson` idea as
chapters). First level always unlocked. Progress keys are level ids via
`ProgressRepository` (D-021).

## 3. Shared level fields

```json
{
  "schemaVersion": 1,
  "id": "carrots_t1",
  "gameId": "collect_carrots",
  "type": "collectCarrots",
  "ageModes": ["toddler"],
  "titleVoiceKey": "uhu.minigame.carrots.t1.title",
  "intro": ["uhu.minigame.carrots.t1.intro"],
  "position": { "placement": "4/4/4/R3", "sideToMove": "white" },
  "voice": {
    "instruction": "uhu.minigame.carrots.t1.instruction",
    "hint": "uhu.minigame.carrots.t1.hint",
    "success": "uhu.minigame.carrots.t1.success"
  },
  "stars": { "threeMaxHintPoints": 0, "twoMaxHintPoints": 2 },
  "outro": "uhu.minigame.carrots.t1.outro",
  "solution": ["a1a4"]
}
```

| Field | Req | Meaning |
|---|---|---|
| `id`, `gameId`, `type` | ✓ | `type` must match the catalog game |
| `ageModes` | ✓ | Exactly one mode in v1 content |
| `titleVoiceKey`, `intro`, `outro` | ✓ | Voice |
| `position` | ✓ | Same shape as lessons (`placement` + `sideToMove`, optional `rules`) |
| `voice` | ✓ | instruction / optional hint / glowHint / success |
| `stars` | ✓ | Junior thresholds; toddlers always get 3 on win (D-018) |
| `solution` | ✓ | Authored answer for the solvability test |

## 4. Per-type fields

### 4.1 `collectCarrots`
- `carrots`: square[] (non-empty)
- `par`: int ≥ 1 (moves for 3 stars / over-par silence)
- `allowCaptures`: bool (default true)
- `board.movable`: optional square[] (piece(s) the child may move)
- One-sided: `playKeepingTurn`. Win when all carrots are collected.

### 4.2 `hideLion`
- `piece`: square of the child's Lion (king) — must be in check at start
- `par`: int ≥ 1
- `solution`: exactly one UCI escape move.
- Start: the child's side is to move and the Lion is in check.
- The child plays one legal move (`play`, turn flips). A legal move never
  leaves the Lion attacked, so any legal move (step away, block or capture)
  wins; illegal attempts count as misses.

### 4.3 `bunnyBattle`
- `childSide`: `"white"` | `"black"` (default white / Sun)
- Pawns only on the board (validated).
- Two-sided `play`. Child moves; then a sleepy opponent pushes a random legal
  pawn move (prefer forward non-capture).
- Win: child's pawn promotes (any promotion), or the opponent has no legal
  move left after the child's move.
- Soft loss: the opponent promotes first, or the child has no legal move.
  Uhu says `uhu.minigame.common.almost` and the board resets after a short
  beat (same for toddler and junior; never "you lost").
- `solution`: one winning UCI line for the child assuming a fixed opponent
  script in `opponentScript` (UCI[]), used only by the content test.

### 4.4 `whereCanGo`
- `piece`: square of the piece to explore
- Tap mode: child taps every reachable square (engine truth =
  `position.reachableSquares(piece)`).
- `solution`: those squares as algebraic names (order = hint order).

### 4.5 `countThreats` (junior only)
- `target`: square to count attackers on
- `by`: `"white"` | `"black"` (who attacks)
- `by`: `"white"` | `"black"` (required)
- `answer`: int 0 to 8, the range of the count pad (must equal
  `position.attackersOf(target, by).length`)
- UI: number buttons 0–8 (48–64 pt; two rows, 5 + 4, on phones); one tap submits. The board gets its space
  first; the question shrinks its text to a fixed height.
- `solution`: `["<answer>"]` as a string for the verifier.

### 4.6 `mateInOne` (junior only)
- Full check rules; both kings present.
- Child finds a move that checkmates.
- `solution`: UCI of the mating move(s); `alternativeSolutions` optional.
- Win: after `play(move)`, `position.isCheckmate`.

### 4.7 `mateInTwo` (junior only, D-035)
- `solution`: exactly two UCI moves, the first move and the mating move.
- `opponentScript`: exactly one UCI move, the reply between them.
- `finish`: a voice object like `voice`, for the second move (`voice` is for the first).
- Judged by the rules, not by `solution`: a first move stays if mate follows **every** reply
  (`Position.forcesMate`), any mating move wins. Other moves bounce back and count as a miss;
  the first move is never lost.
- After two misses in one step the animal to move lights up (not the square to go to).
- Content rules (tested): no mate in one, exactly one first move that works, one mating move after
  every reply, no position used twice among the mate puzzles.

## 5. Stars and hints

Same hint-point idea as lessons: miss / illegal → +1 hint point; glow after 2
misses (toddler only, except `mateInTwo`, §4.7). Toddler completion always awards 3 stars. Junior uses
`stars.threeMaxHintPoints` / `twoMaxHintPoints`; finishing collect/hide over
`par` adds one hint point, as in lessons (silent over-par, D-018).

Levels open only from the hub's rules: the game's tier must be accessible,
the level must belong to the current age mode and the previous level must be
completed. A deep link to any other level redirects to the hub.

## 6. Voice keys

- `uhu.minigame.<gameId>.title` — hub
- `uhu.minigame.<level>.…` — per level
- Shared praise/hints: `uhu.common.*`

## 7. Definition of Done for content

- Every level file parses and is listed exactly once.
- Solvability test: each level can be won by playing `solution`
  (and opponent script for `bunnyBattle` and `mateInTwo`).
- Every voice key exists in `voice_lines.json` (az/ru/en).
- Toddler boards ≤ 5×5; `countThreats` / `mateInOne` / `mateInTwo` are junior-only.
