# UX spec — Parent zone, child profile, screen time, bedtime (Stage 7)

Status: ready for implementation · Owner: ux-designer · Consumers: flutter-developer, localization-specialist, qa-engineer, security-privacy-reviewer
Related: DECISIONS D-027 (binding), D-020, D-024, D-026 · PROJECT_BRIEF §2, §3.6, §3.7, §8 · CLAUDE.md §3 · map.md · lesson.md · rewards.md
Visual reference: the owner's frames "Create a profile", "Parent gate", "Parent dashboard", "Learning progress", "Manage child
profile", "Language & accessibility", "Screen-time limits", "End of play time". D-027 wins where they differ; see §13.

## 1. Purpose and rules

A grown-up sees what the child has played, changes settings and sets a daily limit. The child meets only
one new thing: the bedtime screen, which is a kind end of the day and never a punishment.

- The parent zone is for adults: text, no voice, no Repeat button. It looks the same in both age modes.
- No comparison with other children, no grades, no words such as "weak", "behind", "failed", "only".
- **The child never sees a number about time**: no countdown, warning, clock or bar, anywhere.
- Every choice is saved at once. There is no Save button in the zone (the frames have one).
- The nickname is shown, never spoken. It is never passed to `VoiceService` and never logged.

| Route | Screen | Top-left button | System back |
|---|---|---|---|
| `/grown-ups` | Gate, then zone home | house → map | map |
| `/grown-ups/progress` | Progress (§4) | back arrow → zone home | zone home |
| `/grown-ups/profile` | Child profile (§5) | back arrow → zone home | zone home |
| `/grown-ups/settings` | Settings (§6) | back arrow → zone home | zone home |
| `/grown-ups/time` | Time limit (§7) | back arrow → zone home | zone home |
| `/grown-ups/data` | Data and licenses (§8) | back arrow → zone home | zone home |
| `/bedtime` | Bedtime (§9) | none, its place stays empty | leaves the app |

When today's limit has been reached, "→ map" means "→ bedtime" (§10).

## 2. The gate

### 2.1 One gate, one visit

- The gate guards the whole zone. Once passed, the grown-up moves between all sub-screens without
  another question. Deleting the data asks for a confirmation (§8), not for the gate again.
- **The gate closes when:**
  1. the zone is left (house or back from the zone home), or
  2. the app is hidden (home gesture, app switcher to another app, screen lock: `onHide`).
  The notification shade, a system dialog and the keyboard (`inactive`) do not close it.
- Closing removes everything above the gate: sub-screen, dialog, keyboard and the license page. Nothing of the
  zone may be visible in the first frame after the app returns. A nickname being typed is saved first (§5.2).
- After the gate is passed again, the zone home opens, not the sub-screen that was open before.
- Opening a sub-route directly while the gate is closed shows the gate, then the zone home.
- **Language of the visit:** the language picked by the links on the gate stays for the whole zone during this
  visit, also in dialogs and on the license page. It does not change the child's language. Otherwise a
  grown-up who cannot read the child's language would be lost after the gate. Picking a language in §6
  ends this and the zone then uses the app's language.

### 2.2 Pause after three misses

| State | What is shown |
|---|---|
| Miss 1, 2 | as today: `gateRetry` and another number |
| Miss 3 | the pause, 30 s |
| Pause | Same place and size as the hold button: a 128 pt `sage` disc, 2 pt `cardEdge`, with the dozing Uhu (88). Text `gatePause`, 18 pt w600 `inkSoft`. House and language links work |
| After 30 s | the hold step appears by itself, with a 150 ms fade |

- No number, ring or bar shows how long is left.
- Misses are counted for the app, not for one opening of the gate, so leaving after two misses does not give three
  new ones. The count returns to zero after a correct answer and after a pause.
- The pause uses a monotonic clock and goes on while the gate is closed. Opening the gate during the
  pause shows the pause. It need not survive an app restart.
- Voice on opening is always `uhu.gate.grown_up`, also in the pause. The pause itself has no line and
  no error sound.
- Screen reader: the pause text is announced once; when the hold step returns, its label is announced.

## 3. Zone home

Background `cream`, content column max 460 pt, centred, side margin 20, vertical scroll. Title row as
today: house 64 pt, `grownUpsTitle`, empty space of equal width on the right. No frame icon of a lock: the zone is open.

**Order**
1. Only if today's limit has been reached: the **Today card** of §7.2 with its buttons, so that the usual
   reason to come here needs one tap after the gate.
2. Five row cards, gap 10:

| Card | Icon (Material rounded) | Title | Second line |
|---|---|---|---|
| Progress | `insights` | `zoneProgress` | `zoneProgressDetail`: levels completed and time today; nothing played: `progressEmptyShort` |
| Child profile | the child's animal, 40 pt (none: `face`) | nickname, or `zoneProfile` | age mode, e.g. "Ages 6–10" |
| Settings | `translate` | `zoneSettings` | the language's own name |
| Time limit | `bedtime` | `zoneTime` | `zoneTimeDetail`, `timeNoLimit`, or `timeLifted` |
| Data and licenses | `shield` | `zoneData` | none |

**Row card:** at least 72 pt high, radius 18, fill `bubble`, 1.5 pt `cardEdge`, padding 12; icon tile 48 pt, radius 14,
`sage`, glyph 26 `ink`; title 18 pt w800 `ink`; second line 15 pt w600 `inkSoft`; chevron 24 `inkSoft`. The whole card
is one button. With a nickname the profile card's screen-reader label starts with `zoneProfile`.

- The icons are the language-free way around: `translate` must stay visible without scrolling at 320×568
  and text size 1.0 when the Today card is not shown.
- Loading: cards appear at once with their titles, second lines fill in. No spinner.
- Second line cannot be read: it is left out. The card still opens.

**Not shown until they work** (D-027): subscription, restore, sign-in, support links, music. The privacy policy is shown since Stage 11 as an in-app page (§8), without links. No
"coming soon" rows.

## 4. Progress

### 4.1 What counts

Only results of the **current age mode** whose content exists in the app:

- **Level** = a lesson, a mini-game level or a computer opponent (6–10) with at least one stored completion.
  Daily quests are not levels.
- **Stars** = the sum of best stars of those levels.
- If results of the other mode exist too, a line at the end says so (`progressOtherMode`).

### 4.2 Layout, top to bottom

| Block | Content |
|---|---|
| Two tiles side by side, at least 88 pt high, `sage`, radius 18 | number 28 pt w800 + label 15 pt w600: `progressLevels`, `progressStars` (with a `starFill` star, ink outline) |
| `progressPractice` heading | up to three topics (§4.3) or a sentence |
| `progressTopics` heading | all topics that have at least one completed level, in content order: name left, `progressTopicCount` "2 of 3" right |
| `progressTime` heading | seven rows (§4.4) |
| `progressOtherMode` | only if it applies, 15 pt `inkSoft` |

Topic names: a chapter's `titleVoiceKey` text; a mini-game's `titleVoiceKey` text without its final "!"; all
opponents together are one topic, `albumGroupRivals`. Rows are text, not buttons: opening a lesson from here
would leave the zone. Rows are separated by 1 pt `cardEdge` lines, at least 48 pt high.

### 4.3 Rule for "Good to practice"

`attempts` is the number of **completions**, and only the best stars are stored.

1. Take every completed level of the current mode. Give it points:

| Best stars | Attempts | Points |
|---|---|---|
| 1 | any | 2 |
| 2 | 2 or more | 1 |
| 2 | 1 | 0 |
| 3 | any | 0 |

2. Group levels by topic (chapter or mini-game) and add the points.
3. Show topics with at least 1 point, most points first; equal points: content order. **At most three.**

- **Three stars are never flagged, whatever the attempts.** Many completions with three stars mean that the
  child likes the level. "Many attempts" (D-027) counts only when the best result stayed at two stars.
- A level the child has not finished is not a topic to practice: nothing is known about it.
- Opponents always store three stars and therefore never appear.
- Example: Bunny 1★ and 2★/3 attempts = 3 points; Beaver 2★/1 = 0; Hide the Lion 2★/2 = 1. Shown: The Bunny,
  Hide the Lion.

| Situation | Shown instead of topics |
|---|---|
| 6–10, levels completed, no topic with points | `progressPracticeNone` |
| **3–5 mode, always** | `progressPracticeToddler`. Every completion gives three stars there (D-018), so the data cannot tell what is hard, and the app must not pretend to know |

Under topics: `progressPracticeHint`, one calm sentence that playing again helps. No star values and no
attempt numbers are shown next to a topic.

### 4.4 Time

- Seven rows, today first, then back six calendar days: day name (`progressToday`, else the weekday from `intl`),
  a bar 10 pt high in `playGreen` on `sage`, and the time.
- The bar's full width = the longest of the seven days, but at least 30 minutes. No limit line.
- Above the rows: `progressWeekTotal` with the sum of the seven days, today included. Sum the seconds first, then
  round down to minutes.
- Text: 0 s → "–" (screen reader: `timeNone`); under 60 s → `timeUnderMinute`; under 1 h → `timeMinutes`; else
  `timeHoursMinutes`. Extra time played after the limit is included. No praise or blame, no arrows, no average.
- Above text size 1.3 the bars are left out: the numbers say the same.

### 4.5 States

| State | Behaviour |
|---|---|
| **New child** (no level in this mode) | Uhu 96, `progressEmptyTitle` 22 pt w800, `progressEmptyText` 17 pt w600. No zero tiles, no topics. The time block follows if any of the seven days is above 0 |
| Loading | title at once; after 300 ms the thinking Uhu |
| Error | Uhu 96, `zoneLoadError`, button `retryButtonLabel`. Never show zeros for data that could not be read |

## 5. Child profile

Order: nickname, animal, age mode. Headings are `ChoiceHeading`.

### 5.1 Nickname field

| | |
|---|---|
| Field | at least 56 pt high, `bubble`, radius 14, 2 pt `inkSoft` border, focused 3 pt `playGreen`; text 20 pt w700 `ink` |
| Label | `profileNickname` above the field, always visible |
| Empty | the field is empty; inside it `profileNicknameNone` in `inkSoft`. No sample name, no request to fill it in |
| Help, below | `profileNicknameHelp`, 15 pt w600 `inkSoft`. In 3–5 mode followed by `profileNicknameToddler` |
| Clear | 48 pt button with a cross, only when there is text; no confirmation |

### 5.2 Input

- **At most 12 characters** as a person counts them (grapheme clusters). An empty nickname is fine.
- **Allowed:** letters of every alphabet with their marks, space, hyphen, apostrophe (' and ’). **Not
  allowed:** digits, emoji, other signs, line breaks. Without digits nobody stores a birth year or a phone number.
- Other characters are not entered; pasted text is cleaned and cut to 12. While an input method composes a
  letter, checks wait until it is done. When something was not accepted, the help text turns `ink` until
  the next accepted character and is announced once. No red, no error sound.
- On saving: spaces at the ends are removed and several spaces become one; a text without any letter is saved as empty.
- **Saved** on Done, when the field loses focus, when the screen is left and when the app is hidden.
- **Keyboard:** plain text, capital first letters, Done button. No autofocus. Off: autocorrect,
  suggestions, autofill, personalised learning. The field must stay above the keyboard at 320×568; a
  tap outside closes the keyboard.

### 5.3 Where the child sees it

| Place | 6–10 | 3–5 |
|---|---|---|
| Album and wardrobe, Uhu row | second line under the title: the nickname alone, 16 pt w700 `inkSoft`. While a hint bubble is shown, both lines give way to it | not shown |
| Bedtime screen | `bedtimeSeeYouName` (§9.2) | not shown |
| Everywhere else | not shown | not shown |

- 3–5 mode has no text, so the nickname appears nowhere there; the animal is the child's sign. It is kept and
  appears when the mode changes to 6–10.
- The nickname always stands alone or as an address ("See you soon, Nika!"), because names cannot be
  inflected in ru and az ("Ника's album" is impossible).
- The map, boards and reward screens stay as they are: their places are tuned for 320 pt and the child's animal
  is already on Continue.
- Not set: exactly today's layout, without an empty line.
- A screen reader may read it like any visible text; this is the device's own tool, not Uhu's voice.

### 5.4 Animal and age mode

- `AnimalChoice` and `AgeChoice`, unchanged in behaviour. No animal chosen: no card is marked.
- Under the age cards: `profileAgeHelp` (results of both modes are kept). The change works at once, without
  a question, because it loses nothing.
- If saving fails, the mark goes back to the saved choice and `zoneSaveError` appears above the first
  heading (`liveRegion`) until the next successful change.

## 6. Settings (language, sound, board)

1. `setupLanguage` heading, `LanguageChoice`. The whole zone changes at once.
   If voice is on, Uhu says a sample: `uhu.common.praise.5` in the new language. If that line turns out not to be
   audible, `settingsVoiceMissing` appears under the cards. It offers no link and installs nothing (D-020).
2. `settingsSound` heading and two switch rows in one `bubble` card:

| Row | Text | When switched on | When switched off |
|---|---|---|---|
| Sounds | `settingsSounds` + `settingsSoundsHelp` (also vibration, because one setting gates both) | plays `lessonFound` + light haptic | silent at once |
| Uhu's voice, 6–10 | `settingsVoice` + `settingsVoiceHelp` | Uhu says `uhu.common.praise.5` | the current line stops |
| Uhu's voice, **3–5** | `settingsVoice` + `settingsVoiceToddler` | **no switch**: the word `settingsAlwaysOn` with a check icon stands in its place | — |

3. **6–10 only** (D-037): `settingsBoard` heading and one switch row in its own card, `settingsCoordinates` +
   `settingsCoordinatesHelp`. On by default. `uiTap` + light haptic both ways.

- Why no voice switch in 3–5: there is no text in that mode, so without the voice the child would have no instructions at
  all. The row says so in one sentence. A grey switch would look broken and is harder to read.
- If voice was off in 6–10 and the mode becomes 3–5, the voice is on. The stored choice stays and applies again
  in 6–10.
- **6–10 with voice off:** each line is shown as text where the screen has a bubble, even if subtitles are off.
  The ear button stays in its place and shows the text again. Screens without a bubble work without the line.
- Row: at least 64 pt high, the whole row is the switch. On: track `playGreen`, thumb `bubble` with a check.
  Off: track `bubble`, 2 pt border and thumb `inkSoft`. The state is readable without color.
- No row for music, vibration or reduced motion. The app follows the device's "reduce motion".

## 7. Time limit

### 7.1 Choice

- Text `timeHelp`, 17 pt w600 `inkSoft`: what counts and what happens at the end, in plain words.
- Five `ChoiceCard`s, one per row, at least 56 pt: `timeNoLimit` (default), 15, 30, 45, 60 (`timeOption`).
  Saved at once. A tap on the chosen card changes nothing.
- A newly chosen limit counts for today from zero extras: today's extra minutes and a lifted limit are cleared.
  If the child has already played that long, the Today card says so and the bedtime screen comes when the zone is left.
- Choosing `timeNoLimit` removes the Today card.

### 7.2 Today card

Above the choices whenever a limit is set; also at the top of the zone home when the limit has been reached.
`sage`, radius 18, padding 16. Heading 18 pt w800, details 17 pt w600.

| State | Heading | Details | Buttons |
|---|---|---|---|
| Time left | `timeTodayLeft` | `timeTodayPlayed` | `timeAdd15`, `timeLift` |
| **Reached** | `timeTodayUp` | `timeTodayPlayed` | `timeAdd15` (main, `playGreen`), `timeLift` |
| Lifted | `timeLifted` | `timeLiftedHelp` | `timeUseAgain` |

- **Add 15 minutes** when time is left: 15 more. **When the limit has been reached: 15 full minutes from now**, not 15 minus what
  was played after the limit. Stored extra = (seconds used − limit, rounded up to minutes) + 15.
  Pressing it again adds 15 more each time.
- Minutes left are rounded up, so "0 min left" is never shown.
- After a button the card shows its new state, which is also the confirmation (`liveRegion`). The grown-up stays
  in the zone; the house then leads to the map.
- **Lift for today** ends at midnight; the limit itself stays chosen. `timeUseAgain` takes the lift back; the
  extra minutes given before are kept.
- The numbers update when the screen opens and on every change. No running clock: time in the zone does not count.
- Buttons are at least 56 pt high, under each other, full width. Secondary: `bubble` fill, 2 pt `inkSoft` border.
- If saving fails: the old state stays and `zoneSaveError` appears in the card.
- If usage cannot be read: the choices work, the Today card is left out.

## 8. Data and licenses

1. `dataAbout`, 17 pt w600: what is stored and where. It must stay true: results with times, days and play time,
   settings, nickname; on this device and possibly in the family's own device backup; no account, no advertising.
2. Row card `dataPrivacy` (Stage 11) → the Privacy page (`privacy_screen.dart`): the parents' version of `docs/PRIVACY_POLICY_DRAFT.md`, sectioned headings marked as headers for screen readers, plain text only, no links. The contact section appears only when `kContactEmail` is set. It opens in the zone's own navigator, so it stays behind the gate.
3. Row card `dataLicenses` → the licenses page (`licenses_screen.dart`): one row card without an icon per package (name, number of licenses), in alphabetical order; a tap opens the package's license texts, 15 pt, a line between two licenses. The usual zone frame with a back arrow on both. Long names go on in the next line after `_` and `-`. If loading fails: `zoneLoadError` and `retryButtonLabel`. Addresses in license texts are not links. Both pages open in the zone's own navigator, behind the gate.
4. 24 pt lower, alone: button `dataDelete`, `bubble` fill, 2 pt border and text #9B2F23, trash icon. At least 56 pt high.

**Delete, step by step**

| Step | Shown |
|---|---|
| 1 Confirm | Modal dialog: `deleteTitle`, `deleteText`, then `deleteCancel` (main button, first in order and focus) and `deleteConfirm` (#9B2F23 fill, white text, trash icon). Back or a tap outside = cancel. Both buttons ignore taps for the first 400 ms |
| 2 Working | the same dialog: thinking Uhu 72, `deleteWorking`. Back does nothing; no buttons |
| 3 Done | `deleteDoneTitle`, `deleteDoneText`, one button `deleteDoneButton` → `/welcome` |
| Failure | `deleteErrorTitle`, `deleteErrorText`, buttons `retryButtonLabel` and `deleteErrorClose` |

- Intent of the words: exact and calm. They name what disappears, say that it cannot be undone and mention device
  backups. No emotional appeal ("Uhu will miss you") and no extra questions.
- **Result:** as on a new installation. Also cleared in memory: unfinished games, album "new" marks, sound choices,
  limit, time used. Language follows the device. The gate is closed. Only the gate pause (§2.2) stays.
- The app is hidden during step 2: the deletion goes on. On return: finished → `/welcome`; failed → the gate.
- Failure must never say that something was deleted when that is not certain. It names the sure way: delete the app from the device.
  After a failure the app keeps working with what is there.

## 9. Bedtime screen (`/bedtime`)

### 9.1 Picture

The forest rests; nobody is sad and nothing is closed. It is a soft dusk, not a dark night. The same art
in both modes, full screen, drawn with existing shapes (placeholder, D-012):

| Part | Drawing |
|---|---|
| Sky | flat #35506A, 12 small `starFill` dots r 2–3 that do not twinkle. No moon: it is the Moon team's sign |
| Hill | a wide arc, #47684F, lower 45 % of the scene; two firs and one broadleaf tree from `forest_art.dart`, mixed 35 % with the sky color |
| Uhu | on a branch, upper third, centre. 3–5: 112 (tablet 144); 6–10: 96 (tablet 128) |
| Animals | all six Sun animals close together on a leaf-green blanket (#7DB55B, 2 pt ink edge). The child's animal in front, 112 (tablet 160); the others behind, 64 (tablet 96). No animal chosen: the bunny in front |
| Asleep | eyes are closed arcs: 3 units wide, 8 long, bending down, in `pieceOutline`, at the places of `shape.eyes`. One `ZzzPainter` above the front animal, in `cream` |

No costumes and no hats in bed. Team badges stay visible. Builder note: `AnimalPiece` needs an `asleep` option, `ZzzPainter` a color.

### 9.2 Layout

| Zone | 3–5 | 6–10 |
|---|---|---|
| `BoardTopBar`, `showHome: false` | 64 pt | 48 pt |
| – left | empty: there is no other place to go, and a house that does nothing would confuse | the same |
| – **centre: grown-ups** | the map's button, same icon and place, 64 pt | 48 pt |
| – right: ear | 64 pt | 48 pt |
| Scene | all the rest | the rest, at least 240 pt |
| Text, centred on the hill | **none** | `bedtimeTitle` 28 pt w800, under it `bedtimeSeeYou` or `bedtimeSeeYouName` 18 pt w600, in `cream` |

- 320×568: scene animals shrink to 88 / 52, Uhu to 80, nothing overlaps or is cut. Tablets: scene max 720 pt wide, the sky fills the screen.
- No main button. The frame's "Goodnight, Uhu" would lead nowhere: an app cannot close itself on iOS.
- The grown-ups button is not explained, pointed at or animated, and nothing tells the child to ask for more time.

### 9.3 Voice and touch

| Event | Result |
|---|---|
| Screen opens from a menu, after a finished activity, or at app start | `mapSleeping` once, then `uhu.bedtime.sleepy` |
| Screen opens because an activity was interrupted (§10.3) | `uhu.bedtime.played`, or `uhu.bedtime.game_waits` for an unfinished game |
| Line ends | Uhu closes his eyes (`dozing`). No idle prompts, ever |
| Ear, or tap on Uhu | Uhu opens his eyes and repeats the line of this opening |
| Tap on an animal or elsewhere | `mapSleeping` + selection haptic; the animal breathes in once (scale 1.04, 300 ms). Always the same: nothing to play with, but every touch is answered |
| Grown-ups button | `uiTap`, light haptic, `/grown-ups` (gate). Its house leads back here while the limit is reached |
| Back from the gate, limit still reached | the screen is silent, Uhu dozes; the ear works |
| App hidden and opened again | `uhu.bedtime.sleepy` once |

- **System back** leaves the app, as on the map. It never opens the map or the closed level.
- No voice available, or voice off (6–10): the picture tells it; 6–10 also has the text. Uhu does not point.
- The words are spoken at any hour of the day, so nothing says "night" or "tomorrow".
- The device may lock its screen as usual.

### 9.4 What ends it

| What happens | Result |
|---|---|
| 15 minutes added, limit lifted, raised or removed | the house in the zone leads to the map. No trace of the bedtime screen |
| Limit changed but still reached | the house leads back to bedtime |
| **New day, app was hidden** | on return the map opens directly, with its normal greeting |
| **New day at midnight while the screen is open** | nothing lights up or speaks by itself. The next touch anywhere opens the map |
| Language or age mode changed | the next showing uses them |
| App restarted on the same day | bedtime opens first; the map is not seen for a moment |

### 9.5 Motion and reduced motion

| | Normal | Reduced motion |
|---|---|---|
| Entry | the old screen fades into dusk, 600 ms | fade 200 ms |
| Breathing | front animal scales 1.00 ↔ 1.02 over 4 s; stops after 30 s | still |
| Uhu speaks | his usual bob | still, sound arcs only |
| Touch on an animal | one breath | its outline turns `cream` for 300 ms |
| Leaving for the map | fade 300 ms | fade 200 ms |

### 9.6 Screen reader

- On opening, focus goes to one heading: `bedtimeSemantics`. In 3–5 mode it is spoken only by the screen reader.
- Order: heading, grown-ups, ear (the bar as on every screen, left to right). The scene is one image without a label; animals are not separate buttons. Uhu's voice and the
  announcement must not overlap: the line starts 1.5 s later when a screen reader is on.
- A new day: activating any element, or a double tap on the heading, opens the map.

## 10. When the limit is reached during play

### 10.1 What counts as time

Foreground time on every child screen, menus and activities. Not counted: first launch, gate, parent zone, bedtime.
Two limits follow from the seconds used today:

- **Reached:** used ≥ limit + extra. Menus close, a running activity goes on.
- **Latest end:** used ≥ limit + extra + 10 minutes. The activity is interrupted.

The ten minutes are played minutes: they stand still while the app is hidden, and a child who returns on the same
day may still finish. A new day clears both. If screen-time data cannot be read or saved, there is no limit: an error must never shut a child out.

### 10.2 What is an activity and when has it ended

**Menus** (bedtime at once): map, mini-games hub, opponent list, album, sticker, wardrobe, `/daily` introduction, and loading or
error screens of a level. "At once" = when no finger is on the screen; Uhu's line fades out.

| Activity | Runs from | Counts as ended | Does **not** count as ended |
|---|---|---|---|
| **Lesson** | the lesson opens (its introduction is part of it) | Map, Next or Replay on the reward screen; house or back during the lesson | a solved task; the last task solved; the reward appearing |
| **Mini-game** | the level opens | Games or Replay on the reward screen; house or back during the level | a soft retry; the win itself; the reward appearing |
| **Daily quest** | `/daily/play` opens | Map, Replay or Album on the reward screen; house or back during the level | the same as for a mini-game |
| **Game against the computer** | the board opens | house or Restart on the end overlay; a **confirmed** restart during the game; house or back during the game | checkmate or draw; the overlay appearing; undo, hint, the restart question |

- The bedtime screen **replaces** the screen that the button would open, so the map or the next level is not seen for a moment.
- **The reward screen is always seen in full:** stars, stickers, costumes and Uhu's praise play as usual. There is no
  automatic step from the reward to bedtime; the child presses the button (the latest end of §10.3 still applies).
- **No broken promises:** if the limit is already reached when the reward or the end overlay appears, only its
  **house** button is shown, centred, as the main button, and the lines `lesson.choose`, `lesson.to_map` and
  `lesson.again` are left out. Album is left out too; new stickers stay marked as new.
- If the limit is reached while those buttons are already visible, nothing changes on the screen. Any of them leads to bedtime.
- Results are saved before the reward appears, as today. The stars that fly on the map are shown on the next visit to it.

### 10.3 The interruption after ten minutes

The app looks for a good moment and does not cut into a movement:

1. **From minute 9** after the limit, the first natural pause is used:
   - lesson: a task is solved, its praise has ended, and another task would follow;
   - mini-game, daily quest: a soft retry, or 3 s without a touch and without movement on the board;
   - game: the opponent has answered and nothing moves, or 3 s without a touch on the child's turn.
2. **At minute 10** without such a pause: input stops, a piece held by a finger goes home without a mistake, a
   running move animation (under 1 s) ends, an opponent's reply is dropped. Then bedtime.
3. **A win comes first.** If the win has happened, its reward is shown until stars, new rewards and
   praise are done, plus 5 s, at most 20 s in all. Then bedtime, without a press. This is the only case that may go past ten minutes.

- The screen fades into dusk and Uhu is already there with a line that looks back at the play, not at a rule.
  No dialog, no "time is up", no error or check sound, no haptic.
- Nothing is counted against the child: no star is lost, no mistake or attempt is stored.
- **What is kept:** all earlier results; a full game as in "leaving". An unfinished lesson, mini-game or
  quest starts from its beginning next time, as after leaving it today; the quest stays available until the day ends.
- `uhu.bedtime.game_waits` promises that the game waits. Unfinished games live only in memory today, and after bedtime the app
  is usually closed. **So the moves of unfinished games must be stored on the device** (opponent and UCI list, one per
  opponent) and deleted by "Delete all data". If this is not built, use `uhu.bedtime.played` here too.

## 11. Sizes, text and accessibility

**Screens**

| | Rule |
|---|---|
| 320×568 | one column, margin 20; every screen of the zone scrolls; nothing is fixed at the bottom |
| Phones | column = screen − 40 |
| ≥ 600 pt | column max 460, centred; dialogs max 400; no second pane |
| Landscape (tablet split view) | the same column, scrolling |

**Text size 200 %.** All text of the zone, gate, dialogs and bedtime scales fully to 2.0 (it is not clamped to 1.5 as in
child screens, so `WideButton` needs an option for this). Rules:

- Nothing is cut or shrunk, no ellipsis; rows, cards and buttons grow in height.
- Screen title: up to two lines; the top bar grows.
- Progress tiles go under each other when a label does not fit in two lines; time rows put the time under the day.
- `AnimalChoice` changes to one column when any visible name would break inside a word (measured, as in rewards.md §4.1).
- Switch rows: the switch moves under the text above 1.5.
- `ChoiceCard`: 32 pt free on the right and left of the text, so the check mark never covers it.
- Gate: the column scrolls; the keypad keys stay 60 pt high.
- Bedtime 6–10: the scene shrinks to 180 pt first, then the screen scrolls. The top bar stays.

**Touch:** ≥ 48×48 pt in the zone, ≥ 64×64 pt on the gate's house and for everything on bedtime in 3–5 mode. At least 8 pt
between neighbours. Nothing needs a drag, a long press or a fast tap; the 3 s hold has its screen-reader way (D-024).

**Contrast** (WCAG)

| Pair | Ratio | Needed |
|---|---|---|
| `ink` on cream / sage / gold | 11.3 / 9.7 / 8.4 | 4.5 |
| `inkSoft` on cream / sage / gold | 6.4 / 5.5 / 4.8 | 4.5 |
| White or cream on `playGreen` | 7.8 or more | 4.5 |
| #9B2F23 on cream; white on #9B2F23 | 7.2; 7.4 | 4.5 |
| `playGreen` bar on sage | 6.7 | 3 |
| `cream` on dusk sky #35506A / hill #47684F | 8.1 / 6.0 | 4.5 |
| `sage` round buttons on dusk sky | 6.9 | 3 |

Chosen, on, reached and destructive are never shown by color alone: check mark, thumb position, words, trash icon.

**Screen reader:** screen titles and group titles are headers. Choices are single-choice groups. A time row reads as one sentence ("Monday, 25 min");
bars are silent. Dialogs keep focus inside and return it to the button that opened them. Saved changes are announced
by the new state of the control, errors by `liveRegion`.

**Sound and haptics in the zone:** buttons and choices `uiTap` + light haptic, if sounds are on. No new sound files in this stage.

## 12. Texts

Adults are addressed formally (ru "вы", az "siz"), the child informally. Numbers need ICU plurals (GLOSSARY §5).

### 12.1 ARB strings to reuse

`grownUpsTitle`, `grownUpsAnimal`, `gateHoldText`, `gateHoldButton`, `gateTypeText`, `gateRetry`, `gateErase`, `setupLanguage`, `setupAge`,
`setupAgeToddlerHint`, `setupAgeJuniorHint`, `setupBack`, `playgroundAgeToddler`, `playgroundAgeJunior`, `languageAz/Ru/En`, `lessonBackToMap`,
`repeatButtonLabel`, `retryButtonLabel`, `albumGroupRivals`, the `piece…` names.

### 12.2 New ARB strings

| Key | English | Context |
|---|---|---|
| `gatePause` | Let’s take a short break. You can try again in half a minute. | gate pause after three misses; may be seen by a child, so no blame |
| `zoneProgress` | Progress | card and screen title |
| `zoneProgressDetail` | {levels, plural, =1{1 level} other{{levels} levels}} · today {time} | card, second line; {time} is one of the `time…` values |
| `zoneProfile` | Child profile | card and screen title |
| `zoneSettings` | Settings | card and screen title |
| `settingsBoard` | Board | heading, 6–10 only |
| `settingsCoordinates` | Letters and numbers | switch |
| `settingsCoordinatesHelp` | On the edge of the board in games, mini-games and daily quests. Lessons show them when needed. | second line of the switch |
| `zoneTime` | Time limit | card and screen title |
| `zoneTimeDetail` | {minutes} minutes a day | card, second line when a limit is set |
| `zoneData` | Data and licenses | card and screen title |
| `zoneLoadError` | This could not be loaded. | a screen of the zone cannot read its data |
| `zoneSaveError` | This change was not saved. Please try again. | a choice went back to the saved one |
| `progressLevels` | {count, plural, =1{level completed} other{levels completed}} | tile label; the number stands above it |
| `progressStars` | {count, plural, =1{star} other{stars}} | tile label |
| `progressPractice` | Good to practice | heading |
| `progressPracticeHint` | Playing these again together can help. | under the topics |
| `progressPracticeNone` | Nothing needs extra practice right now. | 6–10, no topic found |
| `progressPracticeToddler` | At ages 3–5 every finished level earns three stars. Play again whatever your child enjoys. | 3–5, instead of topics |
| `progressTopics` | Topics | heading |
| `progressTopicCount` | {done} of {total} | completed levels of a topic |
| `progressTopicLabel` | {topic}: {done} of {total} levels completed | screen reader |
| `progressTime` | Play time | heading |
| `progressToday` | Today | first time row |
| `progressWeekTotal` | Last 7 days: {time} | above the rows |
| `progressOtherMode` | Shown: {mode}. Results from the other age mode are kept. | {mode} = "Ages 6–10" |
| `progressEmptyShort` | Nothing played yet | card, second line |
| `progressEmptyTitle` | The path is just beginning | new child |
| `progressEmptyText` | When your child finishes the first level, you will see it here. | new child |
| `timeNone` | no play time | screen reader, for "–" |
| `timeUnderMinute` | under 1 min | duration |
| `timeMinutes` | {minutes} min | duration, short form |
| `timeHoursMinutes` | {hours} h {minutes} min | duration, short form |
| `profileNickname` | Nickname (optional) | field label |
| `profileNicknameNone` | No nickname | inside the empty field |
| `profileNicknameHelp` | Up to 12 letters. Stored only on this device and in your own device backup. Uhu never says it aloud. | below the field |
| `profileNicknameToddler` | At ages 3–5 the app shows no text, so your child will not see it. | after the help, 3–5 |
| `profileNicknameClear` | Clear the nickname | screen reader, cross button |
| `profileAgeHelp` | You can switch at any time. Results from both modes are kept. | under the age cards |
| `settingsSound` | Sound | heading |
| `settingsSounds` | Sounds and vibration | switch |
| `settingsSoundsHelp` | Moves, stars and buttons | switch, second line |
| `settingsVoice` | Uhu’s voice | switch |
| `settingsVoiceHelp` | When it is off, Uhu’s words appear as text in lessons and on some other screens. | switch, 6–10 |
| `settingsVoiceToddler` | There is no text at ages 3–5, so Uhu’s voice explains everything. | voice row, 3–5 |
| `settingsAlwaysOn` | Always on | in place of the switch, 3–5 |
| `settingsVoiceMissing` | This device has no voice for this language. Your child will see pictures, and text at ages 6–10. | after choosing a language |
| `timeHelp` | Only time spent playing counts. When it is up, your child can finish the current level or game, for at most 10 more minutes. Then Uhu puts the animals to sleep. Your child sees no countdown. | top of the time screen |
| `timeNoLimit` | No limit | choice; card, second line |
| `timeOption` | {minutes} minutes | choice: 15, 30, 45, 60 |
| `timeTodayLeft` | {minutes, plural, =1{1 minute left today} other{{minutes} minutes left today}} | Today card |
| `timeTodayUp` | Today’s play time is up | Today card |
| `timeTodayPlayed` | Played today: {time} | Today card |
| `timeAdd15` | Add 15 minutes | button |
| `timeLift` | No limit today | button |
| `timeLifted` | No limit today | Today card and zone card; a state, not an action (may differ from `timeLift` in ru/az) |
| `timeLiftedHelp` | The {minutes}-minute limit returns tomorrow. | Today card |
| `timeUseAgain` | Use the limit today | button |
| `dataAbout` | Chess Paws keeps your child’s results, play time, settings and nickname on this device. They may also be in your own device backup. There are no accounts, ads or tracking. | data screen |
| `dataLicenses` | Open-source licenses | row |
| `dataDelete` | Delete all data | button |
| `deleteTitle` | Delete all data? | dialog |
| `deleteText` | All results, stars, stickers, play time, settings and the nickname will be deleted from this device. This cannot be undone. An older copy may remain in your device backup. | dialog |
| `deleteCancel` | Keep the data | dialog, main button |
| `deleteConfirm` | Delete everything | dialog, destructive button |
| `deleteWorking` | Deleting… | dialog |
| `deleteDoneTitle` | All data has been deleted | dialog |
| `deleteDoneText` | The app will start as if it were new. | dialog |
| `deleteDoneButton` | Start again | dialog → first launch |
| `deleteErrorTitle` | The data could not be deleted completely | dialog |
| `deleteErrorText` | Please try again. Deleting the app from this device also removes its data. | dialog |
| `deleteErrorClose` | Close | dialog |
| `bedtimeTitle` | The forest is resting | bedtime, 6–10 |
| `bedtimeSeeYou` | See you soon! | bedtime, 6–10, no nickname |
| `bedtimeSeeYouName` | See you soon, {name}! | bedtime, 6–10; {name} must stay in its base form |
| `bedtimeSemantics` | The forest is resting. Uhu and the animals are asleep. | screen reader, both modes; never with the nickname |

### 12.3 Voice lines

All are heard by 3–5 too: at most 10 words in every language, no digits. ru without past-tense forms about the child.

| Key | English | When | Repeat |
|---|---|---|---|
| `uhu.bedtime.sleepy` (new) | Hoo-hoo! Our animals are sleepy. Sweet dreams! See you soon! | bedtime opens normally | yes |
| `uhu.bedtime.played` (new) | We played so well! Now the animals are sleepy. | a lesson, mini-game or quest was interrupted | yes |
| `uhu.bedtime.game_waits` (new) | The animals are sleepy. Our game will wait for you! | a game against the computer was interrupted (§10.3) | yes |
| `uhu.gate.grown_up` (exists) | This door is for grown-ups. Tap the house to return! | gate opens, also in the pause | — |
| `uhu.common.praise.5` (exists) | Hoo-hoo! Super! | sample after switching voice on or choosing a language | — |

To avoid in every language: "time is up", "enough", "no more", "you must", "tomorrow", "ask a grown-up for more".

## 13. Differences from the owner's frames

| Frame | Here | Why |
|---|---|---|
| Create a profile, with a nickname | nickname only in the zone | D-027: entered behind the gate |
| Save buttons | saved at once | nothing to forget |
| Reduced motion, haptics, music rows | left out | device setting / one sound setting / no music yet |
| "Straight moves: Confident" | no skill labels | stars and completions do not prove a skill |
| End of play time: button "Goodnight, Uhu" | no button, a grown-ups entrance | §9.2 |

## 14. Acceptance checklist (QA)

- Gate: stays open across all sub-screens; closed after leaving the zone and after hiding the app on each sub-screen, in the delete
  dialog and on the license page; no zone content in the first frame after return.
- Gate pause: 2 misses, leave, reopen, 1 miss → pause; reopening during it shows it; a changed device clock does not shorten it.
- Practice rule: unit test for every row of §4.3, the order, the maximum of three, and the toddler sentence.
- Nickname: 12 graphemes, emoji, digits, paste, ə/ğ/ş/й; empty; saved after hiding the app while typing; never in logs or voice calls.
- Bedtime in 3–5 mode: no letter or digit; targets ≥ 64 pt; back never shows the map; works without voice.
- Limit reached on each menu, in each activity of §10.2, on each reward screen before and after its buttons appear; each exit leads to
  bedtime without the map flashing.
- Interruption: during a drag, during praise, while the opponent thinks, right after a win; nothing is recorded as a mistake.
- Add 15 minutes after 8 minutes of overtime gives 15 full minutes; lift; take back; lower limit than already played.
- Midnight with bedtime open, hidden, during an activity; cold start with the limit reached; unreadable time data → no limit.
- Delete: cancel, success, failure, hiding the app during it; afterwards no unfinished game, nickname or limit is left.
- 320×568, 375×667, 820×1180 at text size 1.0, 1.5 and 2.0 in az, ru, en; VoiceOver / TalkBack; reduced motion.

## 15. For the owner

Nothing blocks the work. Two consequences to know; say so if you want them different:

1. **In 3–5 mode the progress screen cannot name topics to practice**, because every finished level gives three stars
   there (D-018). It says so honestly. Real hints would need new data about the child's mistakes.
2. **An unfinished game against the computer should be stored on the device**, so that Uhu's promise "our game will wait" is true after
   the app is closed. Until now it was kept only while the app was open (D-023). It adds one small piece of stored data.
