# UX spec — Forest map (Stage 3)

Status: ready for implementation · Owner: ux-designer · Consumers: flutter-developer, localization-specialist, qa-engineer
Related: PROJECT_BRIEF §1–3, §6, §8 · DECISIONS D-005, D-008, D-012, D-017 · docs/ux/board.md · docs/ux/lesson.md

## 1. Purpose

The map is the app's home (`AppRoutes.map` = `/`) and replaces the Stage 0 placeholder. The child sees a
forest path that climbs through **glades** (chapters). Each lesson is a **stepping stone** on the path.
Uhu sits next to the stone to play now. One obvious action: **tap the bouncing stone**.

The map only *renders* state. Chapters, lesson order, age modes and unlock rules come from
`assets/content/chapters.json` (D-017); stars come from progress (Drift, per `profileId`); premium state
comes from `EntitlementService` (D-005). The map never decides what is unlocked.

## 2. Structure

- Vertical scroll, journey goes **upwards**: chapter 1 at the bottom, later chapters above (climbing =
  progress). Build with a reversed lazy list (offset 0 = bottom).
- Content = sections in order: `[glade 1][stones of ch. 1][glade 2][stones of ch. 2] …` with the path
  drawn continuously through all of them. A top cap (misty treetops, a rainbow arc) ends the map.
- **Toddler** (3–5): only chapters whose `ageModes` contain `toddler`, in data order. No text anywhere.
- **Junior** (6–10): all junior chapters. Short chapter name on a wooden sign at each glade.
- Age mode switch (debug sheet, later parent zone) rebuilds the map; scroll goes to the new current stone.

### 2.1 Stone states (per lesson)

| State | When (from data/progress) | Look | Tap |
|---|---|---|---|
| **Current** | first available, not-completed lesson in map order | available look + Uhu next to it + bounce | open lesson |
| **Available** | unlocked, not completed (non-current) | bright stone, gentle bounce (slower, smaller) | open lesson |
| **Completed** | ≥ 1 star stored | bright stone, paw-print engraved, 3 star slots above (earned filled) | open lesson (replay) |
| **Sleeping** (locked by progress) | unlock rule not met | flat muted stone, moss on top, no outline, no motion | "sleeping" feedback, §5 |
| **Premium** (D-005) | `EntitlementService` says no access | like Available but 60 % saturation; small lock on the glade sign | "ask a grown-up", §5 |

Stars on stones are best-ever (never decrease on replay). Never 0 stars: a completed lesson has 1–3.

### 2.2 Glade states (per chapter)

| State | Look |
|---|---|
| Open | sunny clearing, chapter emblem animal awake (idle blink every 4–6 s, random) |
| Sleeping | clearing partly covered by 3 round bushes; emblem animal asleep (closed-eye arcs, slow breathing scale 1.0↔1.03, 2400 ms); 3 small "z" zigzag strokes drifting up (drawn lines, not a font glyph) |
| Premium | Open look, plus a small lock badge on the sign corner (junior) / on the emblem's base (toddler) |
| Completed (all lessons ≥ 1 star) | Open look + flower ring around the emblem base |

No padlock on progress-locked content (sleeping bushes only). The lock icon is reserved for premium,
is small (28 pt), never pulses, never shows a price, never navigates to the paywall.
With `kUnlockAll = true` (current), Premium never appears.

## 3. Layout

Units in pt. Map content column width `W = min(screenWidth, 600)`, centred; on wider screens the
background (meadow + extra trees) fills the full width.

| Element | Toddler | Junior |
|---|---|---|
| Stone diameter (tap target = stone + 8 pt slop on all sides) | **96** | **72** |
| Vertical distance between stone centres | 150 | 120 |
| Stone x positions (fraction of W, repeating) | 0.50 → 0.72 → 0.50 → 0.28 → … | same |
| Glade section height | 260 | 240 |
| Chapter emblem (animal / mini-board) | 128 | 112 |
| Uhu on the map | 88 | 72 |
| Star slots above a completed stone | 3 × 22, arc | 3 × 18, arc |
| Chapter sign | — (none) | wooden plank 40 tall, text 18 pt bold, max 1 line, ellipsis |

- The path's x interpolates smoothly (cubic) between stone centres and passes through each glade's
  centre (glade at x = 0.5 W).
- **Uhu** sits on a tree stump beside the current stone, on the side with more room: stone at 0.72 or
  0.50 → Uhu at stone x − 0.30 W; stone at 0.28 → Uhu at stone x + 0.30 W. Bottom-aligned with the stone.
- **Top bar** (fixed, inside SafeArea, on plain #C9DC9C; the map starts below it with a 16 pt soft fade,
  so its buttons never cover a stone): reuses `BoardTopBar` positions. Top-left **Home** = "go to Uhu": smooth-scrolls to the current
  stone (on the map there is no other home; the button keeps its place and meaning "back to my spot").
  Top-right **Repeat** replays the last map instruction (§6). Sizes 64 / 48 as on board screens.
- **Bottom shelf** with the buttons: rewards.md §2.1. The map ends at its top edge.
- Right edge above the shelf (debug builds only): debug button, §8.
- Phones 375×667: toddler shows ~3 stones + Uhu at once; junior ~4–5.
- Tablets: same sizes (do not scale stones up past these values); more of the path is visible.
- Text scaling: only the junior chapter sign has text; it scales up to 1.3×, then ellipsizes. Full name
  is in the semantics label.

## 4. Placeholder art (drawn shapes, D-012)

All via CustomPaint; each glade section is one painter; registered in `assets/manifest.yaml`
(`map.background`, `map.glade.<chapterId>`, `map.stone`, `map.tree.*`) so final art can replace it.

| Thing | Shapes and colors |
|---|---|
| Meadow background | vertical gradient, the same color #C9DC9C at both section edges, #DFE9B4 in the light, #B0CB85 in the shade; pale contour lines every 150 pt (D-025) |
| Trees | `ForestSprite` broadleaf, fir, shrub, flowers, grass from the owner's picture, placed **deterministically** (seed = chapter index) clear of the trail, stones, Uhu, glade and sign; far ones first |
| Path | sandy stroke 36 (toddler 44), gradient #F9E9BC → #E8C48A, soft shade #AB8B55 @ 34 % below it, small scuffs #BD9B65. Brook #83B4A5 / #ADD2BB with a plank bridge in every other chapter |
| Glade (clearing) | oval of sunlight #FFF5C5 fading to nothing |
| Chapter emblem | the chapter's animal drawn with the existing animal piece painter (Sun team) at emblem size, standing on a light stone disc; chapter "board" = a mini 3×3 checker (`lightSquare` / `darkSquare`) with wooden frame |
| Chapter sign (junior) | rounded rect radius 8, #F3D9A4 fill, #8A5A35 2 pt outline, two little posts; text #3A2E2A (contrast ≈ 10:1, AA) |
| Stone | circle, fill #F3EBCB, outline #6B5A48 4 pt, bottom shadow = offset ellipse black 15 % (no blur), top highlight arc white 40 %. Completed: engraved paw print (4 toe ovals + pad) #C9B88E in the centre |
| Sleeping stone | circle, fill #B9C2A8, no outline, moss blob #8DB46A on the top third, smaller (0.85 × diameter) |
| Star (slot) | 5-point rounded star; earned: fill `sunBadge` #FFE066 + #B07A1A 2 pt outline; not earned: no fill, #FFFFFF @ 70 % outline 2 pt (neutral, not grey/sad) |
| Premium lock | rounded padlock 28 pt, body #B07A4A, shackle #6B5A48, outlined; on a cream disc |
| Uhu | existing `UhuPlaceholder` (CustomPaint owl) at 88 / 72 on a stump (rounded rect #8A5A35, top ellipse #C9A86A with ring line) |
| Top cap | misty far tree line, pastel rainbow arc (5 strokes, 10 pt each), near trees; the trail ends behind bushes |

## 5. Interaction and feedback

| Event | Animation (normal) | Reduced motion | Sound | Haptic |
|---|---|---|---|---|
| Current stone idle | bounce: translateY 0 → −10 → 0, 900 ms easeOutQuad / easeInQuad, then 1400 ms rest; squash on landing 1.06/0.94 100 ms | static: soft `hint` ring 6 pt around the stone | — | — |
| Available (non-current) idle | same bounce at −5, 3000 ms rest, phase-offset per stone | static thin ring | — | — |
| Tap available / completed stone | press scale 0.92, 100 ms; Uhu flaps (body squash 1.1/0.9, 150 ms); route transition zoom from stone 1.0→1.05 + fade, 300 ms | press highlight only; fade 150 ms | `sfx.ui.tap` | light |
| Tap sleeping stone / glade | bushes rustle (rotate ±4°, 300 ms), sleeping animal "snore" breathing 1.0→1.08→1.0 | bushes flash lighter once | `sfx.map.sleeping` | selection |
| ... then voice | Uhu: `uhu.map.locked` (once per 10 s; repeated taps in that window only rustle) | | | |
| Tap premium stone / glade | lock does a tiny tilt ±6°, 240 ms; Uhu: `uhu.map.ask_grown_up` (once per 10 s) | lock flashes once | `sfx.map.locked` | selection |
| Tap Uhu | flap + head tilt 300 ms; plays the last map instruction (= Repeat) | static, plays voice | `sfx.ui.tap` | light |
| Home ("go to Uhu") | smooth scroll to current stone, 500 ms easeInOutCubic; Uhu waves (wing tilt) | jump | `sfx.ui.tap` | light |
| Back from lesson, new stone unlocked | map opens at the just-played stone; its stars pop in one by one (120 ms apart); then Uhu hops along the path to the new current stone (arc hops, 280 ms each stone, max 3 hops visible, then glide), scroll follows | stars appear, Uhu fades out/in at new stone (200 ms), jump scroll | `sfx.map.hop` per hop | light on land |
| Chapter wakes up (first stone of a new chapter becomes available) | bushes slide/fade off (500 ms), emblem animal opens eyes and jumps once, 12 leaf/petal particles 800 ms | bushes fade 200 ms, animal static awake | `sfx.map.wake` | medium |

Nothing animates off-screen (lazy list: off-screen sections are disposed; tickers only for built items).
Every touch on the map (including empty meadow) gives at least a soft response: tapping empty meadow
spawns a tiny grass rustle at the point (3 blades, 200 ms; reduced motion: none) with no sound.

## 6. Voice on the map

All voice goes through `VoiceService` (contract in lesson.md §8).

| Situation | Line | Becomes "last instruction" for Repeat |
|---|---|---|
| Very first open ever (stored flag `mapGreeted`) | `uhu.map.greeting.first` 700 ms after the map is visible | yes |
| Later cold starts / returning from Playground | `uhu.map.greeting.back` | yes |
| Back from a lesson, next stone available | `uhu.map.next` after Uhu's hop finishes | yes |
| Back from a lesson that completed a chapter | `uhu.map.chapter_open` after the wake-up animation | yes, then `uhu.map.next` is the instruction |
| Everything completed (end of path) | `uhu.map.all_done` | yes |
| Idle 15 s with no touch after the last line ended | `uhu.map.idle` + current stone bounces bigger once (−16 pt) | no (re-plays guidance) |
| Second idle (another 30 s) | same `uhu.map.idle`; after that, silent. Uhu dozes (eyes half-closed) until any touch | no |
| Tap sleeping / premium | `uhu.map.locked` / `uhu.map.ask_grown_up` | no |

Repeat on the map always plays the current guidance (`greeting.*`, `next`, `all_done` → otherwise
`uhu.map.idle`). The greeting is not replayed automatically when the child merely scrolls.

## 7. States

| State | Behaviour |
|---|---|
| Loading (content + progress, async) | Meadow + Uhu on a stump in the centre appear immediately. If not ready in 300 ms, Uhu does a slow "thinking" sway (rotate ±3°, 1200 ms). Stones fade in (200 ms) when ready, scroll jumps to current. No spinner, no text |
| Empty (no chapters for this age mode) | Debug: assert. Release: same as Error |
| Error (content JSON invalid / DB failed) | Uhu centre with a leaf on his head, `uhu.common.oops`; one round **retry** button 96 / 72 pt (circular arrow icon) below him. Junior shows `contentLoadError` text under Uhu. Errors logged, never a stack trace |
| Success | normal map |
| All completed | top cap rainbow brightens; Uhu sits at the last stone; all stones replayable |

## 8. Debug entry (debug builds only)

Replaces the Stage 2 Playground button (board.md §8 — 96 pt bottom-centre button is retired because it
would cover the path). Shown only when `kShowPlayground` (= `kDebugMode`); compiled out of release.

- Fixed button at the right edge, 8 pt above the shelf, 32×48 pt (wider would touch stones and glades on
  320 pt phones), 70 % opacity, dashed 2 pt outline #3A2E2A (looks "unofficial" on purpose), icon `bug_report_rounded`. Semantics `debugMenu`.
- Opens a bottom sheet (developer-facing; text OK, still from ARB):
  - **Playground** → `/playground` (existing screen)
  - **Age mode**: segmented Toddler / Junior (`playgroundAgeToddler` / `playgroundAgeJunior`)
  - **Subtitles** (junior) on / off
  - **Simulate no voice** on / off (forces the D-017 visual-hint path to test lesson.md §8.4)
  - **Complete all lessons (3 stars)** and **Reset progress** (reset asks ✓ / ✕)
- The Playground and its button must not exist in release builds (QA checks a release build).

## 9. Performance

Target 60 fps on mid devices with ~13 chapters × up to 8 lessons (~100 stones).
- Lazy, reversed `ListView.builder`/slivers with one item per chapter section (glade + its stones);
  section heights are computed from data so scroll-to-current needs no layout of off-screen items.
- Each section: `RepaintBoundary`; background (meadow, path, trees, glade) in one painter with
  `shouldRepaint` false unless size/state changes. Stones, stars and Uhu are separate small widgets on top.
- No blur shadows, no `Opacity` / `saveLayer` animations on large areas; use transform animations.
- Only items in the viewport (+ cacheExtent 1 screen) are built; their tickers stop when disposed.
- Final art: background images per glade ≤ 1080 px wide, decoded at display size (`cacheWidth`).

## 10. Accessibility

- Semantics traversal follows the journey: chapter 1 glade → its stones → chapter 2 … (bottom to top).
- Glade: header semantics with the chapter title (toddler too — semantics is not visible text) + state.
- Stones: button with label from §11, e.g. "Lesson 3, 2 stars"; sleeping/premium stones are buttons too
  (they give voice feedback) with their state in the label.
- Uhu: button "Listen again" (same as Repeat). Decorative trees/path: excluded.
- Color independence: completed = paw print + stars; sleeping = moss + no outline + smaller; current =
  Uhu next to it + motion (or ring when reduced motion).
- Reduced motion: column "Reduced motion" in §5; dozing/blinking become static.

## 11. Keys

### ARB strings (English source — add az, ru)

| Key | English |
|---|---|
| `mapSemanticsLabel` | Forest map |
| `mapChapter` | Chapter {number}: {title} |
| `mapChapterSleeping` | Chapter {number}: {title}, still sleeping |
| `mapChapterPremium` | Chapter {number}: {title}, ask a grown-up to open it |
| `mapLessonAvailable` | Lesson {number}, ready to play |
| `mapLessonCurrent` | Lesson {number}, play now |
| `mapLessonCompleted` | Lesson {number}, {stars, plural, =1{1 star} other{{stars} stars}} |
| `mapLessonSleeping` | Lesson {number}, still sleeping |
| `mapLessonPremium` | Lesson {number}, ask a grown-up |
| `mapGoToUhu` | Back to Uhu |
| `contentLoadError` | The forest path got tangled. Let's try again! |
| `retryButtonLabel` | Try again |
| `debugMenu` | Developer menu |
| `debugSubtitles` | Subtitles |
| `debugNoVoice` | Simulate no voice |
| `debugCompleteAll` | Complete all lessons |
| `debugResetProgress` | Reset progress |

Chapter titles are content (`chapters.json`, az/ru/en), not ARB. Existing keys reused:
`homeButtonLabel`, `repeatButtonLabel`, `playgroundOpen`, `playgroundAgeToddler`, `playgroundAgeJunior`.
Note: `homeButtonLabel` stays "Home"; on the map its semantics hint is `mapGoToUhu`.

### Voice lines

| Key | English script |
|---|---|
| `uhu.map.greeting.first` | Hi! I'm Uhu the owl. Welcome to the forest! Tap the bouncing stone, and let's go! |
| `uhu.map.greeting.back` | Hooray, you're back! Tap the bouncing stone to play. |
| `uhu.map.next` | Look — a new stone is waiting for you! |
| `uhu.map.chapter_open` | Wow! A new glade just woke up! |
| `uhu.map.all_done` | You walked the whole forest path! Play any stone again whenever you like. |
| `uhu.map.idle` | Tap the bouncing stone to play with me! |
| `uhu.map.locked` | Shh, these friends are still sleeping. Let's play on the bouncing stone first! |
| `uhu.map.ask_grown_up` | This glade opens with a grown-up's help. You can ask a grown-up later! |
| `uhu.common.oops` | Oops! The path got tangled. Tap the round arrow and we'll try again. |

### Sound effects (`assets/audio/sfx/<id>.m4a`, same loudness rules as board.md §6)

| id | Character to synthesize |
|---|---|
| `sfx.ui.tap` | soft round "bup" (sine 500 Hz, 70 ms, quick decay) — generic button press |
| `sfx.map.sleeping` | leafy rustle (filtered noise 150 ms) + tiny low "snore" purr (90 Hz rumble 250 ms, very soft) |
| `sfx.map.locked` | gentle wooden "clack" (two soft knocks 500 Hz) — not a buzzer |
| `sfx.map.hop` | light "pip" upward (sine 600→900 Hz, 80 ms) |
| `sfx.map.wake` | morning chime: 4 rising bell notes + birds-like twitter (≤ 1000 ms) |

## 12. Acceptance checklist (QA)

- Toddler map shows only toddler chapters, no visible text; junior shows chapter signs.
- Opening the map scrolls (jump) so the current stone is centred between the top bar and the shelf; Home returns there.
- Stones ≥ 96 pt toddler / ≥ 72 pt junior; sleeping and premium taps play feedback, never navigate.
- With `kUnlockAll = true` no lock appears; with it false and no entitlement, premium glades show the
  small lock and `uhu.map.ask_grown_up` only.
- Returning from a lesson shows stars + Uhu hop + `uhu.map.next`; reduced motion has no hops/bounces.
- 100-stone fake content scrolls at 60 fps in profile mode on a mid device; no off-screen tickers.
- Debug button and Playground absent in a release build.
- All keys in §11 exist in az, ru, en.

## 13. Key mapping (voice lines)

Owner: localization-specialist. Final scripts live in `assets/content/voice_lines.json`.

| UX key (§11) | Use instead | Why |
|---|---|---|
| `uhu.map.locked` | `uhu.map.lesson.locked` | Same meaning (sleeping stone/glade); existing key kept, its text now uses the stone metaphor |

All other §11 keys were added as named. `greeting.first`, `all_done`, `ask_grown_up` and
`uhu.common.oops` were shortened to ≤ 10 words (toddlers hear the map). Lesson-screen errors without
a retry button use `uhu.common.oops_map` (see lesson.md §14).
