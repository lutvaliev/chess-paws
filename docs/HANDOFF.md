# Handoff: Stages 0–7, 10 and 11 built; next is release

Short notes for the developer who takes over. Rules: `CLAUDE.md`. What to build: `docs/PROJECT_BRIEF.md` (§9, stages). Why things are as they are: `docs/DECISIONS.md`.

## Where we are

Stages 0–7, 10 and 11 are built; 8 (subscription) and 9 (cloud) are postponed (D-028). The app ships v1 fully free (`kUnlockAll = true`). Since Stage 10: children of 3–5 play full games too (D-031).

**Stage 11 (polish)** added:

- App icon and launch screen from the owner's Uhu (D-032). Change them only through `tools/app_icon/*.svg` and `tools/app_icon/make_icons.sh` (macOS).
- Accessibility and performance fixes: lists ignore taps while a page above them closes (`CalmAfterLeaving` on map, hub, opponents, album, wardrobe, daily), large-text layout of the opponents list, 48 pt drawn buttons, cached map layout and forest plants, an idle bounce that rests on a timer. Text size caps stay (D-033).
- A Privacy page in the parent zone (behind the gate, no links), az/ru/en.
- `docs/PRIVACY_POLICY_DRAFT.md`, `docs/ONLINE_ROADMAP.md`, `docs/RELEASE_CHECKLIST.md` (who does what before the stores), `docs/l10n/VOICE_SAMPLE.md` (comparing voice services).
- `dart run tools/release_check.dart` must pass before a store build: it fails until the owner gives `kDeveloperName`, `kContactEmail` and `kPrivacyEffectiveDate` in `lib/core/config/flags.dart`.

Next: see **Plan for the next session** below.

### Earlier stages

Stages 0–7 are built. Stage 7 (D-027) added the parent zone behind the gate, the child profile with an optional nickname, progress, sound switches, the daily time limit with the bedtime screen, stored unfinished games and "Delete all data".

| Topic | Read |
|---|---|
| Screens and drawing specs | `docs/ux/rewards.md` |
| Reward and quest data | `docs/content/REWARDS_SCHEMA.md` |
| Data layer | `lib/data/rewards/`, `lib/data/daily/`, database schema v3 |
| Screens | `lib/features/rewards/`, `lib/features/daily/` |
| Parent zone, time limit, bedtime | `docs/ux/parent_zone.md` |
| Their code | `lib/features/parent_zone/`, `lib/features/bedtime/`, `lib/data/screen_time/`, `lib/data/erase/`, `lib/app/app_root.dart`, database schema v4 |

## Android emulator run (2026-12-21/22)

A full pass on the Android 16 emulator (`chess_paws_pixel`, release APK). Scripts that played every lesson from its JSON solution are not in the repo; the run is described here.

- **Release manifest:** no `INTERNET`, no `AD_ID`; exported only the launcher activity and androidx `ProfileInstallReceiver` (guarded by the system `DUMP` permission). Ready for the Play Data safety form.
- **Passed:** onboarding with system Back on every step (state kept; Back on welcome and map leaves the app); 3–5 mode has no text and 64 dp labelled targets; all 19 toddler and all 38 junior lessons (3 stars, gentle hints, sparkle after two mistakes, chapter stickers, castling, en passant, promotion picker, the Hedgehog game lesson); all 6 mini-games at level 1 (junior), Back mid-level records nothing; the Bear answers in 3–4 s, hint and take-back work, an unfinished game survives a kill; costume and board survive a kill 0.3 s after the choice; daily quest; the gate (short press and wrong number refused, locks again after the background); 15-minute limit → bedtime, Back or restart cannot pass it; nickname with ru and az Gboard layouts (ə kept, 12-letter cap); "Delete all data" → first launch; font scale 2.0 without clipping; Auto Backup with the local transport: only the database (~60 KB) when encrypted, rejected when not, progress back after reinstall.
- **Voice:** no offline ru or az voice by default → picture hints, as designed. Google TTS has no Azerbaijani voice at all: az needs the recorded actor (D-029). The Russian pack (~46 MB) was installed on the emulator afterwards.
- **Fixed:** the screen after process death (D-034).
- **Not done:** stalemate in a game against an opponent (covered by lessons). Sandbox and two-player games exist only in debug builds (`kShowPlayground = kDebugMode`).
- **Fixed (2026-12-22):** the open-source licences page is now in the app's style (`licenses_screen.dart`, lazy lists: 182 packages, up to 559 licenses in one). The Privacy page and the policy draft say that the device may remember the open screen (D-034).

## TalkBack run (2026-12-22)

TalkBack 16 on the same emulator, driven by real swipes and double taps: map, a lesson, a game up to checkmate, promotion, the game-end card, mini-games hub, the gate, child profile, the delete dialog, bedtime. The other parent zone pages and the album were only read from the accessibility tree.

- **Fixed:** the board could be reached under the game-end card; Uhu's words in lessons were never read (the node had zero size, which Flutter does not send); the animals of the promotion choice did nothing on a double tap; carrots, flags and pawprints of mini-games and daily quests were not named; toddler mini-games did not give Uhu's words; bedtime read its heading last, had a nameless stop, and a double tap on the heading did not open the new day; the map's Home had an extra stop; the gate did not say which language is chosen; the mini-games hub said names twice.
- **Tests:** `test/app/screen_reader_test.dart` reads the semantics tree the phone gets and sweeps the screens in both modes for nameless stops, repeats and buttons without an action. `find.bySemanticsLabel` does not catch these: it also finds nodes that are never sent.
- **Rules learned:** `Semantics(excludeSemantics: true)` around a button needs its own `onTap`; a hint or `selected` around a Material button needs `MergeSemantics`; siblings with `sortKey` are sorted only if none between them lacks one; `IgnorePointer` also blocks semantics actions.
- **Open:** when Uhu's voice is on, TalkBack says the same instruction at the same time (as `docs/ux/lesson.md` §11 asks); by ear on a real phone. The sticker page and the daily reward have the same name on two stops in a row.
- **Mini-games in 3–5 mode:** all four games won at level 1 with 3 stars; leaving mid-level records nothing; no text on the screens.

## Android 11 run, 320 dp (2026-12-22)

Emulator AVD `chess_paws_small_a11` (Android 11 / API 30, 640×1136 at 320 dpi = 320×568 dp, release APK; start it with the same `-gpu swiftshader_indirect`).

- **Passed:** onboarding, map, first lesson's intro, mini-games hub, opponents, a full game on the 8×8 board in 3–5 mode (squares are 35 dp; taps land), promotion, the game-end card with rewards, the gate and the parent zone, bedtime with a 12-letter nickname. Font scale 2.0 on the opponents, hub, lesson intro and gate: all readable, long parts scroll.
- **Fixed:** the promotion card was 336 dp wide and lost its edges; the status bar was a grey strip before Android 15 (its color is now transparent).
- **Log:** no crash and no Dart error. Two lines `EGL Error: Success (12288)` at every start come from Flutter's graphics setup and are harmless.
- **As decided (D-027):** below Android 13 the recents list shows the app's last screen, the parent zone and the nickname too. The app does not use `FLAG_SECURE`, as it would also forbid screenshots.

## Store materials (2026-12-22)

Everything is described in `docs/store/README.md`: listing texts (en, ru, az), the App Review note, screenshots and banner (`tools/store_screenshots/make.sh`, output not in git), the public privacy page (`dart run tools/privacy_page.dart`). The screenshot tool runs the app on the test fakes; it is outside `test/`, so CI does not run it. Fixed on the way: the board's coordinates now use Nunito like all other text, and with "reduce motion" the current map stone shows its yellow ring (the stone was painted over it).

**Before publishing:** the texts and the review note promise Uhu's voice, and there are no recordings yet; phones have no Azerbaijani voice. See `docs/store/README.md`.

## Mate in two (2026-12-27)

Branch `mate-in-two`, D-035: the mini-game `mate_in_two` (six levels), levels 4–8 of `mate_in_one`, exact mate checks in `lib/chess/src/mate.dart`, a new sticker. Level 1 was played on the iPad Air simulator with misses, hint, reply and reward. The new Azerbaijani lines need the native speaker's check (GLOSSARY item 46). `docs/screenshots/minigames.png` in the README still shows the older list.

## The bridge to real chess (2026-12-27)

Same branch, D-036: chapter 14 `classic` (`classic_j1`–`classic_j4`), classic pieces (`lib/core/board/piece_set.dart`, `painters/classic_shapes.dart`), the switch in 6–10 games (`piece_set_switch.dart`), database schema v5. New optional lesson fields: `board.pieces`, `steps[].pieces`, `game.pieces` (LESSON_SCHEMA). The new Azerbaijani lines need the native speaker's check (GLOSSARY §2a, item 47).

Pushed to main as 40542c2.

The switch for letters and numbers on the board (D-037) is in the grown-ups' Settings, database schema v6.

Still missing from the brief: music with its own switch.

## Plan for the next session

In this order; ask the owner before each new stage (CLAUDE.md §7).

1. **Release prep, the owner's part** (`docs/RELEASE_CHECKLIST.md`): `kDeveloperName`, `kContactEmail`, `kPrivacyEffectiveDate` so `dart run tools/release_check.dart` passes; a Google Play upload key (the release APK is still signed with the debug key); the Data safety form (the manifest above is the input); voice recordings (az actor, ru/en TTS); the native speaker's check of the az glossary.
2. **Real phones:** VoiceOver / TalkBack by ear, voice and sound by ear, haptics, an old slow device, phone-to-phone transfer, TestFlight.

## Setup

- Flutter **3.41.3** / Dart 3.11.1. Do not upgrade alone: `pubspec.lock` and the golden images belong to this version (D-022).
- `flutter pub get`, `flutter gen-l10n`, then run the app. `tools/ci.sh` runs every check and must be green before a push to `main`.
- Generated localizations are not committed. `app_database.g.dart` is.
- Android: JDK 17 (Temurin arm64) in `~/Library/Java/JavaVirtualMachines/`, SDK in `~/Library/Android/sdk` (platform 36, build-tools 36, NDK 28.2.13676358; Gradle adds platform 35, build-tools 35 and CMake 3.22.1 itself). Both are set with `flutter config --android-sdk / --jdk-dir`. The Mac's Homebrew runs under Rosetta, so do not install the JDK from it.
- `flutter build apk --debug` and `--release` both build (2026-12-21). Emulator: AVD `chess_paws_pixel` (Pixel 8, Android 16 / API 36, Google Play image, arm64); start it with `~/Library/Android/sdk/emulator/emulator -avd chess_paws_pixel -gpu swiftshader_indirect`. Without `-gpu swiftshader_indirect` the emulator itself froze and crashed on the map (QEMU main loop hang; it warns that its GPU path is unstable above API 35); the app had no errors. Use the release APK there: the debug one is very slow with software drawing. The whole onboarding (language, age 6–10, animal) reaches the map, which scrolls, with no Flutter errors in logcat. The release build is still signed with the debug key; Google Play needs an upload key first.

## Stage 10 notes (built and merged)

The owner changed the order (D-028): **go straight to Stage 10. Do not start Stage 8 (subscription) or Stage 9 (cloud).** `kUnlockAll` stays `true`.

What Stage 10 contains (brief §3.1, §5, §6, §9):

1. **The chapters, 1–14, are all built.** Ages 3–5 get a subset of chapters 1–8 on small boards; chapters 9–14 are 6–10 only (brief §3.1). Chapter 13 ends with a real game against the Hedgehog (`start_j4`, a game lesson; owner's choice), chapter 14 is the bridge to real pieces (D-036).
2. **`docs/ASSET_PROMPTS.md` is written** (branch `cursor/stage-10-asset-prompts-5581`): style prefix and palette, prompts for every manifest key plus proposed new keys (Uhu poses, map pieces, bedtime scene, sleeping pieces, app icon), sound briefs, Uhu's voice per language, each item tagged MVP-F (free tier), MVP or Later. Owner's decisions (D-029): a human voice actor for az, TTS for ru and en; the app icon is Uhu over a checkerboard. Its §9 still lists questions for the flutter-developer: piece/costume layering and how much of a sticker a final file replaces. Mini-game icons are now manifest keys and the asset check covers them.
3. **Voice-line export in `tools/` is built** (branch `cursor/stage-10-asset-tools-5581`): `dart run tools/voice_lines.dart export` writes `build/voice_lines.csv` (key, az, ru, en, notes, recorded per language); `dart run tools/voice_lines.dart missing [--strict] [az] [ru] [en]` lists keys without a recording and fails on recordings whose name matches no key (D-008).
4. **Asset check in `tools/` is built:** `dart run tools/check_assets.dart` fails when a manifest file is missing or content uses a key the manifest lacks, warns about unused files and counts placeholders per kind. `test/tools/tools_test.dart` runs the same check on the shipped assets.

How to begin:

- Read `docs/content/LESSON_SCHEMA.md`, `docs/ux/lesson.md`, `docs/ux/map.md` and D-018. Use the lessons in `assets/content/lessons/` as examples; chapters are listed in `assets/content/chapters.json`.
- Lessons are data. If a new chapter needs a task type the engine does not have (check, castling and promotion are likely), extend the engine and the schema first.
- Suggested order: one chapter from start to finish (Elephant) for both age modes, shown to the owner, then the rest.
- **Chapter 4, Little elephant, is built** (branch `cursor/stage-10-elephant-chapter-5581`, waiting for the owner's OK): `elephant_t1`–`t3` (slanted lines, one color, friends block and Moon animals can be taken) and `elephant_j1`–`j3` (diagonals, light and dark, blocked and taken). It needed no engine change. It adds the `chapter_elephant` sticker. The `elephant` animal sticker keeps its mini-game rule, so no child loses a sticker already earned. Chapters 4 and onward carry `"tier": "premium"` (D-005); nothing is locked while `kUnlockAll` is true.
- **Chapter 5, Fox, is built** (branch `cursor/stage-10-fox-chapter-5581`, on top of chapter 4): `fox_t1`–`t2` (straight and slanted, taking near and far) and `fox_j1`–`j3` (queen moves, carrot routes, blocked and taken), plus the `chapter_fox` sticker. Toddler boards hold at most 3 pieces (content test).
- **Chapter 6, Pony, is built** (branch `cursor/stage-10-pony-chapter-5581`, on top of chapter 5): `pony_t1`–`t2` (the jump, jumping over friends) and `pony_j1`–`j3` (the L, carrot jumps, over the wall), plus the `chapter_pony` sticker. The ru lines say "буквой Г", en and az say "L".
- **Chapter 7, Lion, is built** (branch `cursor/stage-10-lion-chapter-5581`, on top of chapter 6): `lion_t1`–`t2` (small steps, staying safe) and `lion_j1`–`j3` (king moves, never into danger, two Lions never meet), plus the `chapter_lion` sticker. No engine change: `reachableSquares` and the accept rules already leave out attacked squares when the Sun side has a Lion. No lesson starts with the Sun Lion in check.
- **Chapter 8, piece values, is built** (branch `cursor/stage-10-values-chapter-5581`, on top of chapter 7): id `values`, `values_t1`–`t2` (bigger animals are worth more carrots, take the best prize; toddler lines use no numbers) and `values_j1`–`j2` (Bunny 1, Pony and Little elephant 3, Beaver 5, Fox 9, Lion priceless; take only what nobody guards), plus the `chapter_values` sticker. Topic chapters have no animal: `chapterSymbol` in `chapter_emblem.dart` draws a board decoration instead (`values` = carrot), on the map and on the sticker.
- **Daily quests for chapters 4–7 are built** (branch `cursor/stage-10-daily-quests-5581`, on top of chapter 8): `daily_t20`–`t27` and `daily_j19`–`j25` require the Elephant, Fox, Pony and Lion lessons and reuse existing voice lines only. The content test now also checks two rules of REWARDS_SCHEMA.md §3 that were only written down: no move in a collect carrots quest strands a carrot, and toddlers always have a carrot one move away along the solution.
- **Chapter 9, check, is built** (branch `cursor/stage-10-check-chapter-5581`, on top of the daily quests): junior only, as the brief gives toddlers a subset of chapters 1–8. `check_j1` (what check is, who gives it, give check), `check_j2` (step away, block, take) and `check_j3` (only one way works), plus the `chapter_check` sticker. No engine change: in check the engine only offers moves that save the Lion, so `whereCanGo`, `reachSquare` (`targetDecoration: none`) and `capture` cover all three ways. `chapterSymbol` now returns a painter; `check` is a placeholder shield.
- **Chapter 10, checkmate, is built** (branch `cursor/stage-10-checkmate-chapter-5581`, on top of chapter 9): junior only. `checkmate_j1` (what checkmate is, check that is not mate, first back-rank mate), `checkmate_j2` (two Beavers, Beaver with the Lion) and `checkmate_j3` (Fox with the Lion), plus the `chapter_checkmate` sticker (placeholder crown). Mates are `reachSquare` tasks with a hidden target; each position has exactly one mating move, so no other checkmate can be turned down. Keep that true when editing them.
- **Chapter 11, special moves, is built** (branch `cursor/stage-10-special-moves-chapter-5581`, on top of chapter 10): junior only. `special_j1` (castling both ways, not across an attacked square), `special_j2` (promotion: the child picks the animal, also when taking) and `special_j3` (en passant on both sides), plus the `chapter_special` sticker (placeholder log house). No engine change: positions carry `castling` and `enPassant` in FEN. The content test now allows promotions the board can make, instead of none. The Azerbaijani word for castling, "qalaqurma", needs the native speaker's check.
- **Chapter 12, stalemate and draw, is built** (branch `cursor/stage-10-draw-chapter-5581`, on top of chapter 11): junior only, id `draw`. `draw_j1` (stalemate, then checkmate without stalemating: each position has one mating move and stalemate traps for the same animal) and `draw_j2` (only two Lions left is a draw; take the last Moon animal to save the game), plus the `chapter_draw` sticker (placeholder Sun and Moon paws). Threefold repetition and the 50-move rule are not taught; `Game` in `lib/chess/` ends the game for them.
- **Chapter 13, the first game, is built** (branch `cursor/stage-10-first-game-chapter-5581`, on top of chapter 12): junior only, id `start`. `start_j1` (where everyone stands), `start_j2` (bring wandering animals home, the Bunny row) and `start_j3` (Sun moves first; a Bunny to the middle, a Pony out, castling), plus the `chapter_start` sticker (placeholder set-up board). The last outro sends the child to play the Hedgehog; the game itself is the existing `/play` screen.
- **The game lesson is built** (branch `cursor/stage-10-final-game-5581`, on top of the asset tools branch): a lesson file may be `"type": "game"` with `game.opponent` (LESSON_SCHEMA §4.1). `start_j4` is the fourth stone of chapter 13: it opens `/play/hedgehog?lesson=start_j4`, Uhu says the lesson's intro, Home and Back lead to the map, and the end of the game, any result, completes the lesson with 3 stars and says the outro. Three new voice lines (`uhu.lesson.start.j4.*`) need the native speaker's check like the others.
- The Azerbaijani lines of chapter 4 use "çəp xətt" (toddler) and "çəpinə" (junior). They need the native speaker's check, as do GLOSSARY items 2 and 27.
- New chapters bring their stickers with them: `docs/content/REWARDS_SCHEMA.md`, D-026.
- Every lesson must be solvable (there is a test), and every line needs az, ru and en.
- Work on a branch, for example `stage-10-content`. `tools/ci.sh` must be green, and the owner gives the OK before it goes to `main`.

Every new database table must be covered by "Delete all data"; a test fails if one is forgotten.

## Later: Stage 8, only when the owner says so

- Rewards do not respect paid access yet: see the Stage 8 notes at the end of D-026.
- The gate question can be answered by a child who reads. Purchases, links and sign-in need a harder one (D-027).

## Still open

- Azerbaijani words for a native speaker: `docs/l10n/GLOSSARY.md`, items 24–31, and the lines `uhu.daily.hint.side_hop_j`, `uhu.daily.intro.side_hop_j` and `uhu.sticker.fox.hint`.
- No recorded voice yet: the app uses the device's voice, or pictures when there is none.
- Needs a real phone: VoiceOver / TalkBack, voice and sound, haptics, map scrolling on an old device. (A kill right after choosing a costume was checked on the emulator.)
- The map ignores taps while a page above it is closing (`lib/core/routing/leaving_pages.dart`), so a double tap does not open something else. Other lists, such as the mini-games hub, do not have this yet: wrap them in `CalmAfterLeaving`. A cancelled back swipe and the reduced-motion case have no test.
- The last QA fixes were looked at on an iPhone 17 simulator: a counting level, double tap on Map, the wardrobe in both modes. Only tests cover small phones and the voice after leaving with two buttons pressed at once.
- Golden images differ by machine. On the MacBook that built chapter 4 (macOS 14.6, Flutter 3.41.3), 11 goldens fail by 0.01–0.33 % on a clean `main` too. `album_junior.png`, `album_nickname_junior.png` and `stickers.png` were made there for the new sticker. Run `flutter test --update-goldens` again on the usual machine if those three show small differences.
- Stage 7 on Android compiles (`MainActivity.kt`, the backup rules, `values-v28`). On the emulator: the recents picture is blank once the app is in the background (the live tile right after opening recents still shows the screen, which is normal), and TTS uses an offline voice (`en-us-x-tpf-local`, embedded). Backups were checked on 2026-12-21 (see the Android emulator run). Android 11 was checked on 2026-12-22. Not tried: a real phone.
- Stage 7 on a real phone: VoiceOver / TalkBack on bedtime and in the parent zone, the app-switcher cover, the nickname with az and ru keyboards.
- Azerbaijani words of Stage 7 for a native speaker: `docs/l10n/GLOSSARY.md`, items 32–38.
