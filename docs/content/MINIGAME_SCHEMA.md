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
| `type` | Engine: `collectCarrots` · `hideLion` · `bunnyBattle` · `whereCanGo` · `countThreats` · `mateInOne` |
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
- One-sided or with blockers: child moves until the Lion is **not** in check.
- Win: `!position.isCheck` after a legal move by the side to move's opponent wait —
  actually after the child's move with turn kept or flipped per engine:
  engine uses normal `play` (turn flips) only if needed; default is
  `playKeepingTurn` when only the Lion moves and the threat is static after escape.
  **Rule:** apply `play` (full turn flip). Win when after the child's move the
  opponent to-move is **not** delivering check to the child — i.e. the child's
  king is safe in the resulting position (`!after.withSideToMove(child).isCheck`).
  Practical check: `!position.play(move).isAttacked(kingSq, enemy)`.

Simpler authored rule used by the engine:
- Start: child's side to move, king in check.
- Child plays one legal move (or more if `multiMove: true`).
- Win when the child's king is not attacked after the move(s).
- Default `multiMove: false` (one escape move). Levels may set `multiMove: true`
  with `par` > 1 for longer escapes.

### 4.3 `bunnyBattle`
- `childSide`: `"white"` | `"black"` (default white / Sun)
- Pawns only on the board (validated).
- Two-sided `play`. Child moves; then a sleepy opponent pushes a random legal
  pawn move (prefer forward non-capture).
- Win: child's pawn promotes (any promotion).
- Toddler: if the opponent would promote first → soft reset + hint (no "you lost").
- Junior: friendly Moon-wins message + replay.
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
- `answer`: int (must equal `position.attackersOf(target, by).length`)
- UI: large number buttons 0–8; one tap submits.
- `solution`: `["<answer>"]` as a string for the verifier.

### 4.6 `mateInOne` (junior only)
- Full check rules; both kings present.
- Child finds a move that checkmates.
- `solution`: UCI of the mating move(s); `alternativeSolutions` optional.
- Win: after `play(move)`, `position.isCheckmate`.

## 5. Stars and hints

Same hint-point idea as lessons: miss / illegal → +1 hint point; glow after 2
misses (toddler). Toddler completion always awards 3 stars. Junior uses
`stars.threeMaxHintPoints` / `twoMaxHintPoints`, and over-`par` moves only
affect collect/hide/mate stars the same way (silent over-par, D-018).

## 6. Voice keys

- `uhu.minigame.<gameId>.title` — hub
- `uhu.minigame.<level>.…` — per level
- Shared praise/hints: `uhu.common.*`

## 7. Definition of Done for content

- Every level file parses and is listed exactly once.
- Solvability test: each level can be won by playing `solution`
  (and opponent script for `bunnyBattle`).
- Every voice key exists in `voice_lines.json` (az/ru/en).
- Toddler boards ≤ 5×5; `countThreats` / `mateInOne` are junior-only.
