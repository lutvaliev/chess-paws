# UX spec — Rewards, album, wardrobe, daily quest (Stage 6)

Status: ready for implementation · Owner: ux-designer · Consumers: flutter-developer, learning-content-designer, localization-specialist, qa-engineer
Related: DECISIONS D-026 (binding), D-018, D-022, D-024, D-025 · PROJECT_BRIEF §2, §3.4, §3.5, §8 · board.md · map.md · lesson.md
Visual reference: the owner's Figma frames "Daily challenge", "Daily board", "Daily reward", "Animal sticker album", "Sticker detail", "Cosmetics & board themes".

## 1. Purpose and rules

The child learns, finds stickers, and dresses the Sun animals. Everything is earned by playing and
nothing is ever lost.

- No prices, no "only N left", no "come back tomorrow", no mention of missed days, anywhere.
- No padlocks here: the lock icon means premium (map.md §2.2). Not found yet = a silhouette.
- 3–5 mode shows no letters and **no digits**. Counters such as "4 of 12" are not shown in either mode.
- Data: `docs/content/REWARDS_SCHEMA.md` (wins on names and order); this spec owns behaviour. Below, "name",
  "fact" and "hint" mean a reward's `nameVoiceKey`, `factVoiceKey` (stickers only) and `hintVoiceKey`.

| Route | Screen | Home (top-left) leads to |
|---|---|---|
| `/album` | Album tab | map |
| `/album/wardrobe` | Wardrobe tab | map |
| `/album/sticker/:id` | Sticker detail | map (a separate button goes back to the album) |
| `/daily` | Quest introduction | map |
| `/daily/play` | Today's level, then its reward | map |

All screens use `BoardTopBar` (Home left, Repeat right), `ForestPalette.cream` as background and a
content column of at most 720 pt, centred. System back goes one level up and silences Uhu.

## 2. Entry points on the map

### 2.1 Layout

The buttons stand on their own **shelf** at the bottom of the screen: opaque `cream`, top corners radius 20,
a 1.5 pt `cardEdge` line along the top, down to the screen edge (the bottom safe area is part of it). The
map's viewport **ends at the top of the shelf** and starts below the top bar, so no button ever covers a
stone, its stars, Uhu, a glade or a sign, at any scroll position. Both modes use the same two rows:

```
[            Continue            ]   height 56 (6–10) / 64 (3–5), max width 360
[Album] [Daily]   ····   [Games] [Play]   64 pt circles; Play only in 6–10 mode
```

- The shelf is as low as the touch sizes allow: padding 8 above and below, row gap 8, side margin 16, gap
  between neighbours 12 (8 when less than 324 pt is available), flexible space in the middle.
- 3–5 mode: Continue is centred, without text.
- 560 pt or more available (tablets, landscape): one row, Continue in the middle.
- No lesson left to continue: the Continue row is left out. While the map loads its place stays empty.
- When the map opens, the current stone is centred in the viewport. At 320×568 the current stone, its stars
  and Uhu are fully visible. At scroll offset 0 the first glade and its sign are fully visible.
- The debug button (debug builds only) sits above the shelf at the right edge, 32×48 pt; see map.md §8.

### 2.2 Album button

Circle in `playGreen`. Glyph: an open book 40×32, cream pages (`bubble`), ink 2 pt outline, a small
paw (`neutralPaw`) on the left page and a star (`starFill`) on the right page.
**New mark:** while any sticker, costume or theme is unseen, a 24 pt yellow star with a 2 pt ink outline
sits on the top-right edge of the circle. It does not move, pulse or carry a number.

### 2.3 Daily quest button

| State | When | Look | Tap |
|---|---|---|---|
| **Available** | a level is chosen and not completed today | fill `gold`, 2 pt `goldEdge` border, the quest leaf (§7.3), 48 pt | `uiTap`, light haptic, `/daily` |
| **Done today** | completed today | fill `sage`, 2 pt `cardEdge` border, same leaf, 24 pt `playGreen` disc with a white check at bottom-right | the same; `/daily` opens in its "done" form |
| **Unavailable** | no eligible level, or the content failed to load | fill `sleepingStone`, no border, leaf as a silhouette #6F8468 with `ZzzPainter` at top-right | `mapSleeping`, selection haptic, `uhu.daily.sleeping`; stays on the map |
| Loading | first moments | empty space of the same size | — |

- When the map opens and the quest is available, the leaf sways once (±8°, 600 ms, 1 s after the
  buttons appear). It never repeats and Uhu does not advertise the quest. Reduced motion: no sway.
- The state is re-read when the map is shown and when the app resumes (the day may have changed).
- With `kUnlockAll = false` the button still never shows a lock: the quest is free (D-026).

## 3. Daily quest

### 3.1 Introduction (`/daily`)

| Zone | 3–5 | 6–10 |
|---|---|---|
| Uhu row | Uhu 96 | Uhu 72 + bubble with the spoken line |
| Art panel, fill #F6E5B7, radius 24, width − 32 (max 440), height 200 (tablet 280) | the level's `GamePicture` at 144, leaf 56 at bottom-right | the same |
| Heading, 26 pt w800 ink | — | the level's title (`uhu.daily.title`) |
| Copy, 17 pt w600 `inkSoft` | — | text of the level's own instruction line |
| Main button | Play circle 96, `playGreen`, white triangle, `IdleBounce` | button 56 high, max width 360, `playGreen`, "Let's go" |

- Voice on entry: `uhu.daily.welcome`. The button is available at once; tapping it stops the line.
- **Done form:** a check disc on the leaf, voice `uhu.daily.again`, heading `dailyDoneTitle`, and the
  main button has a replay arrow / "Play again". It is still a normal, full-colour button.
- Small phones: Uhu and the panel shrink first (panel not below 140); then the column scrolls. The main
  button is pinned at the bottom and is always visible.

### 3.2 The level (`/daily/play`)

The existing mini-game screen, unchanged (hints, soft retries, no time limit). Differences: Home goes
to the map, and the reward below is used. The quest belongs to the day it was opened, even if midnight
passes during play. Leaving early saves nothing and says nothing.

### 3.3 Reward

Top to bottom: `BoardTopBar` with `showHome: false` (so Repeat stays in its place), three stars,
Uhu 96, the reward area, buttons.

| Situation | Reward area | Title (6–10) | Voice, as one sequence |
|---|---|---|---|
| First win today, the `daily` rule grants a sticker | that exact sticker, 160 pt (tablet 220; 120 if the height is below 620) | the sticker's name | level outro → `uhu.rewards.new.sticker` → sticker name |
| First win today, no sticker at this count | the quest leaf alone, 96 pt, **without** a sticker frame | `dailyDoneTitle` | level outro (`uhu.daily.outro.*` already says the quest is done) |
| Replay the same day | no reward area, only stars | `minigameComplete` | level outro |

- If the same win also grants a costume or theme, they follow as 72 pt cards under the sticker (§6).
- Never show or say how many quests remain until the next sticker.
- Buttons: **Map** (house), **Replay**, **Album** (book glyph of §2.2). Album appears only when something
  new was earned and is then the main one: 96 / 72 pt, `playGreen`, gentle bounce. Otherwise Map is the
  main one. The others are 80 / 56 pt, cream. Row gap 16 (3 buttons = 288 pt, fits 320).
- The result is saved when the reward opens, before any animation.

### 3.4 Errors

Level missing or invalid: Uhu 128, `uhu.common.oops_map`, one Map button (as lesson.md §10).

## 4. Album

### 4.1 Layout

- **Top-bar centre: two tabs**, icon only, side by side with a gap of 8: Album (book) and Wardrobe
  (scarf on a hook). 64×64 in 3–5, 56×48 in 6–10. Chosen: fill `gold`, 2 pt `goldEdge`, plus a 24×4 ink bar
  under the icon (so color is not the only cue). Other: fill `sage`. A tab with unseen items shows the
  small new star. Changing tabs replaces the screen; it does not add a back step.
- **Uhu row:** Uhu 72 (3–5) / 56 (6–10). 6–10: title `albumTitle`, 24 pt w800, or the current hint in a
  bubble. 3–5: empty, or a pictogram bubble when no voice is available.
- **Grid**, vertical scroll, lazy, side margin 16:

| | Phone | ≥ 600 pt wide | Gap | Name under the sticker |
|---|---|---|---|---|
| 3–5 | 2 columns (≈ 163 pt at 375) | 4 | 16 | none |
| 6–10 | 3 columns (≈ 106 pt at 375, 88 at 320) | 5 | 12 | 14 pt w700, max 3 lines, centred |

- 6–10: the column counts are the most allowed. The real count is the largest at which no visible name breaks
  inside a word or needs a fourth line (measured in the real font and text size). With one column the art keeps
  its two-column size.
- Groups in a fixed order by art kind: `animal`, `chapter`, `minigame`, `opponent`, `leaf`; inside a
  group in data order. 6–10: a group heading, 18 pt w800. 3–5: a dotted trail line (6 pt dots,
  `pathScuff`, 14 pt apart) between groups. Empty groups are left out.
- The next row always peeks in: if the last visible row would end exactly at the edge, add 24 pt of top
  padding. A 24 pt cream fade at the bottom shows that there is more.
- Only stickers allowed by D-026 appear: earnable in this age mode today, or already earned.

### 4.2 Sticker states

| State | Look (§7.1) | Tap |
|---|---|---|
| **Earned** | full colour, white die-cut frame | opens the detail |
| **New** | earned + 3 pt `goldEdge` edge + new star at top-right | opens the detail |
| **Undiscovered** | silhouette on sage, dashed edge, no name (6–10: nothing under it) | stays here: tile tilts ±3° for 240 ms, `mapSleeping`, selection haptic, Uhu says the sticker's hint |

- The same undiscovered sticker can be tapped again and again; Uhu repeats the hint. Not a mistake.
- 6–10: the hint text is shown in Uhu's bubble until another tap, and Uhu's row stays in view (it does not
  scroll away). If no voice is available, 3–5 shows a pictogram bubble made from the rule: `completed` →
  the picture of that chapter, game or opponent + a play triangle; `stars` → star; `daily` → golden leaf.
- **Opening with new stickers:** the list starts scrolled so the first new one is fully visible (no
  animated scroll). Voice: `uhu.rewards.album.new`. Otherwise `uhu.rewards.album.welcome`.
- **When "new" ends:** leaving the album (to the map or the wardrobe) marks the stickers as seen. The
  marks stay stable during the visit. Opening a detail marks that one at once. Costumes and themes are
  marked the same way by the wardrobe. Showing a reward after a level does **not** mark it.

### 4.3 Sticker detail

| Zone | 3–5 | 6–10 |
|---|---|---|
| Sticker on a #E4EDD5 panel, radius 24 | 240 (tablet 320) | 200 (tablet 280) |
| Name 26 pt w800 · fact 17 pt w600 `inkSoft` · source 15 pt w600 `inkSoft` | — | shown, centred |
| Back to album | circle 96, `playGreen`, book glyph | button 56 high, book glyph + `albumBack` |

Voice: sticker name → fact. Repeat and a tap on the sticker say it again; the tap also makes the
sticker bounce (scale 1.0 → 1.06 → 1.0, 200 ms). The source line comes from the rule ("Found in: The
Beaver"). Opening a detail of an undiscovered sticker by a link returns to the album.

### 4.4 Other states

| State | Behaviour |
|---|---|
| Nothing earned yet | the full grid of silhouettes (never a blank page); voice `uhu.rewards.album.empty`; 6–10 shows the same text in the bubble |
| Loading | top bar + Uhu at once; after 300 ms Uhu "thinks". No spinner |
| Error (data or database) | Uhu 128, `uhu.common.oops_map`, Map button. Nothing is marked as seen |
| Everything found | the normal album, voice `uhu.rewards.album.welcome`. No "100 %" screen |

## 5. Wardrobe

### 5.1 Layout

1. Top bar with the two tabs (§4.1), then the **Uhu row in both modes**, like the album. 6–10: the title
   `wardrobeTitle` or the hint bubble. 3–5: Uhu 72 and, when a line cannot be heard, the pictogram bubble next
   to him; otherwise empty. The row always keeps its height (3–5: 80 pt), so nothing moves when the bubble
   appears, and the bubble never covers an animal, a control or a tile. The whole preview is in view at 320×568.
2. **Preview, pinned:** a 3×2 board in the chosen theme with a wooden-style frame and **all six Sun
   animals** in the chosen costume. Top row: lion, fox, pony; bottom row: elephant, beaver, bunny.
   It shows each costume on every animal, and the theme with both square colors. Square = 88 phone,
   76 if the height is below 620, 128 tablet. Not a playable board; a tap on an animal makes it hop.
3. **Scrolling tiles**, up to 3 columns on phones (≈ 106 pt, 88 at 320), 6 on tablets, gap 12; 6–10 use the
   measured column rule of §4.1:
   - Costumes: `none` first (built in, not in the data), then the costumes in data order.
   - Themes: in data order, `meadow` first.
   - 6–10: headings 18 pt w800 and names 14 pt w700, max 3 lines. 3–5: a dotted trail line between them.

| Tile | Art |
|---|---|
| Costume | the item alone, centred, 70 % of the tile (§7.4), on `bubble`, radius 20, 1.5 pt `cardEdge` |
| `none` | the child's own animal (stored `animal`, else bunny) without a costume |
| Theme | a 2×2 board in the theme's colors with its frame, and the undressed bunny on a dark square |

### 5.2 Behaviour

| State | Look | Tap |
|---|---|---|
| **Chosen** | fill `gold`, 3 pt `goldEdge`, 24 pt `playGreen` disc with a white check at bottom-right | says the name again; the animals hop. It does **not** take it off |
| **Owned** | as the table above | puts it on / uses the theme, **saved immediately**; there is no "Save" button |
| **New** | owned + new star at top-right | the same |
| **Not found yet** | silhouette, sage, dashed edge (§7.1) | nothing changes in the preview; tilt, `mapSleeping`, selection haptic, Uhu says how to earn it |

- Take off a costume = tap `none`. One clear tile instead of a toggle, so a double tap does nothing odd.
- One costume or none at a time; it is worn by all Sun pieces. Tapping another one replaces it.
- A not-found tile hides the art colors but not its existence. No try-on: that would be teasing.
- If saving fails, the choice goes back to the saved one and Uhu says `uhu.common.oops_map`.
- If only `none` and `meadow` are owned, the screen works normally; voice `uhu.rewards.wardrobe.empty`.

### 5.3 Where they are visible

- **Costume:** Sun pieces on every board (lessons, mini-games, daily, play), the promotion chooser and
  the child's animal on Continue. Not on Moon pieces, stickers, chapter emblems, lesson heroes, game
  pictures or opponent faces: those must stay recognisable.
- **Theme:** only inside `ChessBoard` and its frame, as a `ChessPawsColors` override around the board.
  App backgrounds, emblems and stickers keep the meadow colors.
- **Exception: lessons of chapter `board` always use `meadow`.** There Uhu says "dark like forest grass"
  and "light like sunshine", which would be wrong on snow.

## 6. Showing new rewards after a level

What is new = earned after saving the result minus earned before it. Replays therefore show nothing.
Rewards found by the v3 update are not shown here; they are only marked new in the album.

**Reward strip** (shared widget): up to 3 cards in one centred row, gap 8, in the order stickers,
costumes, themes.

| Place | Position | Card |
|---|---|---|
| Lesson `RewardView` | between Uhu and the buttons, with 12 pt around | 96 / 88 pt |
| `MinigameReward` | between the title/stars and the buttons | 96 / 88 pt |
| `GameEndOverlay` (6–10) | between the message and the buttons | 80 pt; the card already scrolls |

- **More than 3:** two cards, then a "pile": the third card with two empty frames behind it, shifted by
  5 and 10 pt. No number. Its label for screen readers gives the count. Everything is in the album.
- **Never blocks:** Map, Replay and Next appear exactly when they do today (300 ms after the last star)
  and work at once. The strip starts at the same moment. Leaving during it loses nothing.
- **No layout jump:** the place for the strip is reserved as soon as the result is saved, while stars
  are still flying. On a lesson screen Uhu shrinks first (not below 56). With nothing new, the screens are
  exactly as today.
- **Motion:** each card scales 0.4 → 1.08 → 1.0 in 350 ms, 250 ms apart, sound `lessonFound`, light haptic.
  On the first card 8 small leaves drift for 900 ms.
- A tap on a card says its name and it bounces; it does **not** leave the screen. A costume card shows
  the item alone, as on its tile; a theme card shows its 2×2 board.
- **Voice** is inserted into the sequence that plays already, before the final "what to tap" line:

| New | Lines |
|---|---|
| one sticker | `uhu.rewards.new.sticker` → its name |
| one costume | `uhu.rewards.new.costume` → its name |
| one theme | `uhu.rewards.new.theme` → its name |
| two or more | `uhu.rewards.new.many` only (no list of names) |

  Lesson: `uhu.common.lesson.stars` → outro → *new* → `choose` / `to_map`. Mini-game: outro → *new*.
  Won game: `uhu.board.game_end.win` → *new*. Repeat plays *new* again only on screens with no choice line.
- `MinigameReward` gets `BoardTopBar(showHome: false)` so Repeat exists there in its usual place.
- If evaluating rewards fails, show the normal reward screen without the strip. The stars are saved.

## 7. Drawing specs (placeholder art, D-012)

All art is `CustomPaint`, registered in `assets/manifest.yaml` (`sticker.<kind>.<id>`, `costume.<id>`,
`theme.<id>`) so that pictures can replace it without code. Ink = `ForestPalette.ink` #243E30.

### 7.1 Sticker frame (100×100 box)

| Part | Earned | Undiscovered |
|---|---|---|
| Shadow | frame shape, 2 down, black 12 %, no blur | none |
| Frame: rounded square 4–96, radius 20 | fill #FFFDF5, edge #D6DDBF, 1.5 | fill #E7EDD6, dashed edge #6F8468, 2, dash 6 / gap 4 |
| Field: rounded square 10–90, radius 15 | kind color, §7.2 | none |
| Subject: box 14–86 (72×72), clipped to the field | full colour | **subject only**, flat #6F8468 (`ColorFilter` `srcIn`), no scenery |

New star: centre (86, 14), radius 12, `starFill`, 2-unit ink outline, over the frame.
Silhouette #6F8468 on #E7EDD6 = **3.37:1** (≥ 3:1 for graphics). Costumes are the
silhouette of the item alone, so all five differ. Themes are not silhouetted: a theme not
found yet is the 2×2 board in #6F8468 / #E7EDD6 inside the dashed frame.

### 7.2 Art kinds

`art: {"kind": ..., "id": ...}`. Both fields are required; there are no others. An unknown kind or id is
an error in the content test. In release it draws a `neutralPaw` paw and never crashes.

| `kind` | Allowed `id` | Field | Subject | Scenery (earned only) |
|---|---|---|---|---|
| `animal` | `bunny` `beaver` `elephant` `fox` `pony` `lion` (`ForestAnimal` names) | #FFF1CC | the Sun piece, no costume, full 72 box | 2 `ForestSprite.flowers` at (20, 84) and (80, 84), 14 high |
| `chapter` | a chapter id from `chapters.json` (`board` `bunny` `beaver` …) | #DFE9B4 | `ChapterEmblem`, 64, centred at (50, 54) | `fir` at (22, 62), `broadleaf` at (80, 62), 34 high, behind |
| `minigame` | a game id from `minigames.json`: `collect_carrots` `hide_lion` `bunny_battle` `where_can_go` `count_threats` `mate_in_one` `mate_in_two` | #DCEAF2 | `GamePicture` without its own background tile, 72 | none |
| `opponent` | `hedgehog` `badger` `wolf` `bear` | #F3E2D5 | `OpponentFace`, 66, centred | none |
| `leaf` | `leaf_1` … `leaf_12` (names in `docs/content/REWARDS_SCHEMA.md`) | #FBE9C0 | §7.3 | none |

A new chapter, game or leaf sticker with an id above needs only data. An `animal` sticker shows the
animal alone; a `chapter` sticker shows it on its stone between trees, so the two differ.

Builder notes: `GamePicture` and `OpponentFace` live in features; move their painters to `core/widgets/`
(with a "no tile" option) so the album does not import another feature. Use string ids there.

### 7.3 Golden leaves (100×100 box)

Every leaf: fill, 3-unit ink outline with round joins around the union of its parts, then midrib and stem
#8A5A1E, 3 units wide, round caps. "Mirror" = the same on the other side of x = 50. Ovals are width × height.

| `id` | Plant | Fill | Shape |
|---|---|---|---|
| `leaf_1` | birch | #F7D04A | polygon (50,16) (62,28) (60,32) (72,44) (68,48) (74,60) (62,72) (50,76) + mirror; rib (50,26)→(50,86) |
| `leaf_2` | oak | #D99A2B | circles (x, y, r): (50,26,12) (50,50,18) (50,68,10) (64,38,11) (67,56,11) + mirror; rib (50,24)→(50,86) |
| `leaf_3` | maple | #E8873A | polygon (50,14) (56,30) (68,24) (66,40) (84,40) (74,54) (78,64) (58,64) (50,72) + mirror; rib (50,26)→(50,86) |
| `leaf_4` | clover | #C9BE45 | three hearts, each `M50 50 C34 42 32 24 42 22 C47 21 50 25 50 28 C50 25 53 21 58 22 C68 24 66 42 50 50Z`, rotated 0°, +120°, −120° about (50,50); stem (50,50)→(54,86) |
| `leaf_5` | willow | #E6CC55 | one slim leaf `M50 12 C63 34 62 62 50 80 C38 62 37 34 50 12Z`; rib (50,20)→(50,86); all rotated +20° about (50,50) |
| `leaf_6` | aspen | #F2B632 | circle r 27 at (50,44) with a 5-unit point up at (50,12); long stem (50,44)→(50,86) |
| `leaf_7` | rowan | #E0A030 | stalk (50,78)→(50,30); ovals 11×20 at (50,24), and (64,y) rotated +50° + mirror for y = 38, 52, 66; berries r 4.5 #D9533A at (43,82) (50,79) (57,82) |
| `leaf_8` | fern | #B9B84A | stalk (50,86)→(50,18); ovals 8×w rotated +65° + mirror, centres at (50 + w/2, y): (y, w) = (24,12) (34,18) (44,24) (54,28) (64,30) (74,26) |
| `leaf_9` | linden | #E3C04F | heart `M50 80 C30 68 18 52 22 38 C26 24 42 24 50 34 C58 24 74 24 78 38 C82 52 70 68 50 80Z`; stem (50,34)→(54,18), rib (50,34)→(50,70) |
| `leaf_10` | water lily | #A9C46A | ellipse 68×52 at (50,52) minus the wedge (50,52) (44,82) (60,82); 5 ribs from (50,52), 22 long, at −90°, ±40° and ±80° from up; a pink flower r 8 (`flowerPink`, centre `flowerCenter`) at (66,36) |
| `leaf_11` | chestnut | #D98A35 | five ovals fanning from (50,62), the near end at that point: 17×46 at 0°, 15×40 at ±38°, 12×30 at ±78°; stem (50,62)→(50,86) |
| `leaf_12` | ginkgo | #F5C93B | fan `M50 66 C40 60 24 54 16 40 C24 22 40 18 48 24 L50 34 L52 24 C60 18 76 22 84 40 C76 54 60 60 50 66Z`; stem (50,66)→(50,86), no midrib |

The shapes differ clearly, so the leaves do not rely on their shades.

**Quest leaf** (daily button, `/daily` and its reward): a separate drawing, never a sticker, so it does not
give away which one comes next. Fill #F2B632, `M50 16 C74 30 78 56 50 78 C22 56 26 30 50 16Z`, rib (50,28)→(50,86).

### 7.4 Costumes

**Hats are deliberately small**, like doll hats. They sit between, beside or in front of the ears; ears,
mane, crown, tail and trunk stay visible. Drawn in the hat's own units: origin = middle of the bottom
edge, y negative = up.

| Costume | Parts, back to front |
|---|---|
| `hat_straw` | dome: rounded rect x −8…8, y −13…−2, top radius 6, #F3D27A · band: x −8…8, y −6.5…−3.5, #C8413B · brim: ellipse 28×7 at (0,−2), #E8BE5A, drawn under the band |
| `hat_wizard` | cone: (−9,−3) (9,−3) (4,−21), tip rounded 1.5, #2F7F86 · brim: ellipse 26×6 at (0,−2), #256870 · star r 3.2 at (0.5,−9), #FFE066 (left out when the square is below 44 pt) |
| `hat_winter` | dome: x −10…10, y −14…−3, top radius 10, #3F8FC4 · one zigzag across it, y −9.4…−6.8, 1.4 wide, #FFFDF5 · cuff: x −11…11, y −5…0, radius 2.5, #FFE9B8 · pompom: circle r 3.5 at (0,−15), #FFE9B8 |
| `crown_flowers` | vine: arc through (−12,−1) (0,−4.5) (12,−1), 2.5 wide, #5E9C4A · 5 flowers r 3.6 at (−12,−1) (−6,−3.5) (0,−4.5) (6,−3.5) (12,−1), colors #FFB3C7 / #FFFDF5 / #FFE066 / #FFFDF5 / #FFB3C7, centres r 1.4 #F2A33A |
| `scarf_red` | no hat. Only the existing scarf band and its hanging tail become #C8413B, with cream #FFF3D6 stripes |

The wizard hat is teal, not violet: violet belongs to the Moon team. The winter hat is blue, not red
with white, so that it does not look like a Santa hat.

**The item alone** (wardrobe tile, reward card): the same parts, upright and centred, the longer side 70 %
of the tile, outline 4 units. `crown_flowers` is the whole ring with 8 flowers; `scarf_red` is the striped
scarf of the wardrobe glyph, without the rail and peg.

**Placement** (piece box 100×100; rotation clockwise; position is where the hat's origin goes):

| Animal | `hat_straw`, `hat_wizard`, `hat_winter` | `crown_flowers` |
|---|---|---|
| Lion | (67, 22), +24°, ×0.90 — on the mane, right of the royal crown | (50, 20), 0°, ×0.90 — at the foot of the royal crown |
| Fox | (50, 25), 0°, ×0.90; wizard ×0.80 — between the ears, both ear tips free | (50, 28), 0°, ×0.95 |
| Beaver | (50, 23), 0°, ×0.85 | (50, 25), 0°, ×0.85 |
| Elephant | (50, 18), 0°, ×0.75 | (50, 20), 0°, ×0.80 |
| Pony | (32, 21), −22°, ×0.75 — on the forehead, in front of the ear; mane free | (33, 22), −22°, ×0.75 |
| Bunny | (62, 40), +28°, ×0.65 — tilted over the foot of the right ear; both ear tops free | (50, 39), 0°, ×0.85 |

**Red scarf stripes** (vertical, inside the band, band top = the body's `top`, 10 high). L and R are the
body's `left` and `right` in `animal_shapes.dart`: stripes at x = L+3…L+6, L+9…L+12 and R−13…R−10. On the
tail: one 3-unit stripe across its middle and three 2-unit fringe lines at its end, inside the old tail shape.
The stripes are the cue for children who do not see the change from orange to red.
Builder note: `palette.scarf` also colors the beaver's tail, the pony's mane and (mixed) the lion's
mane. Only the band and its tail may change, so the shape needs a separate scarf color.

**Painting:** silhouette → details → eyes → costume → **team badge last**. Hat parts are stroked together
in `pieceOutline` at `1.2 × unit` (visible line 0.6 × unit, like the badge), then filled. The costume lifts,
hops and fades with its piece. No new outline around the animal itself.

**Checks (QA, test where possible):**
- No hat pixel within 14 units of `badgeCenter` or 4 units of an eye centre. The lowest hat point is
  y ≈ 47 (bunny); the highest badge point is y = 60 (beaver).
- No costume rises more than 1 unit above the box. The highest is the elephant's wizard hat (y ≈ 0).
- All 6 animals × 5 costumes at 40 pt, on both colors of all 3 themes, also in grayscale: each animal
  is named correctly. The most likely confusion is Fox with the wizard hat versus Lion; check it first.

### 7.5 Board themes

`meadow` is `ChessPawsColors.glade`. Other themes override only these tokens:

| Token | `meadow` | `winter` | `swamp` |
|---|---|---|---|
| `lightSquare` | #F3EBCB | #F5F9FC (snow) | #EAF0BE (pale reed) |
| `darkSquare` | #8DB46A | #90B6CC (ice blue) | #88B2A4 (marsh teal) |
| `coordinate` | #2F4A1F, see below | #1E3F57 | #1F3F38 |
| `moveDot` | #2F4A1F @ 65 % | #1E3F57 @ 65 % | #1F3F38 @ 65 % |
| `lastMove` | #FFD27A @ 40 % | #FFC45C @ 55 % | #FFC45C @ 55 % |
| `selectionBorder` | #E0A800 | #8A5A00 | #8A5A00 |
| `boardFrame` | #B07A4A | #6B7F95 | #5F6B3C |

Piece, badge, `hint`, `selection` and `checkHalo` colors are the same in every theme. No snowflakes,
reeds or textures on squares: they would compete with move dots and carrots.

**Contrast** (WCAG relative luminance; translucent colors blended over the square in sRGB):

| Pair | Rule | meadow | winter | swamp |
|---|---|---|---|---|
| light : dark square | ≥ 1.95 (board.md 1.98) | 1.98 | 2.03 | 1.98 |
| `pieceOutline` : light / dark | ≥ 5 (board.md) | 10.95 / 5.53 | 12.4 / 6.08 | 11.0 / 5.58 |
| `moonFur` : light / dark | ≥ 2.7 | 5.41 / 2.73 | 6.11 / 3.00 | 5.45 / 2.76 |
| `sunFur` : light / dark | ≥ 1.25, the outline carries it | 1.28 / 1.54 | 1.45 / 1.40 | 1.29 / 1.53 |
| `sunFur` : `moonFur` | ≥ 4 (board.md 4.2) | 4.21 | 4.21 | 4.21 |
| `coordinate` : light / dark | ≥ 4.5 (AA) | 8.28 / **4.18** | 10.4 / 5.12 | 9.70 / 4.90 |
| move dot : light / dark | ≥ 2.4 | 3.45 / 2.41 | 3.89 / 2.71 | 3.77 / 2.67 |
| move dot on dark : its light rim | ≥ 3 | 4.78 | 5.52 | 5.29 |
| last move : dark | ≥ 1.15, plus warm hue | 1.22 | 1.16 | 1.23 |
| `selectionBorder` : light / dark | ≥ 2.5 in new themes | 1.80 / 1.10 | 5.60 / 2.75 | 5.00 / 2.53 |
| `boardFrame` : cream page | ≥ 3 | 3.55 | 3.99 | 5.56 |

- **Found while checking:** board.md §3.1 gives 4.66:1 for meadow coordinates on dark squares. The real
  value for #2F4A1F is 4.18:1, below AA. Recommended fix: `coordinate` #29431A (9.19 / 4.64); keep `moveDot`.
  It changes the board goldens that show coordinates. Until then the theme test must not claim 4.5 for meadow.
- `checkHalo` and the glow have little luminance contrast in every theme (halo : dark = 1.02 meadow,
  1.07 winter). As in board.md, they are recognised by shape and motion: double ring, hop, sparkles, border.

## 8. Sound, haptics, motion

No new sound files.

| Event | Animation | Reduced motion | Sound | Haptic |
|---|---|---|---|---|
| Any button, tab, earned sticker | press 0.96, 100 ms | highlight only | `uiTap` | light |
| Undiscovered sticker, not-found tile, sleeping quest | tilt ±3°, 240 ms | edge turns solid for 300 ms | `mapSleeping` | selection |
| Put on a costume | crossfade 150 ms, then the six animals hop 6 % one after another (40 ms apart) | crossfade 150 ms | `lessonFound` | light |
| Choose `none` | crossfade 150 ms | the same | `returnHome` | light |
| Choose a theme | board colors blend, 250 ms | 150 ms | `lessonFound` | light |
| Tap the chosen tile | animals hop once | check disc flashes once | `select` | selection |
| Tap an animal in the preview | it hops 8 %, 200 ms | outline flashes | `select` | selection |
| Reward card appears | §6 | fades in 200 ms, 250 ms apart, no leaves | `lessonFound` per card | light |
| Daily sticker appears | scale 0.4 → 1.08 → 1.0, 450 ms, 8 leaves | fade 250 ms | `promote` | medium |
| Open a sticker detail | sticker grows from its tile, 250 ms | fade 150 ms | `uiTap` | light |

Sounds follow voice ducking (lesson.md §8.3). Stickers never shimmer or loop. `IdleBounce` is used only on
the one main button of `/daily` and of the daily reward, and stands still with reduced motion.

## 9. Voice lines

The localization-specialist writes az / ru / en into `voice_lines.json`. Lines heard by 3–5 have at most
**10 words in every language**. Names, hints and facts of individual rewards are content and come with
`rewards.json`; a hint says what to do ("Play the Beaver's lessons, and he will come!"), never what is missed.

| Key | Trigger | English draft | Repeat target |
|---|---|---|---|
| `uhu.daily.welcome` | `/daily` opens, not done today | Here is today's little quest! Shall we play? | yes |
| `uhu.daily.again` | `/daily` opens, done today | You did today's quest! Want to play it again? | yes |
| `uhu.daily.sleeping` | tap on the unavailable quest button | This quest is still sleeping. Play the bouncing stone first! | no |
| `uhu.rewards.album.welcome` | album opens, nothing new | This is your album! Tap a sticker. | yes |
| `uhu.rewards.album.new` | album opens, new stickers | Look, new stickers! Tap one! | yes |
| `uhu.rewards.album.empty` | album opens, nothing earned | Your album is ready! Play, and stickers will come. | yes |
| `uhu.rewards.wardrobe.welcome` | wardrobe opens | Let's dress up the animals! Tap what you like. | yes |
| `uhu.rewards.wardrobe.empty` | wardrobe opens, only `none` and `meadow` owned | Play with me, and we will find new clothes! | yes |
| `uhu.rewards.wardrobe.none` | tap `none` | No costume. Lovely too! | no |
| `uhu.rewards.new.sticker` | one new sticker | A new sticker for your album! | §6 |
| `uhu.rewards.new.costume` | one new costume | New clothes for your animals! | §6 |
| `uhu.rewards.new.theme` | one new theme | A new board for you! | §6 |
| `uhu.rewards.new.many` | two or more at once | Wow, so many new surprises! They are in your album. | §6 |

- Both age modes have quests without prerequisites (`daily.json`), so in practice "sleeping" appears only
  when the content cannot be loaded. If no stone is bouncing (all lessons done), the button only rustles.
- Names and hints tapped by the child are `feedback`; the sequences of §6 keep their current kind.
- Idle: no prompts on the album or wardrobe. `/daily` repeats the welcome once after 15 s while the
  quest is not done, then stays silent; a finished quest is never advertised again. If a new day begins while
  `/daily` is open, the child is welcomed to the new quest.
- No voice available (D-008): lesson.md §8.4 applies. 6–10 reads the text in the bubble. 3–5 sees a
  pictogram: leaf + play triangle (`daily`), book (`album`), scarf + finger (`wardrobe`), the rule picture (hints).

## 10. Accessibility

- Visible text exists only in 6–10 mode: ink on cream 11.3:1, ink on sage 9.7:1, `inkSoft` on cream 6.4:1,
  ink on gold 8.4:1. All pass AA.
- Text scaling up to 1.5×. Names under stickers and tiles wrap to 2 lines and the row grows; they never
  shrink. Above 1.3× the junior album uses one column less. Buttons grow in height, texts are not cut.
- Order on the map: Home, grown-ups, Repeat, the trail, Continue, Album, Daily, Games, Play.
- Group headings are semantic headers in both modes (in 3–5 they are spoken only by the screen reader).
- Costume tiles and theme tiles are two single-choice groups (`inMutuallyExclusiveGroup`, `checked`). The
  preview is one image with a live label, e.g. "Animals wearing: straw hat, winter board".
- New rewards are announced politely once, after the stars. Cards are buttons with the reward's name.
- Nothing needs a drag, a long press or a precise gesture. Nothing disappears after a time.

### ARB strings (English source; add az, ru)

| Key | English | Visible |
|---|---|---|
| `mapAlbum` | Sticker album | — |
| `mapAlbumNew` | Sticker album, something new inside | — |
| `mapDaily` | Today's quest | — |
| `mapDailyDone` | Today's quest, done | — |
| `mapDailySleeping` | Today's quest, still sleeping | — |
| `dailyDoneTitle` | Today's quest is done! | 6–10 |
| `dailyStart` | Let's go | 6–10 |
| `dailyAgain` | Play again | 6–10 |
| `albumTitle` | My album | 6–10 |
| `albumTab` / `wardrobeTab` | Album / Dress up | — |
| `albumGroupAnimals` / `…Chapters` / `…Games` / `…Rivals` / `…Leaves` | Animals / Forest trail / Games / Forest rivals / Golden leaves | 6–10 |
| `albumSticker` | {name} | — |
| `albumStickerNew` | {name}, new | — |
| `albumStickerHidden` | Not found yet. {hint} | — |
| `albumFoundIn` | Found in: {place} | 6–10 |
| `albumFoundDaily` / `albumFoundStars` | Found in the daily quest / Found by collecting stars | 6–10 |
| `albumBack` | Back to the album | 6–10 |
| `wardrobeTitle` | Dress up the forest | 6–10 |
| `wardrobeCostumes` / `wardrobeThemes` | Costumes / Boards | 6–10 |
| `wardrobeNone` | No costume | 6–10 |
| `wardrobeItemNew` | {name}, new (owned, not seen yet, not worn) | — |
| `wardrobeItemHidden` | {name}, not found yet. {hint} | — |
| `wardrobePreview` | Animals wearing: {costume}. Board: {theme} | — |
| `rewardNew` | New: {name} | — |
| `rewardPile` | {count, plural, =1{1 more surprise in the album} other{{count} more surprises in the album}} | — |

Reused: `homeButtonLabel`, `repeatButtonLabel`, `lessonBackToMap`, `lessonReplay`, `minigameComplete`.

## 11. Acceptance checklist (QA)

- Map at 320×568, 360×640, 375×667, 430×932, 820×1180 in both modes: no overlap between buttons; at scroll
  offset 0 the first stone, its stars and Uhu are fully visible; Games and Play are where they were.
- 3–5 mode: no letter or digit on any screen of this spec; every target ≥ 64 pt. 6–10: ≥ 48 pt.
- Daily: available → done; the replay the same day gives no new card; next day available again; clock moved
  back removes nothing; no text or voice about missed days or tomorrow.
- A first win that meets a `daily` rule shows exactly that sticker; a win that does not shows the plain leaf.
- Lesson + chapter sticker + costume + theme at once: 3 cards; with 4 or more, 2 cards and a pile. Buttons
  respond during the animation, and nothing is lost when leaving early.
- Map, Replay and Next appear at the same time with and without new rewards.
- "New" marks stay during one album visit and are gone at the next; also after a restart.
- Wardrobe: the choice survives an app kill right after the tap; Moon pieces never wear anything; chapter
  `board` lessons stay in meadow colors in every theme.
- Costume and contrast checks of §7.4 and §7.5 pass; the art test covers every `kind` / `id` in `rewards.json`.
- Reduced motion, text at 1.5×, VoiceOver and "Simulate no voice" on every screen.
