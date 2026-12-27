# Rewards and daily quest schema, version 1

Status: Stage 6 · Owner: learning-content-designer
Consumers: flutter-developer, localization-specialist, qa-engineer
Related: DECISIONS D-005, D-018, D-021, D-026 · MINIGAME_SCHEMA.md · LESSON_SCHEMA.md

Rewards and quests are data. Adding one needs no code change unless it needs new art.

## 1. Files

| File | Content |
|---|---|
| `assets/content/rewards.json` | Stickers, costumes, board themes and their rules |
| `assets/content/daily.json` | Daily quests with age mode and required lessons |
| `assets/content/daily/<levelId>.json` | One quest, in the mini-game level format |

Each file has `"schemaVersion": 1`; a higher version is not loaded.

## 2. `rewards.json`

```json
{
  "schemaVersion": 1,
  "stickers": [{
    "id": "beaver",
    "ageModes": ["toddler", "junior"],
    "art": { "kind": "animal", "id": "beaver" },
    "nameVoiceKey": "uhu.sticker.beaver.name",
    "factVoiceKey": "uhu.sticker.beaver.fact",
    "hintVoiceKey": "uhu.sticker.beaver.hint",
    "rule": { "type": "completed", "lists": { "toddler": ["beaver_t1"], "junior": ["beaver_j1"] } }
  }],
  "costumes": [{
    "id": "hat_straw",
    "nameVoiceKey": "uhu.costume.hat_straw.name",
    "hintVoiceKey": "uhu.costume.common.hint",
    "rule": { "type": "stars", "count": 8 }
  }],
  "themes": [{
    "id": "winter",
    "nameVoiceKey": "uhu.theme.winter.name",
    "hintVoiceKey": "uhu.theme.common.hint",
    "rule": { "type": "stars", "count": 14 }
  }]
}
```

All fields are required. The order in the file is the order on screen. Voice keys may be
shared between rewards. `ageModes` (stickers only): the modes in which the sticker can be
earned and is shown while undiscovered. An earned sticker is always shown.

### Rules

| `type` | Fields | Met when |
|---|---|---|
| `completed` | `lists`: result ids per age mode | every id of any one mode's list is completed |
| `stars` | `count` ≥ 1 | the sum of best stars over all stored results is at least `count` |
| `daily` | `count` ≥ 1 | at least `count` daily quests are completed, on any days |
| `always` | none | always; only the `meadow` theme |

Result ids: lesson ids, mini-game level ids, and `play_<opponent>`. Daily level ids are not
used in `completed` rules, because the child does not choose the quest. The thresholds
assume that daily quests do not add stars; if they do, rewards only arrive earlier.

### Art kinds

| `kind` | `id` |
|---|---|
| `animal` | `bunny`, `beaver`, `elephant`, `fox`, `pony`, `lion` |
| `chapter` | chapter id |
| `minigame` | game id |
| `opponent` | `hedgehog`, `badger`, `wolf`, `bear` |
| `leaf` | `leaf_1` to `leaf_12`, drawn as in the table below |

| Leaf | Plant | Quests |
|---|---|---|
| `leaf_1` | Birch leaf | 1 |
| `leaf_2` | Oak leaf | 2 |
| `leaf_3` | Maple leaf | 3 |
| `leaf_4` | Clover leaf | 5 |
| `leaf_5` | Willow leaf | 7 |
| `leaf_6` | Aspen leaf | 10 |
| `leaf_7` | Rowan leaf | 13 |
| `leaf_8` | Fern leaf | 16 |
| `leaf_9` | Linden leaf | 20 |
| `leaf_10` | Water lily leaf | 25 |
| `leaf_11` | Chestnut leaf | 30 |
| `leaf_12` | Ginkgo leaf | 36 |

### Star thresholds

The most stars available today: toddler 93 (31 results), junior 225 (71 results, both game lessons included, and 4 opponents).
A junior who finishes all lessons and mini-games with two stars each has 144 (the two game lessons always give 3).

| Stars | Reward |
|---|---|
| always | theme `meadow` |
| 3 | costume `scarf_red` |
| 8 | costume `hat_straw` |
| 14 | theme `winter` |
| 20 | costume `hat_wizard` |
| 26 | costume `crown_flowers` |
| 32 | theme `swamp` |
| 38 | costume `hat_winter` |

## 3. `daily.json`

```json
{ "schemaVersion": 1,
  "quests": [{ "levelId": "daily_t6", "ageModes": ["toddler"], "requires": ["board_t2"] }] }
```

`requires`: lesson ids that must be completed before the quest can be chosen; may be empty.
Lessons open in order, so only the latest needed lesson is listed. The choice of the day is
described in D-026.

Level files follow MINIGAME_SCHEMA.md unchanged, with `"gameId": "daily"` (not a game in
`minigames.json`). Level id: `daily_<t|j><n>`.

| Level | Type | Requires |
|---|---|---|
| `daily_t1` | collectCarrots | none |
| `daily_t2` | collectCarrots | none |
| `daily_t3` | collectCarrots | none |
| `daily_t4` | collectCarrots | none |
| `daily_t5` | whereCanGo | none |
| `daily_t6` | whereCanGo | board_t2 |
| `daily_t7` | collectCarrots | board_t3 |
| `daily_t8` | collectCarrots | bunny_t1 |
| `daily_t9` | bunnyBattle | bunny_t1 |
| `daily_t10` | whereCanGo | bunny_t2 |
| `daily_t11` | bunnyBattle | bunny_t2 |
| `daily_t12` | hideLion | bunny_t2 |
| `daily_t13` | whereCanGo | beaver_t1 |
| `daily_t14` | hideLion | beaver_t1 |
| `daily_t15` | collectCarrots | beaver_t2 |
| `daily_t16` | collectCarrots | beaver_t3 |
| `daily_t17` | whereCanGo | beaver_t3 |
| `daily_t18` | collectCarrots | beaver_t3 |
| `daily_t19` | collectCarrots | beaver_t3 |
| `daily_t20` | whereCanGo | elephant_t3 |
| `daily_t21` | collectCarrots | elephant_t3 |
| `daily_t22` | whereCanGo | fox_t2 |
| `daily_t23` | collectCarrots | fox_t2 |
| `daily_t24` | whereCanGo | pony_t2 |
| `daily_t25` | collectCarrots | pony_t2 |
| `daily_t26` | collectCarrots | lion_t2 |
| `daily_t27` | hideLion | lion_t2 |
| `daily_j1` | collectCarrots | none |
| `daily_j2` | whereCanGo | none |
| `daily_j3` | collectCarrots | none |
| `daily_j4` | collectCarrots | none |
| `daily_j5` | collectCarrots | none |
| `daily_j6` | whereCanGo | board_j2 |
| `daily_j7` | bunnyBattle | bunny_j1 |
| `daily_j8` | collectCarrots | bunny_j2 |
| `daily_j9` | bunnyBattle | bunny_j2 |
| `daily_j10` | collectCarrots | bunny_j3 |
| `daily_j11` | bunnyBattle | bunny_j3 |
| `daily_j12` | hideLion | beaver_j1 |
| `daily_j13` | collectCarrots | beaver_j2 |
| `daily_j14` | countThreats | beaver_j3 |
| `daily_j15` | mateInOne | beaver_j3 |
| `daily_j16` | mateInOne | beaver_j3 |
| `daily_j17` | countThreats | beaver_j3 |
| `daily_j18` | whereCanGo | beaver_j3 |
| `daily_j19` | whereCanGo | elephant_j3 |
| `daily_j20` | collectCarrots | fox_j3 |
| `daily_j21` | collectCarrots | pony_j3 |
| `daily_j22` | whereCanGo | pony_j3 |
| `daily_j23` | whereCanGo | lion_j3 |
| `daily_j24` | hideLion | lion_j3 |
| `daily_j25` | mateInOne | lion_j3 |

### Writing a quest

- An animal whose chapter is not a requirement is introduced by the quest's own intro line.
- Quests with no requirements do not use `bunnyBattle` (it has no glow), `countThreats`, `mateInOne` or `mateInTwo`.
- `collectCarrots` has no reset: no legal move may make a carrot unreachable.
- For toddlers, some carrot must be reachable in one move at every step of the solution:
  the glow can only point at a carrot.
- `hideLion`: the solution is a Lion move, because the screen lets only the Lion move.
- Uhu's lines never mention missed days, days in a row or time left.

## 4. Validation

Rewards:
1. Ids are unique within stickers, costumes and themes; every art id is known.
2. `lists` has exactly the sticker's `ageModes` as keys; no list is empty.
3. Every id in a list exists in that age mode.
4. Every `stars` count is within the maximum of both age modes.
5. `always` is used by `meadow` only; no rule depends on consecutive days.

Daily quests:
1. Every `levelId` is listed once, has a file, and every file is listed.
2. `ageModes` equals the level's `ageModes`; every `requires` id is a lesson of that mode.
3. Each mode has at least 14 quests, at least 4 of them with empty `requires`.
4. Every level parses, its solution wins, and its position is not used by another level.
5. Toddler boards are at most 5×5; `countThreats`, `mateInOne` and `mateInTwo` are junior only.
6. `mateInOne` has one mating move; `par` is the shortest solution.
7. `collectCarrots`: from every state the child can reach, all carrots can still be collected;
   for toddlers, some carrot is one move away before every move of the solution.

Every voice key exists in `voice_lines.json` in az, ru and en.

## Appendix: new voice lines (English)

For localization-specialist. All lines can be heard in toddler mode unless only junior content
uses them: at most 10 words per language, no digits. "Slanted" is the toddler word for diagonal.

| Key | English |
|---|---|
| `uhu.costume.common.hint` | Collect more stars, and this one will be yours! |
| `uhu.costume.crown_flowers.name` | Flower crown |
| `uhu.costume.hat_straw.name` | Straw hat |
| `uhu.costume.hat_winter.name` | Warm winter hat |
| `uhu.costume.hat_wizard.name` | Wizard's hat |
| `uhu.costume.scarf_red.name` | Red scarf |
| `uhu.daily.collect.instruction` | Collect every carrot! |
| `uhu.daily.collect.one` | Help your animal get to the carrot! |
| `uhu.daily.count.instruction` | How many Sun animals can reach the marked square? |
| `uhu.daily.hide.instruction` | Move the Lion to a safe square! |
| `uhu.daily.hint.beaver` | Walk straight to a carrot and stop on it. |
| `uhu.daily.hint.big_jump` | Start with a big jump! |
| `uhu.daily.hint.bunny` | Hop straight ahead, one square. |
| `uhu.daily.hint.count` | Check each animal. Is someone standing in its way? |
| `uhu.daily.hint.elephant` | Follow the slanted line. |
| `uhu.daily.hint.fox` | Look along the straight lines and the slanted ones. |
| `uhu.daily.hint.hide` | Find a square no Moon animal can reach. |
| `uhu.daily.hint.lion` | The Lion goes just one square at a time. |
| `uhu.daily.hint.mate` | Put the Moon Lion in danger, with no way out. |
| `uhu.daily.hint.pony` | Two squares straight, then one to the side. |
| `uhu.daily.hint.race` | Hop with the Bunny closest to the far edge! |
| `uhu.daily.hint.side_hop` | Side hop onto the Moon Bunny! |
| `uhu.daily.hint.side_hop_j` | Take the Moon Bunny diagonally! |
| `uhu.daily.hint.tap` | Tap the animal, then tap the carrot. |
| `uhu.daily.hint.where_beaver` | Look up, down and to both sides. |
| `uhu.daily.hint.where_blocked` | Stop before a friend. A Moon animal can be taken. |
| `uhu.daily.hint.where_lion` | Look at the squares right next to the Lion. |
| `uhu.daily.hint.where_side_hop` | Look up and to the side, at the Moon Bunnies. |
| `uhu.daily.intro.beaver` | The Beaver walks straight, as far as he likes. |
| `uhu.daily.intro.beaver_friend` | The Bunny stays put. Beaver can't jump over friends! |
| `uhu.daily.intro.beaver_takes` | Beaver can't jump over friends. He can take Moon animals. |
| `uhu.daily.intro.big_jump` | A Bunny's first hop can be a big jump! |
| `uhu.daily.intro.bunny` | The Bunny hops forward, one square at a time. |
| `uhu.daily.intro.count` | Let's look around and count! |
| `uhu.daily.intro.elephant` | The Little elephant walks along slanted lines. |
| `uhu.daily.intro.elephant_color` | He always stays on squares of one color. |
| `uhu.daily.intro.fox` | The Fox goes far, straight or slanted. |
| `uhu.daily.intro.lion` | The Lion takes one small step in any direction. |
| `uhu.daily.intro.mate` | One move, and the Moon Lion has nowhere to hide! |
| `uhu.daily.intro.pony` | The Pony jumps! Two squares straight, then one sideways. |
| `uhu.daily.intro.race` | A Bunny race! Let's hop to the far edge! |
| `uhu.daily.intro.side_hop` | The way is blocked. Time for a side hop! |
| `uhu.daily.intro.side_hop_j` | The way is blocked. Time to take diagonally! |
| `uhu.daily.mate.instruction` | Find the move that wins right away! |
| `uhu.daily.outro.1` | Today's quest is done. Thank you for helping! |
| `uhu.daily.outro.2` | The forest is happy today. Well done! |
| `uhu.daily.outro.3` | What a lovely quest! The animals say thank you. |
| `uhu.daily.race.instruction` | Hop to the far edge first! |
| `uhu.daily.title` | Today's forest quest! |
| `uhu.daily.where.instruction` | Tap every square this animal can go to! |
| `uhu.sticker.badger.fact` | Badgers dig cozy homes under the ground. |
| `uhu.sticker.badger.hint` | Win a game with the Badger to meet him here! |
| `uhu.sticker.badger.name` | Badger |
| `uhu.sticker.bear.fact` | Bears sleep through winter in a cozy den. |
| `uhu.sticker.bear.hint` | Win a game with the Bear to meet him here! |
| `uhu.sticker.bear.name` | Bear |
| `uhu.sticker.beaver.fact` | Beavers build houses of sticks right in the water. |
| `uhu.sticker.beaver.hint` | Play the first stone on the Beaver's glade! |
| `uhu.sticker.beaver.name` | Beaver |
| `uhu.sticker.bunny.fact` | Long ears help the Bunny hear the quietest sounds. |
| `uhu.sticker.bunny.hint` | Play the first stone on the Bunny's glade! |
| `uhu.sticker.bunny.name` | Bunny |
| `uhu.sticker.chapter_beaver.fact` | Beavers love straight roads most of all. |
| `uhu.sticker.chapter_beaver.hint` | Play every stone on the Beaver's glade! |
| `uhu.sticker.chapter_beaver.name` | Beaver's glade |
| `uhu.sticker.chapter_board.fact` | A big chessboard has as many light squares as dark. |
| `uhu.sticker.chapter_board.hint` | Play every stone on the first glade! |
| `uhu.sticker.chapter_board.name` | Forest board |
| `uhu.sticker.chapter_bunny.fact` | Every Bunny dreams of reaching the far edge. |
| `uhu.sticker.chapter_bunny.hint` | Play every stone on the Bunny's glade! |
| `uhu.sticker.chapter_bunny.name` | Bunny's glade |
| `uhu.sticker.chapter_check.fact` | A good team always looks after its Lion. |
| `uhu.sticker.chapter_check.hint` | Play every stone on the Check glade! |
| `uhu.sticker.chapter_check.name` | Brave shield |
| `uhu.sticker.chapter_checkmate.fact` | Every game ends with a smile and a thank you. |
| `uhu.sticker.chapter_checkmate.hint` | Play every stone on the Checkmate glade! |
| `uhu.sticker.chapter_checkmate.name` | Golden crown |
| `uhu.sticker.chapter_draw.fact` | After a game, good friends shake paws. |
| `uhu.sticker.chapter_draw.hint` | Play every stone on the Stalemate and draw glade! |
| `uhu.sticker.chapter_draw.name` | Friendly handshake |
| `uhu.sticker.chapter_elephant.fact` | Baby elephants hold their mother's tail with their trunks. |
| `uhu.sticker.chapter_elephant.hint` | Play every stone on the Little elephant's glade! |
| `uhu.sticker.chapter_elephant.name` | Little elephant's glade |
| `uhu.sticker.chapter_fox.fact` | Foxes hear a mouse squeak from far away. |
| `uhu.sticker.chapter_fox.hint` | Play every stone on the Fox's glade! |
| `uhu.sticker.chapter_fox.name` | Fox's glade |
| `uhu.sticker.chapter_lion.fact` | Lions love long naps in the warm sun. |
| `uhu.sticker.chapter_lion.hint` | Play every stone on the Lion's glade! |
| `uhu.sticker.chapter_lion.name` | Lion's glade |
| `uhu.sticker.chapter_pony.fact` | Ponies grow thick, fluffy coats for cold winters. |
| `uhu.sticker.chapter_pony.hint` | Play every stone on the Pony's glade! |
| `uhu.sticker.chapter_pony.name` | Pony's glade |
| `uhu.sticker.chapter_special.fact` | Real beavers build their houses from sticks and mud. |
| `uhu.sticker.chapter_special.hint` | Play every stone on the Special moves glade! |
| `uhu.sticker.chapter_special.name` | Beaver's house |
| `uhu.sticker.chapter_start.fact` | Every great player once played a first game. |
| `uhu.sticker.chapter_start.hint` | Play every stone on the First game glade! |
| `uhu.sticker.chapter_start.name` | Ready to play |
| `uhu.sticker.chapter_values.fact` | Carrots grow under the ground. Only the leaves peek out. |
| `uhu.sticker.chapter_values.hint` | Play every stone on the Carrot glade! |
| `uhu.sticker.chapter_values.name` | Carrot glade |
| `uhu.sticker.elephant.fact` | Elephants say hello with their trunks. |
| `uhu.sticker.elephant.hint` | Look for the Little elephant in the mini-games! |
| `uhu.sticker.elephant.name` | Little elephant |
| `uhu.sticker.fox.fact` | A fluffy tail keeps the Fox warm, like a blanket. |
| `uhu.sticker.fox.hint` | Win a Bunny race, and the Fox will come! |
| `uhu.sticker.fox.name` | Fox |
| `uhu.sticker.game_bunny_battle.fact` | A Bunny at the far edge can become a Fox! |
| `uhu.sticker.game_bunny_battle.hint` | Play every Bunny race to find this one! |
| `uhu.sticker.game_collect_carrots.fact` | Carrots can be orange, yellow and even purple! |
| `uhu.sticker.game_collect_carrots.hint` | Play every carrot game to find this one! |
| `uhu.sticker.game_count_threats.fact` | Clever players look around before every move. |
| `uhu.sticker.game_count_threats.hint` | Count the dangers in every game! |
| `uhu.sticker.game_hide_lion.fact` | In chess, the whole team takes care of the Lion. |
| `uhu.sticker.game_hide_lion.hint` | Help the Lion hide in every game! |
| `uhu.sticker.game_mate_in_one.fact` | Checkmate means the Lion has nowhere to hide. |
| `uhu.sticker.game_mate_in_one.hint` | Find the winning move in every game! |
| `uhu.sticker.game_mate_in_two.fact` | Good players also think about the other team's move. |
| `uhu.sticker.game_mate_in_two.hint` | Win in two moves in every game! |
| `uhu.sticker.game_where_can_go.fact` | Every animal has its own way of walking. |
| `uhu.sticker.game_where_can_go.hint` | Find where the animals can go in every game! |
| `uhu.sticker.hedgehog.fact` | A hedgehog can curl up into a prickly ball. |
| `uhu.sticker.hedgehog.hint` | Win a game with the Hedgehog to meet him here! |
| `uhu.sticker.hedgehog.name` | Hedgehog |
| `uhu.sticker.leaf.hint` | Play today's quests, and new leaves will fly in! |
| `uhu.sticker.leaf_1.fact` | Birch trees wear white bark. |
| `uhu.sticker.leaf_1.name` | Birch leaf |
| `uhu.sticker.leaf_10.fact` | Frogs love to rest on water lily leaves. |
| `uhu.sticker.leaf_10.name` | Water lily leaf |
| `uhu.sticker.leaf_11.fact` | Chestnuts grow up in green, prickly coats. |
| `uhu.sticker.leaf_11.name` | Chestnut leaf |
| `uhu.sticker.leaf_12.fact` | Ginkgo trees were here when dinosaurs lived! |
| `uhu.sticker.leaf_12.name` | Ginkgo leaf |
| `uhu.sticker.leaf_2.fact` | Acorns grow on oak trees. Squirrels love them! |
| `uhu.sticker.leaf_2.name` | Oak leaf |
| `uhu.sticker.leaf_3.fact` | Maple leaves turn red and gold in autumn. |
| `uhu.sticker.leaf_3.name` | Maple leaf |
| `uhu.sticker.leaf_4.fact` | Clover has three little leaves, and sometimes four! |
| `uhu.sticker.leaf_4.name` | Clover leaf |
| `uhu.sticker.leaf_5.fact` | Willow branches hang down like long hair. |
| `uhu.sticker.leaf_5.name` | Willow leaf |
| `uhu.sticker.leaf_6.fact` | Aspen leaves tremble in the softest wind. |
| `uhu.sticker.leaf_6.name` | Aspen leaf |
| `uhu.sticker.leaf_7.fact` | Birds love the red berries of the rowan tree. |
| `uhu.sticker.leaf_7.name` | Rowan leaf |
| `uhu.sticker.leaf_8.fact` | Baby fern leaves curl up like little snails. |
| `uhu.sticker.leaf_8.name` | Fern leaf |
| `uhu.sticker.leaf_9.fact` | Bees make sweet honey from linden flowers. |
| `uhu.sticker.leaf_9.name` | Linden leaf |
| `uhu.sticker.lion.fact` | You can hear a lion's roar from very far away. |
| `uhu.sticker.lion.hint` | Help the Lion hide in the mini-games! |
| `uhu.sticker.lion.name` | Lion |
| `uhu.sticker.pony.fact` | Ponies can sleep standing up! |
| `uhu.sticker.pony.hint` | Look for the Pony in the mini-games! |
| `uhu.sticker.pony.name` | Pony |
| `uhu.sticker.wolf.fact` | Wolves live in families and sing together at night. |
| `uhu.sticker.wolf.hint` | Win a game with the Wolf to meet him here! |
| `uhu.sticker.wolf.name` | Wolf |
| `uhu.theme.common.hint` | Collect more stars, and this board will be yours! |
| `uhu.theme.meadow.name` | Sunny meadow |
| `uhu.theme.swamp.name` | Green swamp |
| `uhu.theme.winter.name` | Snowy forest |
