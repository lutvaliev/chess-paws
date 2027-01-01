# Architecture & Product Decisions

Each decision: context → choice → why → consequences. Newest at the bottom.
Changing a decision means adding a new entry that supersedes the old one.

---

## D-001 Local storage: Drift (SQLite)

**Choice:** `drift` + `sqlite3_flutter_libs`.

**Why:**
- Actively maintained; Isar's original author stopped maintaining it (v4 never reached stable).
- Relational model fits progress data keyed by `profileId` (foreign keys, constraints).
- Built-in, testable schema migrations.
- Runs in-memory under plain `dart test` / `flutter test` (no native binaries for unit tests).
- Maps almost 1:1 to Postgres tables if cloud sync is added (D-002).

**Consequences:** code generation via `build_runner`. Every progress table has a `profile_id` column and `updated_at` for future sync.

## D-002 Cloud: Supabase (deferred — not in the first release)

**Choice:** Supabase, implemented **after** the first public release. Stage 9 is postponed.

**Why Supabase over Firebase:**
- Postgres ↔ SQLite: the same relational model on both sides.
- Row Level Security: a parent can only access their own rows, enforced by the DB.
- Realtime channels + Edge Functions fit the future friends-only online mode (invite codes).
- EU region available (GDPR-K); no bundled analytics SDK; self-hostable (no lock-in).

**Why deferred:** no network = the simplest possible privacy story for Kids Category / Families review. The data layer stays sync-ready (`profile_id`, `updated_at`, stable UUIDs).

**Rule:** the child's name never leaves the device, even when sync exists.

## D-003 Chess rules: own pure-Dart core; `chess` package as a test oracle only

**Choice:** implement rules in `lib/chess/` ourselves. The pub.dev `chess` package may be added **only** to `dev_dependencies` to cross-check move generation on random positions.

**Why:**
- `dartchess` (lichess) is GPL-3.0 → forbidden (CLAUDE.md rule 8).
- `chess` cannot model 3×3–5×5 boards and is too slow / mutable for an AI search.
- Own core: parametric board size, immutable positions (easy undo + search), FEN/UCI for 8×8, perft-tested.

**License of `chess` verified:** 0.8.1 is MIT (© David Kopec) with the BSD-2-Clause notice of chess.js. Used in `dev_dependencies` only.

## D-004 Rules on small boards (3–5 mode)

**Choice:** the king is optional on any board.
- If a side has a king → full check rules apply (cannot move into check).
- If a side has no king → no check logic; tasks are won by goals (collect carrots, reach a square, capture all).
- Pawns on small boards: no double step unless the lesson enables it; promotion on the last rank of that board.
- Castling and en passant exist only on 8×8.

**Why:** lets the same engine serve "Collect carrots" with a single rook and real 8×8 games, without special-case engines.

## D-005 Free vs. premium content

**Context:** the current goal is a good product, not revenue.

**Choice:** access rules are **data** (`assets/content/entitlements.json`), evaluated by `EntitlementService`.
- Planned free tier (both age modes): chapters 1–3, 2 mini-games, AI level 1, daily task.
- For 3–5 mode, "chapters 1–3" means the first three chapters of the toddler subset.
- **Until purchases are wired up, a build flag unlocks everything** (`kUnlockAll = true`). No paywall is shown to anyone in that state.

## D-006 Purchases: `in_app_purchase`, UI + service only for now

**Choice:** official `in_app_purchase` (no third party receiving purchase data, unlike RevenueCat).
Stage 8 builds the paywall UI (behind the parental gate) and `EntitlementService` with a fake store backend; real store products/receipt validation come later.

## D-007 No push notifications in MVP

**Why:** no permission prompt, and manipulative notifications are impossible by construction. Screen-time reminders are in-app only.

## D-008 Voice lines before final audio

**Choice:** pre-recorded `assets/audio/{lang}/{key}.m4a` when present; otherwise fall back to `flutter_tts` with the best available voice for the locale. Missing files log a warning in debug. `tools/` exports a CSV of all keys and texts for future recording.

**Known risk:** Azerbaijani TTS voices are missing on many devices. Fallback chain for `az`: az voice → silent + visual hint (never switch to another language's voice mid-sentence).

## D-009 App identity

- Bundle ID / application ID: `com.chesspaws.app` (iOS bundle id and Android applicationId set explicitly to this).
- Dart package name: `chess_paws`.
- Display name comes from localization so it can be renamed later.

Changing the bundle id is free until the first store upload; after that it is permanent.

## D-010 Lints: `very_good_analysis`

Stricter than `flutter_lints` (public API docs, strict casts/inference). Rules that conflict with the codebase are disabled explicitly in `analysis_options.yaml` with a comment.

## D-011 Version control

No git repository for now (owner's choice). Revisit before Stage 1 is merged; CI script is a local shell script (`tools/ci.sh`) until then.

## D-012 Placeholders are drawn shapes, not emoji

Emoji glyphs rendered as "missing glyph" boxes in the iOS simulator. Placeholder art (Uhu, animal pieces) is drawn with `CustomPaint` / simple vectors until real assets arrive via the manifest.

## D-013 Lessons and mini-games run on `Position`, not `Game`

`Game` models a real two-sided game: automatic threefold / fifty-move draws, and a side with no moves (or no pieces) is a stalemate draw. Single-side tasks ("collect the carrots" with one rook) use `Position.playKeepingTurn`, and each lesson / mini-game engine judges its own goal (reach a square, capture all, escape check). This keeps chess rules in `lib/chess/` and goal logic in data-driven engines.

## D-014 Board UI, sound effects, playground (Stage 2)

- The board is a shared widget in `lib/core/board/` (used by lessons, mini-games, play vs AI). It renders a `Position` and reports events; screens own the game logic. Spec: `docs/ux/board.md`.
- Short sound effects live in `assets/audio/sfx/<id>.m4a`, referenced through `assets/manifest.yaml`. Placeholders are synthesized by a script in `tools/`.
- Audio playback: `audioplayers` (MIT) unless the security review rejects it. Haptics: Flutter's built-in `HapticFeedback` (no package).
- A temporary Playground (`lib/features/playground/`, flag `kShowPlayground`) lets the product owner try the board; removed or hidden before release.
- Promotion: 3–5 mode auto-promotes to Fox (queen); 6–10 mode shows a 4-animal chooser.

## D-015 iOS dependencies via Swift Package Manager

CocoaPods is not installed on the dev machine; Flutter's SPM integration is enabled per project (`flutter: config: enable-swift-package-manager: true` in pubspec.yaml) and `ios/Podfile` was removed. All current iOS plugins (audioplayers_darwin) ship `Package.swift`. If a future plugin needs CocoaPods, Flutter regenerates the Podfile; install CocoaPods then.

`yaml` is BSD-3-Clause (not MIT). `audioplayers` 6.x is MIT; transitive deps are BSD/MIT with no analytics or tracking.

## D-016 Git + GitHub (supersedes D-011)

The project is versioned with git and hosted in a **private** GitHub repository so a second developer can collaborate (invited as a collaborator). Default branch `main`. Generated files (build/, .dart_tool/, lib/l10n/generated/, coverage/) are not committed. Local CI stays `tools/ci.sh`; GitHub Actions can be added later.

## D-017 Stage 3: lessons, map, voice, progress

- **Lessons are data** in `assets/content/lessons/*.json` against a versioned schema (`docs/content/LESSON_SCHEMA.md`), loaded by a generic lesson engine (`lib/features/lessons/`). Each task is judged on `Position` (D-013) with the board's `acceptMove` / `glowSquares` / `decorations`.
- **Chapters and the map** are data too (`assets/content/chapters.json`): order, age modes, lesson ids, unlock rules.
- **Voice lines**: `assets/content/voice_lines.json` maps `uhu.*` keys → text in az/ru/en. `VoiceService` (core) plays `assets/audio/{lang}/{key}.m4a` if present, else falls back to `flutter_tts` (D-008). For Azerbaijani with no az TTS voice: stay silent and show the visual hint — never another language's voice.
- **Voice audio session**: voice must be audible even with the iOS silent switch on (3–5 mode has no text): use `playback` with `mixWithOthers` + `duckOthers` for voice only; SFX stay `ambient`.
- **Progress** is stored locally with Drift now (D-001): lesson results (stars, completedAt) keyed by `profileId`. Until profiles exist (Stage 7) a single default profile id is used. Age mode is a stored setting (default 6–10) with a debug-only switch.

## D-018 Lesson pedagogy decisions (Stage 3)

- Toddler (3–5) lessons always award 3 stars on completion — no comparison, no "fewer stars" at that age. Mistakes still drive hints. Junior (6–10) keeps the schema's thresholds.
- Over-par moves in junior tasks: Uhu stays silent (no "you could do better" line); the star thresholds alone reflect it.
- Idle help: toddlers — instruction replays after ~12 s, glow after another ~20 s, then silence. Juniors — one instruction replay after ~20 s, no glow.
- beaver_t3 "go around" (3-move detour) stays, with `keepsSolvable` and the glow hint; revisit after real-child testing.
- When the lesson schema (docs/content/LESSON_SCHEMA.md) and UX specs (docs/ux/lesson.md, map.md) disagree, the schema wins on names/data, the UX spec on behaviour.

## D-019 TTS via a small in-app platform channel; SQLite via native assets

- `flutter_tts` ships only a CocoaPods podspec, which conflicts with D-015 (SPM only). The app uses its own channel `chess_paws/tts`: iOS `AVSpeechSynthesizer` (AppDelegate.swift, never touches the audio session — `AudioSessionCoordinator` owns it), Android `TextToSpeech` with transient may-duck focus (MainActivity.kt, `<queries>` for TTS_SERVICE). Supersedes the `flutter_tts` mention in D-008/D-017. Android code is not compiled yet (no Android SDK on the dev machine).
- Drift uses `sqlite3` 3.x with native-assets hooks (`sqlite3_flutter_libs` is end-of-life). The SQLite binary is downloaded and hash-checked at **build time**; the app makes no network calls at runtime.
- The content verifier is the test `test/content/lessons_test.dart` (the reference script was removed).

## D-020 Stage 3 privacy hardening

- **Android TTS: offline voices only.** Pick an installed voice with `isNetworkConnectionRequired == false` and not `KEY_FEATURE_NOT_INSTALLED`; pass `KEY_FEATURE_NETWORK_SYNTHESIS=false` / `EMBEDDED_SYNTHESIS=true`; prefer the `com.google.android.tts` engine when installed. No voice → silent + visual hint (D-017). Never trigger TTS data installs from the app. Becomes mandatory before any spoken line contains the child's name (Stage 7).
- **iOS privacy manifest** `ios/Runner/PrivacyInfo.xcprivacy` in the Runner target resources: no tracking, no collected data; File Timestamp `C617.1` and Disk Space `E174.1` (both from the bundled SQLite). Re-check with `nm -u` when SQLite or plugins change.
- **SQLite**: keep the hash-pinned prebuilt binary from `sqlite3` (pin the exact version in pubspec.yaml). Compiling from a vendored amalgamation is a later option (it would remove `statfs`).
- **Backups allowed** (progress is non-personal; losing it on a new device hurts the child). iOS default backup; Android explicit `allowBackup` + allow-list rules for `chess_paws.sqlite`, encrypted backups only. Revisit in Stage 7 when the child's name is stored; mention in the privacy policy.
  `requireFlags="clientSideEncryption"` (backup_rules.xml) only works on Android 9+ (API 28); on older devices the file may go to an unencrypted cloud backup. Acceptable for non-personal progress; must be revisited in Stage 7.
- **Voice stops when the app is hidden/paused** (session back to ambient, focus released).
- Debug-only switches (age mode, complete all, reset, simulate no voice) exist only when `kShowPlayground` (kDebugMode). A real "Delete all data" goes into the Parent Zone (Stage 7).

## D-021 Stage 4: mini-games

- **Engines** live in `lib/features/minigames/engine/` and judge goals on
  `Position` (D-013). Levels are data (`assets/content/minigames.json` +
  `assets/content/minigames/*.json`) against `docs/content/MINIGAME_SCHEMA.md`.
- **Six engines** from PROJECT_BRIEF §3.2: collect carrots, hide the lion,
  bunny battle, where-can-go, count threats (junior), mate in one (junior).
  Each game ships ≥ 3 levels per age mode it supports.
- **Progress** reuses `LessonResults` / `ProgressRepository` keyed by level id
  (same `profileId` rule). Unlock is sequential within a game + age mode.
- **Toddler bunny battle**: if the sleepy opponent promotes first → soft reset
  + hint (no "you lost"). Junior sees the same soft retry UX for Stage 4.
- **Access**: free games are `collect_carrots` and `hide_lion`; the rest are
  `premium` labels evaluated by `EntitlementService` (still unlocked while
  `kUnlockAll`).

## D-022 Stage 4 integration

- **Toolchain baseline stays Flutter 3.41.3 / Dart 3.11.1**, the version on the only machine that builds iOS. `pubspec.lock` and the goldens belong to that version. Stage 4 was written on Flutter 3.50, whose lock file needs Dart 3.13 and whose rendering differs slightly. Upgrading is a separate change that every developer makes together.
- **Toddler hub has no digits or titles:** each game has a picture (`GamePicture`, placeholder art from shared pieces) that says the game's name when tapped, and levels are shown as one to three paws. The hub greets by voice unless a level opened on top of it.
- **Mini-game pacing:** the sleepy opponent answers 0.7 s after the child's move instead of after the voice line. Uhu speaks on misses, soft retries and wins; he does not repeat the instruction after every good move (Repeat does that).
- **Leaving a level** silences Uhu at once (`MinigameController.leave`), not on `dispose`, which runs after the next screen may already be speaking.
- **Shared art:** mini-games use `BoardDecoration` and `CarrotBasket` (moved to `core/widgets/`).

## D-023 Stage 5: playing against the computer

- **Engine:** own alpha-beta with quiescence in `lib/chess/` (`MoveSearch`, `ComputerPlayer`); no third-party engine (license rule). Effort is limited by visited positions, not time, so strength is the same on every device.
- **Levels:** Hedgehog (1 half-move, 50 % random moves), Badger (1, 20 %), Wolf (2, 7 %), Bear (3, none). A test plays matches and requires each level to beat the one below.
- **`GameSession` + `Opponent`** live in `lib/core/game/`. Opponents receive the game and return a move; the screen does not know who plays. Isolates receive the start position and a UCI move list, the form an online game would use.
- **All opponents are open from the start**; strength is shown as paws. Only the Hedgehog is free content (PROJECT_BRIEF §4), the others are `premium` (open while `kUnlockAll`).
- **Full games exist only in 6–10 mode**; `/play` redirects to the map in 3–5 mode.
- The child always plays Sun. Take-back and hints are unlimited and cost nothing. Both teams are celebrated at the end; only a child's win leaves a star (`play_<opponent>` in the progress table).
- An unfinished game survives leaving the screen but not closing the app.

## D-024 Design refresh, first launch, language switch (before Stage 6)

- **Source:** the owner's Figma Make handoff (48 static frames). Taken: the new Uhu, Nunito, cream/sage/forest-green/gold palette, first-launch flow, Continue button. Not taken: the map as a small picture (ours is full screen and holds every chapter) and numbered opponent lists (faces and paws work without reading). Its album, stickers and daily quest are the reference for Stage 6; its parent and subscription frames for Stages 7–8.
- **Uhu** is painted from the handoff's SVG path data (`uhu_art.dart`, `parseSvgPath`), no SVG package. Still a placeholder for Rive.
- **Nunito** (SIL OFL 1.1) is bundled as four static weights subset to Latin + Cyrillic; nothing is downloaded at run time. The license is in `assets/fonts/` and on the licenses page.
- **First launch** (`/welcome`): Uhu's hello → language and age (grown-up) → the child's animal → map. No name is asked. This one step has no parental gate (owner's decision, an exception to CLAUDE.md §3.2): it buys, links and sends nothing, and every choice can be changed later. The age must be picked; it has no default. If purchases, links, permissions or sign-in are ever added there, it needs the gate. `/welcome` redirects to the map once finished.
- **Startup:** `main` reads the settings once before the first frame (`bootSettingsProvider`), so there is no flash of the wrong language or screen. If the database cannot be read, the map opens.
- **Language** is stored in the profile settings; `null` follows the device. `localeOverrideProvider` remains for tests only.
- **Parental gate** (PROJECT_BRIEF §3.6): hold 3 s, then type a two-digit number shown in words; a miss shows another number. Three misses start over with the hold. The gate has its own language links, so a grown-up gets in even if the child picked a language they cannot read. A screen reader skips the hold, not the question. The gate closes when the screen or the app is left. Behind it for now: language, age mode, animal. Stage 7 extends this screen. Before it guards purchases, links or sign-in, give it a harder question or a pause after misses, and add a licenses entry behind it.
- **Database schema v2** adds `language_code`, `animal`, `onboarded`. Installs from before v2 keep their stars and see the first launch once.

## D-025 Forest map art from the owner's picture

- **Source:** the owner's `forest-trail.svg` (270 × 220). Its broadleaf tree, fir, shrub, flowers, grass and bridge are painted from the file's own path data (`forest_art.dart`), without an SVG package. Its meadow light, sandy trail and brook are painted by the map in the same colors.
- **The map still scrolls and grows with the content.** The picture is the style, not a background image: a fixed image could not hold every chapter or keep stones on the trail.
- **Sections join unseen:** meadow and trail start and end each section in the same color; plants never cross a section edge.
- **Plants** are placed at random from a fixed seed, never where the trail, a stone with its stars, Uhu, a glade or its sign can be.
- **Brook and bridge** are in every other chapter, between the glade and the first stone.

## D-026 Stage 6: rewards, album, costumes, daily quest

- **Rewards are computed, not granted.** Stickers, costumes and board themes are data (`assets/content/rewards.json`) with a rule each; a pure function evaluates the rules against stored results. Children who finished lessons before Stage 6 have their stickers at once, nothing can be granted twice, and a reward cannot be lost.
- **Rules:** `completed` (per age mode a list of result ids; met when any one mode's list is all completed), `stars` (total best stars ≥ n, over all stored results), `daily` (number of completed daily quests ≥ n). No randomness, no prices, no purchase as a condition.
- **The album shows only what can be earned** in the current age mode with today's content, plus everything already earned. Undiscovered stickers are silhouettes with a spoken hint on how to find them. New chapters add their stickers with their content.
- **Costumes** are accessories (hats, scarves) worn by the child's Sun pieces. They never cover the sun badge or change the silhouette that tells the animals apart. One costume at a time, or none.
- **Board themes** recolor the board only: meadow (default, always owned), winter, swamp. Every theme keeps the contrast rules of `docs/ux/board.md` and is checked by a test.
- **Daily quest:** one short task per local calendar day, a level in the mini-game format (`assets/content/daily/*.json`, listed with its prerequisites in `assets/content/daily.json`). It is chosen among the levels of the age mode whose required lessons are completed, preferring those not offered yet, then the least recently offered. A quest the child skipped is therefore not offered again until its turn comes round. The choice is stored, so it stays the same all day. Free for everyone, whatever its game type.
- **No pressure:** a missed day is never mentioned; no streaks, calendar gaps, countdowns or reminders. The quest can be replayed the same day; it counts once. Moving the device clock back never removes anything.
- **Stored (database schema v3):** daily quests (`profileId`, `day`, `levelId`, `completedAt`), rewards already seen (for the "new" mark), and the worn costume and board theme in the profile settings. On the update to v3, rewards already earned appear as new once.
- **Stickers and paid content (for Stage 8):** some stickers come from content that will be premium. No rule ever asks for a purchase, but such a sticker must not tempt a child: when purchases are switched on, a sticker whose content is not accessible is left out of the album until it is. Already earned stickers always stay. Nothing is affected while `kUnlockAll` is true.
- **Screens:** `docs/ux/rewards.md`. Lessons of the `board` chapter always use the meadow board, because Uhu describes its colors there.
- **Coordinate labels** on the meadow board become #29431A (4.64:1 on dark squares). The old #2F4A1F is 4.18:1, below AA; the 4.66:1 in `board.md` was wrong.
- **What the daily table keeps:** one row per local day on which the map was shown, with the level and, if done, the completion time. The days are needed to choose quests and to count leaves. Rows stay on the device until the data or the app is deleted, and may be in the family's own device backup.
- **Logs** never print a database error's text, only its type: the text can contain stored values.
- **Carried over to Stage 7:** "Delete all data" clears all four tables (`lesson_results`, `profile_settings`, `daily_quests`, `seen_rewards`) in one step and leaves no recoverable rows (recreate the file, or `secure_delete` / `VACUUM`); stop the providers first, since showing the map writes a row for today. The privacy policy lists results with times, the daily quest history, seen rewards, costume, board, language, age mode and animal.
- **Carried over to Stage 8, before `kUnlockAll` becomes false:** `evaluateRewards` must respect access to content per age mode (Fox in both modes, toddler Pony and junior Elephant depend on premium levels too). With free content only, the maximum is 42 stars (3-5) and 48 (6-10) while the last costume needs 38: lower the thresholds or extend the rule, and test that every visible reward is comfortably reachable for free.

## D-027 Stage 7: profile, parent zone, screen-time limit

- **Owner's decisions (2026-12-18):** the nickname is optional and only shown, never spoken; when the daily limit is reached the child may finish the current level or game, for at most 10 more minutes.
- **Profile:** one profile: optional nickname, animal, age mode. No birthdate. The nickname is entered only behind the gate, stays on the device, is never logged and is never passed to the voice service.
- **Backups:** the nickname may be in the family's own device backup. Android cloud backup must be encrypted on every supported version; where that cannot be guaranteed the database is not backed up to the cloud.
- **Progress for grown-ups** is computed from stored results (no new data about the child): levels completed, stars, topics to practice (low best stars or many attempts), time today and in the last 7 days. No comparison with other children, no judging words.
- **Screen time:** off by default; 15 / 30 / 45 / 60 minutes per local calendar day. Only time with the app in the foreground counts; the parent zone and the first launch do not. Time is measured with a monotonic clock, so changing the device clock neither adds nor removes minutes within a day. Stored per day: seconds used and extra minutes granted.
- **At the limit:** on the map and other menus the bedtime screen opens at once. In a lesson, mini-game, daily quest or game against the computer it opens when that activity ends or is left, at the latest 10 minutes after the limit. The one exception: a win just before that maximum still shows its reward, for at most 20 seconds more. A game against the computer cut off by the maximum is stored on the device (opponent and moves) and can be continued. No countdown or warning is ever shown to the child. Uhu puts the animals to sleep, kindly; nothing is lost. A grown-up can add 15 minutes or lift the limit for today, behind the gate.
- **Sound settings:** sound effects and voice have their own switches and are now stored. Voice cannot be turned off in the 3–5 mode, which has no text. There is no music yet, so no music switch is shown.
- **Gate:** three misses now also cause a pause of 30 seconds that survives leaving and reopening the gate.
- **Delete all data:** behind the gate with a second confirmation. It clears every table in one step, leaves nothing in the database files, and returns to the first launch.
- **Not shown until they work:** subscription and restore (Stage 8), sign-in (Stage 9), privacy policy and support links (no addresses yet, Stage 11). Open-source licenses are shown behind the gate.
- **Stored (database schema v4):** nickname, sound and voice switches and the daily limit in the profile settings; play time per day (at most the 7 most recent days with play time; older rows are removed, and a device clock set ahead for a while loses nothing of today); one unfinished game per computer opponent. This replaces the "revisit in Stage 7" notes of D-020 and the four-table list of D-026: deletion covers every table of the schema, checked by a test.
- **Android backup:** on Android below 9 encrypted-only backup cannot be guaranteed, so there is no backup at all there. A direct transfer from phone to phone is allowed from Android 9.
- **App switcher:** the picture the system keeps of the app is covered, because it could show the parent zone or the nickname. On Android below 13 it cannot be covered without also forbidding screenshots; accepted.
- **Before Stage 8:** the gate question (a number in words) can be answered by a child who reads. Purchases, links and sign-in need a harder one.

## D-028 Stage order: Stage 10 next, Stages 8 and 9 postponed

- **Owner's decision (2026-12-19):** after Stage 7 comes **Stage 10** (the remaining lessons, `docs/ASSET_PROMPTS.md`, voice-line export, asset checks). **Stage 8** (subscription) and **Stage 9** (cloud) are skipped for now. Do not start them, not even in part, until the owner says so.
- **Why:** children need the lessons in any case, and with three free chapters there is nothing to sell yet. Stage 9 was already postponed by D-002.
- **Until Stage 8:** `kUnlockAll` stays `true`. New content still gets its planned `tier` (D-005), but no lock, price or paywall is shown.
- The order in PROJECT_BRIEF §9 is replaced by this one; what each stage contains is unchanged.

## D-029 Voice production and app icon

- **Owner's decisions (2026-12-19):**
  - **Voice:** Uhu's Azerbaijani lines are recorded by a **human voice actor**; Russian and English lines are generated with **TTS**. System and many TTS voices for az are missing or poor (D-008), so az gets a person.
  - **App icon:** **Uhu over a checkerboard**, the concept in `docs/ASSET_PROMPTS.md` §3.5.
- **Consequences:** Uhu cannot be the same voice in all three languages. The az actor and the ru/en TTS voices are matched on character instead: age, pitch, a smile in the voice (ASSET_PROMPTS §6.1). Each TTS voice needs a commercial licence that allows use in a children's app, and TTS scripts carry no child data (the nickname is never spoken, D-027). Recordings and generated files go to the same place, `assets/audio/{lang}/{key}.m4a`; `tools/voice_lines.dart` exports the script and lists what is still missing.

## D-030 Hybrid pieces: classic chess silhouettes with animal faces

- **Owner's decision (2026-12-19):** pieces become **hybrid**. Each piece keeps the **classic chess silhouette** of its kind (pawn, rook, knight, bishop, queen, king) with the animal's face and details on it, so a child recognises the piece on a real board at home. The animal names (Bunny, Beaver, Pony, Little elephant, Fox, Lion) and the Sun/Moon team cues stay.
- **Why:** with animal-shaped pieces a child learns the forest characters but not the shapes of the pieces on a real board.
- **What changes:** the code-painted placeholders (`animal_shapes.dart`), hat positions for costumes (`costume_painter.dart`: the king's and queen's hats sit beside the crown), board.md §3.2 and the piece prompts in `docs/ASSET_PROMPTS.md`. Manifest keys (`piece.sun.*`, `piece.moon.*`) are unchanged.
- **Still to do:** lesson lines, voice lines and sticker facts that describe the animals by their old body shapes (ears, tails, mane as the way to tell pieces apart) need a content pass; the animal names themselves stay.
- **Reverted (2026-12-19):** the owner reverted this decision the same day. Animal pieces stay. The hybrid placeholders, docs and goldens were undone; this entry is kept as history.

## D-031 Full games in the 3–5 mode (owner, 2026-12-20)

- **Owner's decision**, replacing PROJECT_BRIEF §3.3 "the 3–5 mode has no full game with the computer" and the last line of D-023: children of 3–5 play the same full 8×8 game against the same four forest opponents, chosen from the map's play button.
- **No words in 3–5:** the opponent list shows faces and strength paws only; the game shows the opponent's face (it grows while thinking), no name or "your turn" text. Screen readers still hear the name and the state. Uhu's voice lines are the same as in 6–10.
- **Tap targets:** every button on these screens is 64 pt in 3–5. The board squares cannot be: a full board on a phone has squares of about 37 pt (320 pt wide phone) to 46 pt, a known exception to CLAUDE.md §3.5 that the owner chose with the 8×8 board. Tap and drag both work; promotion is automatic (Fox), as on all 3–5 boards.
- **Unchanged:** strength levels, unlimited take-back and hints, the star for a win, unfinished games kept per opponent (shared by both modes).

## D-032 App icon and launch screen (owner, 2026-12-21)

- **Owner's decision**, replacing the icon concept of D-029 and ASSET_PROMPTS §3.5: the app icon is the owner's drawing of Uhu with round glasses and a checkered bow tie on forest green `#195B50` (`tools/app_icon/uhu.svg`).
- **One source, generated files:** `tools/app_icon/make_icons.sh` (macOS: Quick Look draws the SVG, ImageMagick resizes) writes every iOS icon size, the iOS launch image, the Android legacy icons, the Android adaptive foreground (`uhu_adaptive.svg`: the same owl inside the 66 dp safe zone), the Android launch owl and `docs/store/play_icon_512.png`. All PNGs are opaque. To change the icon, edit the SVGs and run the script again.
- **Launch screen:** Uhu on the same green on both platforms (iOS storyboard; Android `launch_background` and, from Android 12, the system splash with the adaptive foreground). The map follows directly.
- **Not done:** no Android 13 monochrome (themed) icon layer; Android then shows the normal icon.

## D-033 Text size caps stay (owner, 2026-12-21)

- **Owner's decision:** the text in Uhu's bubble keeps growing only up to 1.5× (`UhuBubble.scalerOf`), the map glade labels and mini-game text only up to 1.3×, even when the phone asks for larger text. Everything else follows the system setting up to 2×.
- **Why:** these texts sit on pictures and boards with fixed room; larger text breaks the layout. Uhu reads every bubble aloud, and in the 3–5 mode there is no text at all, so the voice, not the size, carries the meaning.
- **Known gap:** WCAG 1.4.4 asks for 200 %; this is a deliberate exception for these three places. Revisit if real users with low vision report problems.

## D-034 The current screen survives process death (owner, 2026-12-22)

- **Found on the Android emulator (2026-12-21):** when the system ended the app in the background, it reopened on the map.
- **Owner's decision:** route-level restoration. The system keeps the current go_router location and hands it back, so the child returns to the same screen. State inside a screen is not restored: a lesson starts again at its first task, a mini-level from its start (lessons last 2–3 minutes; restoring the task index was not worth the cost). Unfinished games still come back from the database.
- **How:** `restorationScopeId` on `MaterialApp.router` and `GoRouter` (`lib/app/app.dart`, `lib/app/router.dart`), restoration ids on the custom pages, and on iOS `restorationIdentifier` on the `FlutterViewController` in `Main.storyboard`. Nothing is stored by the app itself; a normal launch from the icon opens the map as before.
- **Parent zone:** never restored. The first route a router resolves is the only one that can come from saved state; if it is under `/grown-ups`, the map opens instead (the gate is never restored open either way). Enter the zone with `go`, never `push`, or a restored pushed page would skip that check. Bedtime still wins over a restored route.
- **Checked:** 25 widget tests (`test/app/screen_restoration_test.dart`, `screen_restoration_edge_test.dart`); Android 16 emulator (`adb shell am kill` while in the background, then recents: lesson back, zone → map, normal start → map); iPhone 17 simulator (SIGKILL in the background: lesson back).
- **Known:** a restored child screen skips the welcome if setup was undone while the process was dead. Only the debug menu can undo setup; "Delete all data" restarts in-process and lands on the welcome.

## D-035 Mate in two (2026-12-27)

- **New mini-game** `mate_in_two` (6–10 only, six levels), as PROJECT_BRIEF §2 asks, and five more levels of `mate_in_one` (eight now). A new sticker, `game_mate_in_two`; the `game_mate_in_one` sticker now needs all eight levels, as its hint says "in every game". Stickers are computed from progress, so on test installs with only the first three levels done it is locked again; the app is not published yet, so no child loses one.
- **Exact judging:** `Position.forcesMate` in `lib/chess/` looks at every reply. The computer player's search is limited by visited positions and could be wrong, so it is not used here. A child who finds another correct first move is right too.
- **No failure state:** a first move that does not force mate bounces back like a wrong move elsewhere, so the child never plays on in a puzzle that cannot be won.
- **Visible hint in 6–10:** after two misses in a step the animal to move lights up, never the target square. Other junior mini-games have no glow (D-018); two moves are hard enough to need more than a spoken clue.

## D-036 The bridge to real chess pieces (owner, 2026-12-27)

- **Why:** the animals teach the rules, but neither their shapes nor their names help a child in front of a real chess set (the worry behind D-030). The owner chose a bridge; the animals themselves stay as they are.
- **Chapter 14, `classic`** (6–10 only, after the first game): three lessons in which the animals turn into king, queen, rook, bishop, knight and pawn on the board, and a game against the Hedgehog with real pieces. The Sun pieces are white and the Moon pieces black, and Uhu says so; both keep their badge, so the teams never differ by color alone.
- **A switch in games:** the Pony and the knight at the top of every 6–10 game. It can be used at any moment, also in the middle of a game, and is kept per profile (`classic_pieces`, database schema v5, default off). It is open from the start, not a reward: a child who already knows real chess needs it on the first day. A game lesson can open with one look without changing the stored choice.
- **Only games follow the switch.** Lessons, mini-games and daily quests always show what Uhu names in them. 3–5 has no switch and always plays with the animals.
- **Names follow the look:** screen reader labels, move announcements and the promotion question say "rook" when a rook is shown, and Uhu's check line names the king.
- **How:** `PieceSet` + `PieceSetScope` around a board, as with costumes and board themes. Shapes are painted (`classic_shapes.dart`). Real pieces wear no costumes.

## D-037 A switch for letters and numbers on the board (owner, 2026-12-27)

- **Where:** parent zone, the former "Language and sound" screen, now called "Settings", under a new heading "Board". 6–10 only: 3–5 boards never have letters, so the row is not shown there.
- **On by default**, because games and mini-games have always shown them. Kept per profile (`coordinates`, database schema v6). It applies at once to games, mini-games and daily quests.
- **Lessons do not follow it.** The lessons about square names always show the letters (`showCoordinates: on`); the others stay without, so nothing distracts from their task. The help line under the switch says so.
- Screen readers always say the square names, whatever the setting.

## D-038 ElevenLabs for the voice lines

- **Owner's request (2026-12-29):** generate the voice lines with ElevenLabs, Azerbaijani included. This replaces the human actor for az of D-029 if the Azerbaijani result is good enough to a native speaker.
- **How:** `tools/elevenlabs_voice.py` (model `eleven_v3`) makes the files on the developer's Mac; the app ships them and calls no service. Steps: `docs/l10n/ELEVENLABS.md`.
- **Open:** ElevenLabs' Use Policy (updated 2026-10-09) prohibits apps directed at under-18s without their written approval. Get it before publishing; it also needs a plan with a commercial license (Starter or higher).
- **English (2026-12-31):** the owner chose Azure `en-US-Tiana:DragonHDFlashLatestNeural`; `tools/azure_voice.py` makes these files. Azerbaijani: the owner liked neither Azure voice.

English voice (2027-01-01): all 1129 lines outside `uhu.playground.*` are in `assets/audio/en/` (24 MB), made with `tools/azure_voice.py`. The owner approved the sound of `uhu.lesson.board.t1.intro`. Not decided: whether the parent zone must say the voice is AI-generated (Azure's transparency note mentions disclosure).
