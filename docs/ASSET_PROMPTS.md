# Asset prompts — every picture, sound and voice Chess Paws needs

Status: Stage 10 deliverable (PROJECT_BRIEF §6) · Owner: ux-designer · Consumers: artist / image generator,
sound designer, voice casting, flutter-developer (manifest swap)
Related: `assets/manifest.yaml` · `docs/ux/board.md` §3 · `docs/ux/map.md` §4 · `docs/ux/rewards.md` §7 ·
`docs/ux/lesson.md` §12 · `docs/ux/parent_zone.md` §9 · DECISIONS D-008, D-012, D-017, D-025, D-026, D-027

## 0. How to use this file

1. Pick an asset below. Paste **§1 style prefix** + the asset's prompt into the image generator
   (or hand both to an illustrator). Sound and voice have their own briefs (§5, §6).
2. Clean the result: transparent background, one closed outline, colors snapped to the hex values
   of §1.2, exported at the size of §1.3.
3. Put the file under `assets/` and update its manifest entry: set `kind` (`image`, `rive`,
   `lottie` or `audio`), `path` (relative to `assets/`) and `status: final`. No code change is needed
   for keys already in the manifest.
4. Run `dart run tools/check_assets.dart`. It fails if a manifest file is missing or content uses a key
   the manifest lacks, warns about unused files, and prints placeholders left per kind.
5. Golden tests that show the replaced art will change: run `flutter test --update-goldens` on the usual
   build machine and review the images.

### Tags

| Tag | Meaning |
|---|---|
| **MVP-F** | Needed for the **free tier** at launch: chapters 1–3 (`board`, `bunny`, `beaver`), mini-games `collect_carrots` and `hide_lion`, the AI opponent of level 1 (Hedgehog, a full 8×8 game), the daily quest, album, wardrobe, bedtime. Replace these first. |
| **MVP** | Needed at launch because the content already ships (chapters 4–13, the other five mini-games and three opponents; everything is visible while `kUnlockAll` is true). The painted placeholder may ship for a while if needed. |
| **Later** | Polish after launch, or a feature that does not exist yet (music, opponent voices, Rive animation). |
| **new key** | Not in `assets/manifest.yaml` yet; the proposed key is given. The builder adds it (and the code that reads it) when the art arrives. |

---

## 1. Visual style

### 1.1 Image style prefix (paste before every image prompt)

```
Children's picture-book style, soft 2D cartoon for ages 3–10. Rounded chubby shapes, no sharp
corners, simple readable silhouette. Thick, even, dark brown outline (#3A2E2A) around the whole
silhouette, thinner inner lines. Pastel-bright, warm palette, flat fills with at most one soft
shading tone, no gradients on characters, no texture noise. Big friendly round eyes (dark dots with
one white glint), gentle smile, no eyebrows, no visible teeth (except the beaver's two front teeth),
no claws. Nothing scary, sad or aggressive — even rivals look kind and a little sleepy-cute.
Straight-on front view at eye level, full body, standing, centred, no perspective, no cast shadow
except a soft flat oval under the feet. Transparent background, no frame, no text, no letters,
no numbers, no logos. Clean vector-like edges suitable for PNG export and SVG tracing.
```

Add for every **chess animal** (pieces, emblems, animal stickers):

```
Chess animal mascot: the body is a small rounded bean shape, a short knitted scarf wraps the neck
with one short tail hanging to the right, and a round badge sits on the front of the scarf.
The animal fits a square tile: feet at 94 % of the height, head top no higher than 6 % from the top.
```

Negative prompt (generators that take one): `realistic, 3D render, photo, fur texture, gradient
background, scenery, text, watermark, sharp teeth, claws, angry, crying, blood, weapon, dark night,
horror, creepy, glowing eyes, extra limbs`.

### 1.2 Palette (from `lib/core/theme/chess_paws_colors.dart` and `forest_palette.dart`)

Teams differ by **lightness + hue + badge shape** (board.md §3.1). Sun pieces are clearly light, Moon pieces
clearly dark, so they read in grayscale and for color-blind children. Keep these values exactly.

| Token | Sun team | Moon team |
|---|---|---|
| Fur (body, head) | `sunFur` #FFC861 warm golden | `moonFur` #5B4BC4 blue-violet |
| Muzzle, belly, tail tip | `sunMuzzle` #FFF3D6 cream | `moonMuzzle` #CFC8FF pale lilac |
| Scarf | `sunScarf` #E07A1F orange | `moonScarf` #2E2670 deep indigo |
| Badge on scarf | `sunBadge` #FFE066 **sun disc with 8 short rays**, outlined | `moonBadge` #F4EFD8 **crescent opening to the right**, outlined |
| UI team color (buttons, turn pills, not fur) | `sunTeam` #F2A33A | `moonTeam` #6B5BD6 |
| Outline, eyes (all pieces) | `pieceOutline` #3A2E2A | same |
| Lion's small 3-point crown | #FFE066 for **both** teams | same |

World and UI colors: meadow #C9DC9C (light #DFE9B4, shade #B0CB85), sunlight #FFF5C5, trail #F9E9BC → #E8C48A,
brook #83B4A5 / #ADD2BB, tree trunk #8A5A35, leaves #5E9C4A / #7DB55B, flowers #FFB3C7 / #FFE066 / #CFC8FF with
centre #F2A33A, stone #F3EBCB with outline #6B5A48, star #FFE066 with #B07A1A outline, board squares #F3EBCB /
#8DB46A in a #B07A4A wooden frame, UI ink #243E30, cream page #FFFBF2, sage #E7EDD6, gold #F7D88D, play button
green #31583F. Violet belongs only to the Moon team; red appears only in the red scarf costume, berries and
the delete button.

### 1.3 Formats and pixel sizes

The app is portrait only, phones and tablets. Sizes cover the largest on-screen size at @3x (phones) and @2x
(tablets). Deliver a 2× larger master (SVG or layered PSD/Figma) for every character.

| Asset type | Runtime file | Canvas (px) | Why that size |
|---|---|---|---|
| Chess piece (one pose) | PNG 32-bit + SVG master | 512 × 512, one square | square ≤ 112 pt, ×1.3 while dragged, @3x ≈ 437 px |
| Uhu (one pose) | PNG + SVG master | 512 × 512 | ≤ 160 pt @3x = 480 px |
| Chapter emblem | PNG / SVG | 512 × 512 | 128 pt @3x = 384 px |
| Sticker subject | PNG / SVG | 768 × 768 | sticker detail 320 pt on tablets @2x = 640 px |
| Opponent portrait | PNG / SVG | 512 × 512 | portrait cards and 66 % of a sticker |
| Mini-game picture | PNG / SVG | 512 × 512 | game cards and 72 % of a sticker |
| Costume (item alone) | SVG preferred, PNG 256 × 256 | 256 × 256 | tile ≈ 106 pt × 70 %; worn version is drawn in code |
| Board decoration, reward glyph, leaf | SVG preferred, PNG 256 × 256 | 256 × 256 | ≤ 1 square / 96 pt button |
| Map glade section | PNG (opaque) or WebP | 1080 × 480 | map.md §9: ≤ 1080 px wide; section 240–260 pt |
| Map sprites (trees, stump, bridge) | PNG / SVG | 512 tall | placed by code from a fixed seed |
| Bedtime backdrop | PNG (opaque) | 1440 × 2560, safe centre 1080 × 1500 | full screen phones and tablets |
| Rive characters (Later) | `.riv` | artboard 512 × 512 | same box as the PNG it replaces |

Pieces must keep the **anchor geometry** of the placeholders in `lib/core/board/painters/animal_shapes.dart`
(100-unit box): eye centres, badge centre, ear/mane positions and the feet line. Costumes are drawn in code at
fixed spots of that box (rewards.md §7.4), so a drifted head would put the hat in the air. See open question Q1.

---

## 2. Characters

### 2.1 Chess animals — 12 pieces (manifest `piece.<team>.<animal>`)

Mapping (brief §1, board.md §3.2): King = **Lion**, Queen = **Fox**, Rook = **Beaver**, Bishop = **Little
elephant**, Knight = **Pony**, Pawn = **Bunny**. Each animal has one silhouette feature outside the head that
must read at 40 pt even as a black blob. Relative heights in the box: Lion 92, Fox 88, Pony 86, Elephant 82,
Beaver 78, Bunny 74.

| Animal | Silhouette feature (must survive) | Prompt (after the style prefix) |
|---|---|---|
| Lion (king) | ring of 10 round mane bumps around the head | `A small proud but gentle lion cub, the tallest of the set. A fluffy mane made of ten round scallops ringing the face, a tiny three-point gold crown on top, small round nose, calm happy smile.` |
| Fox (queen) | two tall pointed ears + bushy tail curling up the right side | `A quick, clever little fox. Two tall pointed triangle ears, a teardrop-shaped face narrowing to a small snout, cream cheek patches, a big bushy tail curling up along its right side with a pale tip. Playful wink-free smile.` |
| Beaver (rook) | boxy body + flat paddle tail sticking out left at the bottom | `A sturdy friendly beaver builder with a boxy rounded-rectangle body, two small round ears, two white front teeth under the nose, a wide flat paddle tail sticking out to the left at the bottom.` |
| Little elephant (bishop) | two big round ears, widest head | `A baby elephant with two big round ears on both sides of the head, a thick short trunk curving down and out to the right with a curled tip, tiny eyes full of kindness.` |
| Pony (knight) | horse head in profile facing **left**, like a chess knight | `A cute pony shown with its head in side profile facing left like a chess knight, a long soft snout, one upright ear, one visible eye, four rounded mane tufts along the back of the neck.` |
| Bunny (pawn) | two long upright rounded ears, slightly splayed | `The smallest piece: a little bunny with a small round head and two long upright rounded ears slightly apart, a round cotton tail at the left of the body.` |

Then add the team line:

- **Sun:** `Golden fur #FFC861, cream muzzle and belly #FFF3D6, orange scarf #E07A1F, a bright yellow sun badge #FFE066 with eight short rays on the scarf front.`
- **Moon:** `Blue-violet fur #5B4BC4, pale lilac muzzle and belly #CFC8FF, deep indigo scarf #2E2670, an ivory crescent-moon badge #F4EFD8 opening to the right on the scarf front. Friendly and bright-eyed, not spooky.`

Production tip: generate or draw the **Sun** set first, then make the Moon set by recoloring the same vectors.
This guarantees identical silhouettes, which children use to name the animal.

**Poses.** The board animates pieces with transforms (lift, slide, squash, wiggle, pop, spin), so a single idle
picture per piece covers every board state today (board.md §6). Extra poses:

| Pose | Used in | Keys | Tag |
|---|---|---|---|
| Idle (eyes open, calm smile) | every board, promotion chooser, Continue button, wardrobe preview | `piece.sun.*`, `piece.moon.*` (12, in manifest) | **MVP-F** |
| Asleep (eyes are closed arcs bending down, same body) — Sun only | bedtime scene (parent_zone.md §9.1), sleeping glade emblem (map.md §2.2) | **new key** `piece.sun.<animal>.asleep` (6) | **MVP-F** |
| Happy (eyes as smiling arcs, small bounce pose) | Rive "joy" state; win, promotion end | Rive state, see §2.6 | Later |
| Surprised (Lion only: round "oh" mouth, small hop) | check (board.md §5.4) | Rive state | Later |
| Bow (Lion only) | the other team's Lion at game end (board.md §8) | Rive state | Later |
| Resting (captured: yawns and curls up, "hops off to rest", never hurt) | capture animation | Rive state | Later |

Asleep prompt: `Same character, same pose and colors, eyes closed as gentle downward arcs, peaceful smile, slow-breathing calm. No nightcap, no pillow, no "Zzz" letters.` (The "z" strokes are drawn by code.)

### 2.1a Real chess pieces (manifest `piece.sun.king` … `piece.moon.pawn`, 12) — MVP

For the chapter `classic` and the switch in games (D-036); today painted by `classic_shapes.dart`, which is fine for
launch. King, queen, rook, bishop, knight, pawn in the usual Staunton shapes: no faces, no costumes. Prompt:
`A classic Staunton chess <piece>, front view (the knight in profile facing left), simple rounded flat shapes, thick outline #3A2E2A, wide round base.`
Sun: ivory white #FFFAEC with the gold sun badge low on the body. Moon: near-black violet #3B3354 with lighter rings
#A79CD6 and the crescent badge.

### 2.2 Uhu the owl — guide (**new keys**, today painted by `UhuPainter` in `lib/core/widgets/forest/uhu_art.dart`)

```
Uhu, a small round baby owl, the friendly guide of a magic forest. Caramel-brown body #C9844D, darker
russet wings and ear tufts #9B542F, a big cream heart-shaped face disc #FFF7D7, a peachy belly #EDB878
with three tiny feather scallops, huge round dark eyes with white glints, a small rounded orange beak,
short stubby wings, tiny orange feet. Wise but silly-sweet, looks about five years old. No glasses,
no hat, no book. Same size and proportions in every pose.
```

States used by `UhuView` (lesson.md §3.2, map.md §5–§7, parent_zone.md §9, rewards.md):

| Pose | Where | Proposed key | Tag | Pose prompt |
|---|---|---|---|---|
| Idle | map stump, every screen's Uhu row | `character.uhu.idle` | **MVP-F** | `standing, wings folded, eyes open, gentle smile` |
| Talking | while any voice line plays (code adds bob + sound arcs) | `character.uhu.talk` | **MVP-F** | `beak open in a happy "oh", one wing slightly raised as if explaining` |
| Pointing | voice not audible: Uhu points at the thing to tap (D-008 visual hint) | `character.uhu.point` | **MVP-F** | `one wing stretched out to the right, pointing, eyes looking the same way` (mirror in code for left) |
| Thinking | loading > 300 ms, "Uhu thinks…" hint in play vs AI | `character.uhu.think` | **MVP-F** | `wing tip on chin, eyes looking up, head tilted` |
| Dozing | after idle help ends, bedtime after the line | `character.uhu.doze` | **MVP-F** | `eyes half-closed, relaxed, slight smile` |
| Asleep | bedtime screen on a branch | `character.uhu.asleep` | **MVP-F** | `eyes fully closed as soft arcs, head slightly tucked, sitting on nothing (branch drawn separately)` |
| Cheering | lesson / mini-game complete, game won, chapter wakes up | `character.uhu.cheer` | **MVP-F** | `both wings up in joy, eyes as happy arcs, small hop` |
| Waving | Home on the map ("go to Uhu"), greeting | `character.uhu.wave` | MVP | `one wing raised, waving hello` |
| Oops | error states (map.md §7: leaf on his head) | `character.uhu.oops` | MVP | `sheepish smile, a small green leaf resting on his head, shrugging wings — funny, not sad` |
| Stump | map seat | `map.stump` | **MVP-F** | `a short tree stump, bark #8A5A35, cut top #C9A86A with one ring line` (no owl) |

Rive (Later, preferred per brief §6): one file `character.uhu` (kind `rive`) with a state machine: `idle`
(blink every 4–6 s), `talk` (boolean, beak loop), `point` (number: direction), `think` (sway ±3°), `doze`,
`asleep` (breathing), `cheer`, `wave`, `flap` (tap reaction), `hop` (map path hops). Every state needs a
reduced-motion variant that is a still frame.

### 2.3 Forest rivals — AI opponents (manifest `opponent.<id>`, portrait)

Even rivals smile (`OpponentFace`: "even the Wolf smiles"). Head-and-shoulders portrait, centred, facing the viewer.

| Key | Level | Character | Prompt | Tag |
|---|---|---|---|---|
| `opponent.hedgehog` | 1 | "still learning" | `A tiny shy hedgehog with soft rounded spikes in warm brown #8B6B52 (round bumps, not needles), cream face #F6E6CB, button nose, rosy cheeks, curious smile.` | **MVP-F** |
| `opponent.badger` | 2 | "likes to think" | `A calm thoughtful badger, grey #6E6A70 head with two broad white stripes #FBF7EE from the nose over the head, small round ears, half-smile, one paw near the chin.` | MVP |
| `opponent.wolf` | 3 | "clever" | `A friendly young wolf with soft grey fur #9AA5B1, pale muzzle #EFF2F5, round-tipped ears, a big open happy smile with no teeth showing, sparkling clever eyes. Puppy-like, not a predator.` | MVP |
| `opponent.bear` | 4 | "forest champion" | `A big cuddly brown bear #A9744A with a light muzzle, small round ears, a tiny gold leaf medal on a ribbon, warm proud smile. Teddy-bear feel.` | MVP |

Later (new keys): `opponent.<id>.think` (paw on chin while the AI moves) and `opponent.<id>.happy` (end of game,
both sides are celebrated) — or Rive states `idle`, `think`, `happy`, `bow`.

---

## 3. World: map, glades, bedtime, app icon

### 3.1 Forest map (**new keys**; today `ForestSprite` / map painters, D-025)

The map is a vertical scroll of chapter sections built by code (map.md §2–§4); art replaces pieces, not the whole
map. Every section must start and end in meadow #C9DC9C so sections join invisibly.

| Proposed key | What | Prompt | Tag |
|---|---|---|---|
| `map.background` | tileable meadow strip, 1080 × 480, top and bottom edges exactly #C9DC9C | `Top-down soft meadow, light green with gentle lighter sunny patches #DFE9B4 and shady patches #B0CB85, pale wavy contour lines, no objects, seamless vertically.` | MVP |
| `map.glade.<chapterId>` (14: `board` `bunny` `beaver` `elephant` `fox` `pony` `lion` `values` `check` `checkmate` `special` `draw` `start` `classic`) | the chapter's clearing, 1080 × 480, centre kept empty for the emblem (128 pt) | `An oval sunny forest clearing seen from above at a gentle angle, warm sunlight pool #FFF5C5 fading out to meadow at all edges, a few flowers at the rim, nothing in the middle.` + chapter flavour below | glades `board`, `bunny`, `beaver` **MVP-F**; others MVP |
| `map.tree.broadleaf`, `map.tree.fir`, `map.tree.shrub`, `map.tree.flowers`, `map.tree.grass` | single sprites, base at the bottom | `A round fluffy broadleaf tree / a soft rounded fir / a round bush / a cluster of pink, yellow and lilac flowers / a tuft of grass, front view, trunk #8A5A35, leaves #5E9C4A and #7DB55B.` | MVP |
| `map.bridge` | small plank bridge over the brook | `A tiny wooden plank bridge, five rounded planks, seen from above at a slight angle.` | MVP |
| `map.stone`, `map.stone.sleeping` | lesson stepping stone, 96 pt | `A round flat stepping stone #F3EBCB, outline #6B5A48, soft top highlight.` / `the same stone smaller, muted #B9C2A8, a cushion of moss #8DB46A on top, no outline.` | MVP (the painted one is fine for launch) |
| `map.bushes.sleeping` | three round bushes covering a sleeping glade | `Three plump round bushes overlapping in a row, soft green, sleepy and cosy.` | MVP |
| `map.top_cap` | end of the trail | `Misty pastel treetops far away under a soft five-band pastel rainbow arc, the sandy trail ending behind bushes.` | Later |

Chapter flavour for `map.glade.<chapterId>` (one short phrase, keep the centre empty): `board` — a checkered
picnic blanket at the rim; `bunny` — carrot patch; `beaver` — little log pile by the brook; `elephant` — a puddle
with water drops; `fox` — tall grass with orange flowers; `pony` — a tiny wooden fence to jump; `lion` — a sunny
flat rock; `values` — a basket of carrots; `check` — a round wooden shield leaning on a tree; `checkmate` — a
flower crown on a stump; `special` — a small log cabin; `draw` — two paw prints side by side, one gold, one
violet; `start` — a long wooden bench with twelve little cushions; `classic` — an open
wooden chess box.

### 3.2 Chapter emblems (manifest `chapter.<id>`, 14)

Shown on the glade (128 / 112 pt), as the lesson hero and inside the chapter sticker. Animal chapters reuse the
**Sun** idle piece standing on a light stone disc, so the emblem art is the disc + scene, and topic chapters need
a symbol (`chapterSymbol` in `chapter_emblem.dart`). Each needs an asleep look for sleeping glades (the animal
uses `piece.sun.<animal>.asleep`; symbols just get the code-drawn "z" strokes).

| Key | Subject prompt | Tag |
|---|---|---|
| `chapter.board` | `A mini 3×3 checkerboard, squares #F3EBCB and #8DB46A, in a rounded wooden frame #B07A4A, slightly tilted toward the viewer.` | **MVP-F** |
| `chapter.bunny` | `The Sun bunny standing on a round flat light stone disc.` | **MVP-F** |
| `chapter.beaver` | `The Sun beaver standing on a round flat light stone disc.` | **MVP-F** |
| `chapter.elephant` | `The Sun little elephant on a round flat light stone disc.` | MVP |
| `chapter.fox` | `The Sun fox on a round flat light stone disc.` | MVP |
| `chapter.pony` | `The Sun pony on a round flat light stone disc.` | MVP |
| `chapter.lion` | `The Sun lion on a round flat light stone disc.` | MVP |
| `chapter.values` | `One plump carrot with a leafy top lying on a light stone disc` (piece values are "in carrots"). | MVP |
| `chapter.check` | `A round friendly wooden shield with a small gold sun in the middle` (protect the Lion). | MVP |
| `chapter.checkmate` | `A small gold crown resting on a soft green cushion.` | MVP |
| `chapter.special` | `A cosy little log house with a round door` (castling: "the Lion hides in the Beaver's house"). | MVP |
| `chapter.draw` | `Two paw prints side by side, one golden with a sun mark, one violet with a crescent mark` (both teams). | MVP |
| `chapter.start` | `A mini board seen from above with two rows of tiny gold and violet animal heads at the bottom and top.` | MVP |
| `chapter.classic` | `A classic ivory-white chess knight (Staunton style) with a small gold sun on its base.` | MVP |

### 3.3 Bedtime scene (**new key** `scene.bedtime`) — **MVP-F**

Backdrop only; Uhu, animals and the blanket are separate layers placed by code (parent_zone.md §9.1).

```
Soft dusk over a forest hill, not a dark night: flat blue-slate sky #35506A with about twelve small
still star dots, a wide rounded hill #47684F filling the lower 45 %, two firs and one round tree on the
hill blended softly into the sky colour, one branch reaching in from the side at the upper third for an
owl to sit on. No moon (the moon is a team sign), no text, calm and cosy.
```

Plus `scene.bedtime.blanket` — `a leaf-green blanket #7DB55B with a soft ink edge, spread flat for small animals
to sleep on` — **MVP-F**. Animals use `piece.sun.<animal>.asleep`, never costumes.

### 3.4 Mini-game pictures (`minigame.<id>`, named in `assets/content/minigames.json` `icon`)

Used on game cards and inside `sticker.minigame.<id>`. The seven keys are in the manifest (kind `painted`,
placeholder) and `tools/check_assets.dart` checks them.

| Key | Prompt | Tag |
|---|---|---|
| `minigame.collect_carrots` | `A little Sun beaver on a mini board hopping toward three carrots on squares.` | **MVP-F** |
| `minigame.hide_lion` | `The Sun lion peeking out from behind a round bush, safe and smiling.` | **MVP-F** |
| `minigame.bunny_battle` | `A row of gold Sun bunnies and violet Moon bunnies racing toward opposite edges of a mini board, all cheerful.` | MVP |
| `minigame.where_can_go` | `The Sun pony on a mini board with glowing yellow dots on the squares it can jump to.` | MVP |
| `minigame.count_threats` | `One square with a soft yellow ring and three small curved arrows pointing to it from different sides.` | MVP |
| `minigame.mate_in_one` | `A small gold crown above a mini board with one sparkling square.` | MVP |
| `minigame.mate_in_two` | `Two small gold crowns above a mini board with two sparkling squares.` | MVP |

### 3.5 App icon (platform files, not in the manifest; proposed doc key `app.icon`) — **MVP-F**

**Done (D-032):** the owner drew the final icon, Uhu with glasses and a checkered bow tie on `#195B50` (`tools/app_icon/uhu.svg`); `tools/app_icon/make_icons.sh` generates every platform file. The prompt below was the earlier concept (D-029) and is kept for reference only.

```
App icon, no text: Uhu's round face (cream face disc, big eyes, orange beak, russet ear tufts) peeking
over the edge of a mini 2×2 checkerboard (#F3EBCB / #8DB46A) on a solid meadow-green background
#C9DC9C, one small golden sun paw print on a square. Bold, simple, readable at 29 px, centred,
no transparency, no rounded corners (the OS adds them).
```

| Platform | Deliver | Where |
|---|---|---|
| iOS | 1024 × 1024 PNG, opaque, sRGB, no alpha | `ios/Runner/Assets.xcassets/AppIcon.appiconset` (generate all sizes from it) |
| Android adaptive | foreground 432 × 432 PNG (108 dp @ xxxhdpi) with the face inside the centre 264 × 264 (66 dp safe zone); background = solid #C9DC9C; monochrome 432 × 432 single-color layer for themed icons | `android/app/src/main/res/mipmap-anydpi-v26/` + `mipmap-*dpi/` |
| Android legacy | 48 / 72 / 96 / 144 / 192 px | `mipmap-mdpi` … `mipmap-xxxhdpi` |
| Google Play listing | 512 × 512 PNG 32-bit | store console |

A launcher-icon generator package is a new dev dependency: check its license and let security review it first.

---

## 4. Board, rewards and UI art (keys in the manifest)

### 4.1 Board decorations (`deco.*`)

| Key | Use | Prompt | Tag |
|---|---|---|---|
| `deco.carrot` | collect-carrots goal on a square | `One plump cartoon carrot #F2913A with a three-leaf green top, lying diagonally, thick outline.` | **MVP-F** |
| `deco.flag` | reach-square target | `A small triangular cloth flag #FFE066 on a short wooden pole, waving gently.` | **MVP-F** |
| `deco.pawprint` | stamped "found" square | `A simple paw print: four oval toes and a round pad, flat #C9A86A, no outline.` | **MVP-F** |
| `deco.highlight` | soft tint over a street/path | keep painted: a flat translucent tint must stay distinct from the hint glow (no pulse, no sparkles) | — (stays `painted`) |

### 4.2 Stickers (`sticker.<kind>.<id>`, 43)

The frame, field color, "new" star and the undiscovered silhouette are drawn by code (rewards.md §7.1). The art
file is the **subject (+ scenery)** on a transparent background, so the code can flatten its alpha into the
silhouette #6F8468. Keep one connected, readable silhouette. Subject box = 72 % of the sticker.

| Keys | Count | Prompt | Tag |
|---|---|---|---|
| `sticker.animal.<bunny\|beaver\|lion\|elephant\|pony\|fox>` | 6 | `The Sun <animal>, no costume, waving hello, two small flowers at its feet.` | bunny, beaver, lion, elephant, pony **MVP-F** (earnable in free content); fox MVP |
| `sticker.chapter.<chapterId>` | 13 | `The chapter emblem (§3.2) on its stone, a small fir on the left and a round tree on the right behind it.` | `board`, `bunny`, `beaver` **MVP-F**; others MVP |
| `sticker.minigame.<id>` | 7 | the mini-game picture of §3.4 without a background tile | `collect_carrots`, `hide_lion` **MVP-F**; others MVP |
| `sticker.opponent.<id>` | 4 | the opponent portrait of §2.3, waving | `hedgehog` **MVP-F**; others MVP |
| `sticker.leaf.leaf_1` … `leaf_12` | 12 | golden leaves; exact shapes and fills in rewards.md §7.3 (birch, oak, maple, clover, willow, aspen, rowan, fern, linden, water lily, chestnut, ginkgo). Draw as **SVG** from those coordinates; prompt for a reference: `A single <plant> leaf in warm gold <fill>, midrib and stem #8A5A1E, thick ink outline #243E30.` | **MVP-F** (daily quest is free) |

### 4.3 Costumes (`costume.*`, 5) — **MVP-F** (all are earnable with free-tier stars)

Small doll-size accessories, a separate overlay, never baked into a piece. Item-alone art for tiles and reward cards;
the worn version is placed by code (rewards.md §7.4). Prefer SVG.

| Key | Prompt |
|---|---|
| `costume.scarf_red` | `A short knitted scarf in red #C8413B with cream #FFF3D6 vertical stripes and a fringed tail.` |
| `costume.hat_straw` | `A tiny straw hat #F3D27A with a red band #C8413B and a wide oval brim #E8BE5A.` |
| `costume.hat_wizard` | `A tiny teal wizard cone hat #2F7F86 with a rounded tip, a darker teal brim #256870 and one small yellow star #FFE066.` (teal, never violet) |
| `costume.crown_flowers` | `A ring-shaped flower crown: a green vine #5E9C4A with eight small round flowers in pink #FFB3C7, white #FFFDF5 and yellow #FFE066, orange centres.` |
| `costume.hat_winter` | `A tiny blue knitted winter hat #3F8FC4 with one white zigzag, a cream cuff and pompom #FFE9B8.` (not red-and-white, so it is not a Santa hat) |

### 4.4 Board themes (`theme.*`, 3) — Later

The square colors are tokens with contrast tests (rewards.md §7.5) and stay in code. Final art is only the board
**frame** (9-slice PNG, 256 × 256, 24 px border) and the 2×2 tile preview is built by code.
No textures, snowflakes or reeds on squares.

| Key | Frame prompt |
|---|---|
| `theme.meadow` | `A rounded wooden board frame #B07A4A with soft wood grain and tiny leaf carvings in the corners.` |
| `theme.winter` | `A rounded frame of pale frosted wood #6B7F95 with a thin line of snow on top.` |
| `theme.swamp` | `A rounded frame of mossy olive wood #5F6B3C with two tiny lily pads in the corners.` |

### 4.5 Reward glyphs (`reward.*`, 4) — **MVP-F**

| Key | Use | Prompt |
|---|---|---|
| `reward.quest_leaf` | daily quest button, `/daily`, quest reward | `One simple golden leaf #F2B632, teardrop shape, midrib #8A5A1E, ink outline.` (must not look like any of the 12 sticker leaves) |
| `reward.new_star` | "something new" mark | `A small chubby five-point star #FFE066 with rounded tips and a 2 px ink outline.` |
| `reward.album` | album button and tab | `An open picture book with cream pages #FFFDF5, a paw print on the left page and a yellow star on the right.` |
| `reward.wardrobe` | wardrobe tab | `A short striped scarf hanging from a round wooden peg on a small rail.` |

### 4.6 Not covered here

Button glyphs (house, ear, play triangle, replay arrow, grown-ups) stay as code icons; the font is Nunito (OFL,
bundled). Lesson and mini-game screens have plain cream backgrounds by design (lesson.md), so they need no art.

---

## 5. Sound

### 5.1 Sound effects (manifest `sfx.*`, 26) — all **MVP-F**

Today they are synthesized placeholders (`tools/gen_placeholder_sfx.dart`). Rules for every file (board.md §6):
language-neutral; ≤ 400 ms unless noted; soft attack; no harsh highs; peak ≤ −12 dBFS; mixed quieter than voice;
mono AAC `.m4a`, 44.1 kHz, ~96 kbps; no buzzers, sirens or "wrong" sounds. Files: `assets/audio/sfx/<key>.m4a`.

| Key | Event | Sound brief |
|---|---|---|
| `sfx.board.select` | pick up a piece | soft high wooden "tik" (woodblock ~1200 Hz, 60 ms decay) |
| `sfx.board.move` | piece lands | soft lower wooden "tok" (~600 Hz woodblock, 90 ms) |
| `sfx.board.capture` | capture (piece hops off to rest) | bubbly "pop" (sweep 300→900 Hz, 120 ms) + tiny airy puff |
| `sfx.board.castle` | castling | "tok-tok" (600 then 750 Hz, 100 ms apart) + soft bell ping |
| `sfx.board.promote` | bunny transforms | rising 3-note magic chime (C6–E6–G6 bell, 450 ms) with shimmer |
| `sfx.board.check` | Lion in check | curious 2-note marimba going **up** (G4→C5, 300 ms), not alarming |
| `sfx.board.bounce` | not a legal square | soft rubbery "boing" (250→180 Hz, slight vibrato, 200 ms), low volume |
| `sfx.board.return` | dropped off the board | very soft "fwip" swish (150 ms) |
| `sfx.board.wiggle` | "not my turn yet" | tiny wooden double knock (400 Hz, two 40 ms hits) |
| `sfx.board.hint` | "try here" glow appears | soft sparkle glissando, high bells, 350 ms |
| `sfx.board.win` | game won | happy 5-note arpeggio + light cymbal swell, ≤ 1200 ms |
| `sfx.board.draw` | draw | warm two-chord major "ta-daa", soft, ≤ 900 ms |
| `sfx.lesson.play` | Play button | bright "pop-whoosh" (400→800 Hz pop + swish, 250 ms) |
| `sfx.lesson.found` | correct square / reward card | single glassy bell "ting" (E6, 200 ms decay) |
| `sfx.lesson.carrot` | carrot collected | soft crunchy "pluck" (click + 700 Hz blip, 150 ms) |
| `sfx.lesson.task_done` | task solved | rising marimba C5–E5–G5, 400 ms |
| `sfx.lesson.demo_tap` | Uhu's demo finger tap | very soft woodblock tap 1000 Hz, 40 ms, 6 dB under `select` |
| `sfx.lesson.star.1` / `.2` / `.3` | stars fly in | sparkling chime rising per star (G5 / B5 / D6), 350 ms each |
| `sfx.lesson.complete` | lesson complete | happy fanfare: 5-note arpeggio + soft cymbal swell, ≤ 1400 ms |
| `sfx.ui.tap` | any button | soft round "bup" (500 Hz, 70 ms) |
| `sfx.map.sleeping` | tap something sleeping | leafy rustle 150 ms + tiny soft "snore" purr (90 Hz, 250 ms) |
| `sfx.map.locked` | premium glade (grown-up) | gentle double wooden "clack" (500 Hz) |
| `sfx.map.hop` | Uhu hops along the path | light upward "pip" (600→900 Hz, 80 ms) |
| `sfx.map.wake` | a glade wakes up | morning chime: 4 rising bells + bird-like twitter, ≤ 1000 ms |

Generator prompt pattern: `Gentle children's game UI sound, <brief>, soft and warm, clean, no reverb tail longer
than 200 ms, no voice, mono.`

### 5.2 Background music — Later (**new keys**)

There is no music yet and no music switch (D-027); a music switch appears in the parent zone when music ships.
Voice ducks music to 30 % (lesson.md §8.3). Loops, seamless, 60–90 s, peak ≤ −18 dBFS, no lyrics, no sudden hits.

| Proposed key | Mood |
|---|---|
| `music.map` | light acoustic forest stroll: ukulele, glockenspiel, soft woodwinds, birds far away, 90 bpm |
| `music.lesson` | very sparse and calm, pizzicato + marimba, leaves room for Uhu's voice, 80 bpm |
| `music.game` | thoughtful, curious, soft piano + light percussion, no tension or ticking |
| `music.bedtime` | lullaby music box and soft pad, 60 bpm, fades in |

---

## 6. Voice

### 6.1 Uhu's voice (all 1054 lines are spoken by Uhu)

Warm, kind, a little funny; a friend who is slightly older than the child, never a teacher who scolds. Smiles while
speaking. Clear and slow enough for a 3-year-old (≈ 130–140 words per minute), short natural pauses at commas,
excited but never shrill. Signature "Hoo-hoo!" is playful, like a small giggle. Praise sounds genuinely glad;
hints sound like a secret shared ("Psst, look here…"); "try again" lines sound light and encouraging, never
disappointed. Says "you" (informal "ты" / "sən").

Production (owner's decision, D-029): **az by a human voice actor, ru and en by TTS.**

| Language | Casting / TTS direction |
|---|---|
| az | Native Azerbaijani speaker with a standard Baku accent, warm young (child-like or light female/young male) voice. **Human voice actor** (D-029): system and many TTS voices for az are missing or poor (D-008). Natural vowel harmony and stress; no Turkish or Russian accent. A native reviewer checks the GLOSSARY items before recording. |
| ru | TTS (D-029): a native-sounding Russian voice, light warm timbre, soft playful intonation like a children's audiobook, clear "ё", no theatrical over-acting. |
| en | TTS (D-029): neutral international English (soft British or neutral American — choose one for all lines), friendly cartoon-sidekick tone, clear consonants. |

Same actor or the same TTS voice settings for every line of one language. The az actor and the ru/en TTS voices
cannot be one voice, so match them on character: age, pitch, smile. For TTS: pick one voice per language with a commercial licence that
allows use in children's apps; scripts contain no child data (the nickname is never spoken, D-027). Pitch up
slightly and add a light smile rather than heavy effects; no robotic artefacts.

Delivery: one file per key, `assets/audio/{lang}/{key}.m4a` (e.g. `assets/audio/az/uhu.map.idle.m4a`), mono AAC,
44.1 kHz, 64–96 kbps, loudness about −16 LUFS, peak ≤ −1 dBTP, 50 ms silence before and ≤ 150 ms after.

### 6.2 Opponents' voices — Later (**new voice keys**)

Today opponents do not speak; Uhu introduces them (`uhu.play.<opponent>.intro`). If they get lines later
(proposed keys `hedgehog.play.hello`, `<opponent>.play.thinking`, `<opponent>.play.game_end`), keep them few,
short and kind; they never gloat or tease when the child loses a piece or a game.

| Opponent | Voice |
|---|---|
| Hedgehog | tiny, shy, sweet, a little sniffly giggle; "Oh! Your turn!" |
| Badger | slow, calm, thoughtful "Hmmm…", grandpa-friendly |
| Wolf | bright, quick, playful, a happy "Aha!" — cheeky, never menacing, no growls or howls |
| Bear | deep but soft and cuddly, slow, proud and very kind; laughs warmly |

Same languages and casting rules as Uhu. The animals' own short "phrases" (brief §1) are also Later
(proposed keys `<animal>.hello`, e.g. `bunny.hello`).

### 6.3 Table of all voice lines

Do not copy the lines here; `assets/content/voice_lines.json` is the single source (key → en, ru, az + notes).
Generate the recording table with:

```bash
dart run tools/voice_lines.dart export      # writes build/voice_lines.csv: key, az, ru, en, notes, recorded per language
dart run tools/voice_lines.dart missing     # lists keys without a recording
dart run tools/voice_lines.dart missing --strict az   # with --strict missing ones fail too; files that match no key always fail
```

Key groups (1130 keys in total, all `uhu.*`):

| Prefix | Lines | Content |
|---|---|---|
| `uhu.lesson.<chapter>.*` | 676 | board 74, bunny 59, beaver 69, elephant 64, fox 54, pony 52, lion 57, values 43, check 35, checkmate 28, special 31, draw 20, start 41, classic 49 |
| `uhu.minigame.*` | 204 | carrots 36, hide 36, battle 36, where 36, threats 18, mate in one 23, mate in two 9, titles 7, common 2, hub 1 |
| `uhu.sticker.*` | 111 | names, facts and hints of the 43 stickers |
| `uhu.daily.*` | 47 | quest welcome, intros, hints, outros |
| `uhu.common.*` | 27 | praise, try again, hints, carrot, oops, watch |
| `uhu.map.*` | 22 | greetings, next, chapter titles, locked, idle |
| `uhu.rewards.*` | 10 | album, wardrobe, new rewards |
| `uhu.board.*` | 7 | turns, check (animals and real pieces), promotion, game end |
| `uhu.costume.*` | 6 | five names + hint |
| `uhu.play.*` | 8 | choose, hint, four opponent intros, animals or real pieces |
| `uhu.theme.*` | 4 | three names + hint |
| `uhu.bedtime.*` | 3 | bedtime lines |
| `uhu.onboarding.*` | 3 | first launch |
| `uhu.gate.*` | 1 | "ask a grown-up" |
| `uhu.playground.*` | 1 | debug playground only — do not record |

**MVP-F recording pass** (record first): `uhu.lesson.board|bunny|beaver.*`, `uhu.minigame.carrots|hide.*` plus
`collect_carrots`, `hide_lion`, `common`, `hub`; all of `uhu.common`, `uhu.map`, `uhu.board`, `uhu.daily`,
`uhu.rewards`, `uhu.costume`, `uhu.theme`, `uhu.bedtime`, `uhu.onboarding`, `uhu.gate`, `uhu.play.choose|hint|hedgehog.*`,
and every `uhu.sticker.*` (silhouettes of not-yet-earned stickers speak their hints). The rest is MVP.
Lines heard by 3–5-year-olds are ≤ 10 words in every language; keep that when re-recording.

---

## 7. Rive animation — Later

The brief prefers Rive for characters. Each Rive file replaces the PNG of the same key (switch `kind: rive`), keeps
the 512 × 512 artboard and anchor geometry, and must offer a still frame for reduced motion. Check the `rive`
package license with security review before adding it.

| Character | Key | States (state machine inputs) |
|---|---|---|
| Uhu | `character.uhu` | idle (blink), talk, point (direction), think, doze, asleep, cheer, wave, flap, hop |
| 12 pieces | `piece.<team>.<animal>` | idle (blink), selected (look up, happy), move (hop), resting (captured), joy, asleep, not-yet (wiggle); Lion also surprised (check) and bow |
| Chapter emblem animals | via the Sun piece | asleep → wake up (eyes open, one jump) |
| Opponents | `opponent.<id>` | idle, think, happy, bow |

---

## 8. Checklist and counts

| Group | Keys in manifest | New keys proposed | MVP-F |
|---|---|---|---|
| Pieces (animals) | 12 | 6 (`piece.sun.<animal>.asleep`) | all 18 |
| Pieces (real chess) | 12 | — | — |
| Uhu + stump | 0 | 10 (`character.uhu.*` ×9, `map.stump`) | 8 |
| Opponents | 4 | (Later: think / happy) | hedgehog |
| Chapters | 14 | — | 3 |
| Map | 0 | `map.background`, `map.glade.*` ×14, `map.tree.*` ×5, `map.bridge`, `map.stone` ×2, `map.bushes.sleeping`, `map.top_cap` = 25 | 3 glades |
| Bedtime | 0 | 2 (`scene.bedtime`, `scene.bedtime.blanket`) | 2 |
| Mini-game pictures | 7 | — | 2 |
| App icon | — | 1 (`app.icon`, platform files) | 1 |
| Decorations | 4 | — | 3 (highlight stays painted) |
| Stickers | 43 | — | 23 |
| Costumes / themes / reward glyphs | 5 / 3 / 4 | — | 5 / 0 / 4 |
| Sound effects | 26 | 4 music (Later) | 26 |
| Voice | 1130 lines (not manifest keys) | opponent and animal lines (Later) | see §6.3 |

Before calling a swap done: the file is in `assets/`, the manifest entry has `kind`, `path`, `status: final`;
`dart run tools/check_assets.dart` passes; pieces are still named correctly at 40 pt on all three board themes and
in grayscale (board.md §3.2, rewards.md §7.4); every costume still sits right on all six animals.

## 9. Open questions

- **Q1 — piece layers.** The code paints the team badge *after* the costume (rewards.md §7.4). Proposal: deliver
  piece art without the badge (scarf front left plain) and let code keep painting the badge, which also keeps it
  crisp at 40 pt. Otherwise costumes must be redrawn as part of each piece. flutter-developer to confirm.
- **Q2 — sticker swap boundary.** Does a final `sticker.*` file replace only the subject (proposed above, so the
  silhouette and frame stay in code) or the whole sticker? flutter-developer to confirm.
- **Q3 — new keys.** `character.uhu.*`, `piece.sun.*.asleep`, `map.*`, `scene.bedtime*` need manifest
  entries and code that reads them.
- **Q4 — voice production. Decided (D-029):** a human voice actor for az, TTS for ru and en; the three voices are
  matched on character (§6.1).
- **Q5 — app icon concept. Decided (D-029):** Uhu over a checkerboard (§3.5).
