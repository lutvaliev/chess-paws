<p align="center">
  <img src="docs/store/play_icon_512.png" width="128" alt="Chess Paws icon: Uhu the owl">
</p>

<h1 align="center">Chess Paws</h1>

<p align="center">
  A chess app for children aged 3–10. They learn chess in a forest world of animal pieces, guided by Uhu the owl.<br>
  <b>Flutter · iOS + Android · Azerbaijani, Russian, English · offline · no ads · no tracking</b>
</p>

<p align="center">
  <img src="docs/screenshots/map.png" width="180" alt="The forest map: a path of lesson stones with stars">
  <img src="docs/screenshots/lesson.png" width="180" alt="A lesson for ages 3-5 on a 3x3 board">
  <img src="docs/screenshots/game.png" width="180" alt="A full game against the Wolf">
  <img src="docs/screenshots/album.png" width="180" alt="The sticker album">
</p>

---

## Contents

- [The idea](#the-idea)
- [Two age modes](#two-age-modes)
- [What is inside](#what-is-inside)
  - [Lessons](#lessons)
  - [Mini-games](#mini-games)
  - [Playing against the forest](#playing-against-the-forest)
  - [Rewards and the daily quest](#rewards-and-the-daily-quest)
  - [For grown-ups](#for-grown-ups)
- [Privacy and safety](#privacy-and-safety)
- [Status and road to release](#status-and-road-to-release)
- [Getting started](#getting-started)
- [Checks and tools](#checks-and-tools)
- [Architecture](#architecture)
- [Content is data](#content-is-data)
- [Voice, pictures and sounds](#voice-pictures-and-sounds)
- [Languages](#languages)
- [Tests](#tests)
- [How we work](#how-we-work)
- [Documentation](#documentation)
- [License](#license)

---

## The idea

Chess is hard to teach to a four-year-old. Chess Paws makes it a walk through a forest.

- The pieces are **animals**. Each moves the way its chess piece does.
- **Uhu the owl** explains every step aloud and shows it first. Then it is the child's turn.
- The forest **map** is a path of stones. Every stone is a short lesson of 2–5 minutes, and every glade is a chapter.
- **Mistakes are never punished.** A wrong move gets a gentle hint and a sparkling square, never a red cross or a sad sound.
- The board grows with the child: **3×3, 4×4 and 5×5** for the smallest, the real **8×8** later.

| Chess piece | Chess Paws | Why |
|---|---|---|
| Pawn | **Bunny** | hops forward, one square at a time |
| Rook | **Beaver** | walks straight, like along a log |
| Bishop | **Little elephant** | walks on slanted lines |
| Knight | **Pony** | jumps in an "L", over anything |
| Queen | **Fox** | the strongest helper: straight and slanted |
| King | **Lion** | small steps, never into danger |

The two teams are **Sun** (white, warm orange) and **Moon** (black, purple). Pieces that can be taken are "Moon animals", and "check" is "the Lion is in danger".

## Two age modes

The family chooses the mode on first launch and can change it later in the parent zone.

| | **3–5** | **6–10** |
|---|---|---|
| Text on screen | none: every instruction is spoken, with a "say it again" button | short text, always with voice |
| Boards in lessons | 3×3 to 5×5, at most a few pieces | up to 8×8 |
| Topics | chapters 1–8: the board, each animal, who is worth more | all 14 chapters, up to checkmate, castling, en passant, stalemate, and the classic chess pieces |
| Tap targets | at least 64 pt | at least 48 pt |
| Promotion | automatic (a Fox) | the child picks the animal |
| Full games | yes, with faces instead of names (D-031) | yes |

## What is inside

### Lessons

**14 chapters, 61 lessons.** Every lesson is built from a few task types: *watch* (Uhu shows), *reach a square*, *take an animal*, *tap every square it can go to*, *collect carrots*. Chapter 13 ends with a real game against the Hedgehog. In chapter 14 every animal turns into its classic chess piece.

| # | Chapter | 3–5 | 6–10 |
|---|---|:-:|:-:|
| 1 | Meet the board | 3 | 3 |
| 2 | The Bunny | 2 | 3 |
| 3 | The Beaver | 3 | 3 |
| 4 | The Little elephant | 3 | 3 |
| 5 | The Fox | 2 | 3 |
| 6 | The Pony | 2 | 3 |
| 7 | The Lion | 2 | 3 |
| 8 | Who is worth more? (piece values) | 2 | 2 |
| 9 | Check! | – | 3 |
| 10 | Checkmate! | – | 3 |
| 11 | Special moves (castling, promotion, en passant) | – | 3 |
| 12 | Stalemate and draw | – | 2 |
| 13 | The first game | – | 4 |
| 14 | Real chess: every animal and its classic piece | – | 4 |

Every lesson is checked by a test: its positions are legal, and the child can solve it.

### Mini-games

<img src="docs/screenshots/minigames.png" width="160" align="right" alt="Mini-games list">
<img src="docs/screenshots/carrots.png" width="160" align="right" alt="Collect the carrots with the Beaver">

Seven games. Each has three levels per age, Mate in one has eight and Mate in two has six:

| Game | What the child does | Ages |
|---|---|---|
| **Collect the carrots** | take every carrot with one animal in as few moves as possible | 3–5, 6–10 |
| **Hide the Lion** | move the Lion to a square nobody attacks | 3–5, 6–10 |
| **Bunny battle** | Bunnies only: the first to reach the far side wins | 3–5, 6–10 |
| **Where can it go?** | tap every square an animal can reach | 3–5, 6–10 |
| **Count the threats** | how many Moon animals attack this square? | 6–10 |
| **Mate in one** | find the one move that wins | 6–10 |
| **Mate in two** | find the first move, wait for the answer, then checkmate | 6–10 |

<br clear="right">

### Playing against the forest

<img src="docs/screenshots/opponents.png" width="160" align="right" alt="Choosing an opponent">

Four forest friends play full games of chess. The AI runs in a background isolate, so the board never freezes.

| Opponent | Strength | How it plays |
|---|:-:|---|
| **Hedgehog** | 1 of 4 | looks one move ahead, often plays a random move |
| **Badger** | 2 of 4 | one move ahead, fewer mistakes |
| **Wolf** | 3 of 4 | two moves ahead, rare mistakes |
| **Bear** | 4 of 4 | three moves ahead, no deliberate mistakes |

- Take-backs and hints are unlimited.
- A win earns a star.
- An unfinished game is kept for each opponent and can be continued later.

<br clear="right">

### Rewards and the daily quest

- **Stars** for every lesson and level: in the 6–10 mode 1 to 3, by how many hints were needed (and moves, in carrot games); the 3–5 mode always gets three.
- A **sticker album** with one sticker per animal and per chapter.
- **Costumes** for the animals (scarves, hats) and **board themes**.
- A **daily quest**: one short task a day, chosen from 52, built only from what the child has already learned.

Nothing pushes the child. There are no streaks to lose, no loot boxes, no timers and no "last chance".

### For grown-ups

Behind a **parental gate**: hold a button for 3 seconds, then type a number written in words.

- **Progress:** levels completed, stars, topics to practise, play time today and for the last 7 days. The child is never compared with other children.
- **Child profile:** an optional nickname (only shown, never spoken), favourite animal, age mode.
- **Settings:** language (az / ru / en), sound effects, Uhu's voice, letters and numbers on the board (6–10).
- **Daily time limit:** 15–60 minutes. When it runs out, Uhu kindly puts the animals to sleep, with no countdown and no warning to the child. A grown-up can add time.
- **Data and licenses:** what is stored, the **Privacy** page, open-source licenses and **Delete all data**.

## Privacy and safety

This is a kids' app. It aims at Apple's **Kids Category**, Google Play's **Families policy**, **COPPA** and **GDPR-K**. The rules are in [`CLAUDE.md`](CLAUDE.md) §3:

- **No ads, no analytics, no tracking, no advertising ID, no accounts.**
- **Nothing leaves the device.** The app makes no network calls and asks for no permissions.
- A **parental gate** stands in front of settings, and later in front of purchases and links.
- **No dark patterns** and no punishment, for mistakes or for missed days.
- **Minimal data:** no real name, no birth date, no photos, no location. The nickname stays on the device.
- **No GPL/AGPL dependencies.** Every new package is checked.

Read more:

- [`docs/PRIVACY_POLICY_DRAFT.md`](docs/PRIVACY_POLICY_DRAFT.md): the privacy policy draft.
- The **Privacy** page inside the app, in the parent zone.

## Status and road to release

| Stage | Content | |
|---|---|---|
| 0 | Project, architecture, localization, CI | ✅ |
| 1 | Chess core: all rules, small boards, FEN/UCI, perft | ✅ |
| 2 | Board and animal pieces, drag and tap, sounds, haptics | ✅ |
| 3 | Lesson engine, forest map, first chapters | ✅ |
| 4 | Mini-games | ✅ |
| 5 | Playing against the computer | ✅ |
| 6 | Rewards, album, costumes, daily quest | ✅ |
| 7 | Profile, age modes, parent zone, time limit | ✅ |
| 10 | All lessons, asset prompts, voice-line export, asset check | ✅ |
| 11 | Polish: icon, launch screen, accessibility, performance, privacy page, release docs | ✅ |
| 8 | Subscription and paywall | ⏸ postponed (D-028) |
| 9 | Optional cloud sync for parents | ⏸ postponed (D-028) |

**v1 is planned as a fully free release** (`kUnlockAll = true`, no purchases). Still to do before the stores:

- [ ] Uhu's recorded voice in az, ru and en. Until then the app uses the device's voice; see [`docs/l10n/VOICE_SAMPLE.md`](docs/l10n/VOICE_SAMPLE.md).
- [ ] The first Android build and its checks: there is no Android SDK on the build machine yet.
- [ ] Developer name, contact email and policy date. `tools/release_check.dart` blocks a release without them.
- [ ] A native speaker's check of the Azerbaijani terms ([`docs/l10n/GLOSSARY.md`](docs/l10n/GLOSSARY.md)).
- [ ] Store accounts, store listings and screenshots, then TestFlight and Play testing on real phones.

The full list, with who does what, is in [`docs/RELEASE_CHECKLIST.md`](docs/RELEASE_CHECKLIST.md).

## Getting started

**Requirements**

| Tool | Version | Note |
|---|---|---|
| Flutter | **3.41.3** (Dart 3.11) | exactly this one: `pubspec.lock` and the golden images belong to it (D-022) |
| Xcode | 26 or later | required for App Store uploads |
| Android SDK | API 36 | target required by Google Play for new apps; not verified yet |

**Run**

```bash
git clone https://github.com/lutvaliev/chess-paws.git
cd chess-paws
flutter pub get
flutter gen-l10n
flutter run            # pick a simulator or a device
```

- Generated localizations are not committed; `flutter gen-l10n`, `flutter run` or `flutter test` creates them.
- `app_database.g.dart` (Drift) is committed. After changing the database schema, run `dart run build_runner build --delete-conflicting-outputs`.
- In debug builds the map has a small **developer menu** (bug icon) with a playground of test boards and a progress reset. Release builds do not contain it (`kShowPlayground = kDebugMode`).

## Checks and tools

| Command | What it does |
|---|---|
| `tools/ci.sh` | Format check, `flutter analyze`, every test with coverage. **Must be green before `main`.** |
| `tools/coverage_chess.sh` | Coverage of `lib/chess/`, which must stay at least 90 % |
| `dart run tools/check_assets.dart` | Every file in the manifest exists and every content key is listed; placeholders per kind |
| `dart run tools/voice_lines.dart export` | The voice script for recording: `build/voice_lines.csv` (key, az, ru, en, notes) |
| `dart run tools/voice_lines.dart missing [az] [ru] [en]` | Voice lines that have no recording yet |
| `dart run tools/release_check.dart` | Release only: contact data is filled in and the flags are right for a store build |
| `tools/app_icon/make_icons.sh` | Rebuilds every app icon and launch image from the SVGs (macOS) |
| `dart run tools/gen_placeholder_sfx.dart` | Regenerates the placeholder sound effects (macOS) |

## Architecture

```mermaid
flowchart TD
    UI["features/<br>map · lessons · minigames · play_vs_ai<br>rewards · daily · parent_zone · onboarding · bedtime"]
    CORE["core/<br>board · voice · audio · routing<br>settings · theme · widgets"]
    DATA["data/<br>Drift database · repositories"]
    CHESS["chess/<br>pure Dart: rules · moves · AI<br>(no Flutter)"]
    CONTENT[("assets/content/<br>lessons · games · quests (JSON)")]
    UI --> CORE
    UI --> DATA
    UI --> CHESS
    CORE --> CHESS
    DATA --> CONTENT
```

```
lib/
  app/        root widget, router (go_router), theme, startup
  core/       board widget, voice and sound, haptics, routing helpers,
              settings, screen time, shared widgets and the forest art
  chess/      PURE DART: positions, move generation, all rules, FEN/UCI,
              perft, the AI search. Never imports Flutter.
  features/   one folder per screen area; features never import each other
  data/       Drift (SQLite) database, repositories, delete-all
  l10n/       ARB files for az, ru, en
assets/
  content/    lessons, chapters, mini-games, daily quests, rewards, voice lines
  audio/      voice recordings per language and sound effects
  fonts/      Nunito (OFL)
  manifest.yaml   every picture and sound by key
docs/         brief, decisions, UX specs, content schemas, privacy, release
tools/        CI, asset and voice tools, release check, icon generator
test/         mirrors lib/, plus content, architecture and golden tests
```

**Rules that keep it that way** (checked by tests in `test/architecture/`):

- `lib/chess/` never imports Flutter and runs with plain `dart test`.
- Features talk to each other only through `core/`, `data/` and the router.
- The game screen talks to an opponent only through `GameSession` / `Opponent`. That covers the local AI, two players on one phone, and later an online opponent.
- Every progress record is keyed by `profileId`. There is one profile now; more can come later.

**Tech choices**, each recorded in [`docs/DECISIONS.md`](docs/DECISIONS.md):

| Area | Choice | Decision |
|---|---|---|
| State | Riverpod | — |
| Navigation | go_router | — |
| Storage | Drift (SQLite), offline-first | D-001 |
| Chess rules | own pure-Dart core; the `chess` package only as a test oracle | D-003 |
| Lints | `very_good_analysis` | D-010 |
| Localization | `flutter_localizations` + ARB | — |
| Cloud (later) | Supabase, deferred | D-002 |
| Purchases (later) | `in_app_purchase` | D-006 |

## Content is data

Lessons, mini-game levels, daily quests and rewards are JSON files in `assets/content/`. **Adding a lesson needs no code change.** A lesson is a list of tasks on a position, and every line Uhu says is a voice key:

```json
{
  "id": "bunny_t1",
  "chapterId": "bunny",
  "ageModes": ["toddler"],
  "titleVoiceKey": "uhu.lesson.bunny.t1.title",
  "intro": ["uhu.lesson.bunny.t1.intro"],
  "tasks": [
    {
      "id": "hop_demo",
      "type": "watch",
      "position": { "placement": "3/3/3/1P1", "sideToMove": "white" },
      "steps": [
        { "voice": "uhu.lesson.bunny.t1.hop_demo_1", "move": "b1b2" },
        { "voice": "uhu.lesson.bunny.t1.hop_demo_2", "move": "b2b3" }
      ]
    }
  ]
}
```

To add a lesson:

1. Write the JSON file, following the existing lessons and [`docs/content/LESSON_SCHEMA.md`](docs/content/LESSON_SCHEMA.md).
2. Add its id to the chapter in `assets/content/chapters.json`.
3. Add every new voice key in az, ru and en to `assets/content/voice_lines.json`.
4. Run the tests. They check the schema, that every key exists in all three languages, and that the lesson can be solved.

Rewards and quests have their own schema: [`docs/content/REWARDS_SCHEMA.md`](docs/content/REWARDS_SCHEMA.md).

## Voice, pictures and sounds

- **Voice.** Uhu has about **1 050 lines** in each language. Each line is a key, such as `uhu.map.idle`, mapped to `assets/audio/{az,ru,en}/{key}.m4a`.
  - The app plays the recording when it exists.
  - Otherwise it uses the device's own speech engine. On Android only offline voices are used.
  - When no voice is available at all, Uhu points at the thing to tap.
  - Recording briefs are in [`docs/ASSET_PROMPTS.md`](docs/ASSET_PROMPTS.md) §6.
- **Pictures.** The pieces and the forest are drawn in code. Every picture and sound goes through [`assets/manifest.yaml`](assets/manifest.yaml), so a final file replaces a placeholder without touching code. `tools/check_assets.dart` counts what is still a placeholder.
- **App icon.** Uhu with glasses and a checkered bow tie (D-032). The source is `tools/app_icon/uhu.svg`.

## Languages

Azerbaijani, Russian and English, for both the interface and Uhu's voice.

- **Interface strings:** ARB files in `lib/l10n/`. Nothing user-facing is hardcoded.
- **Voice lines:** `assets/content/voice_lines.json`. Each line has az, ru and en text and a note for the voice actor.
- **Terms:** [`docs/l10n/GLOSSARY.md`](docs/l10n/GLOSSARY.md) fixes the terms, like animal names and "the Lion is in danger" instead of "check". It also lists the Azerbaijani words that still wait for a native speaker.
- **Tests:** every page is checked at 320 pt width with large text in all three languages. No overflow is allowed, and no word may break in the middle.

## Tests

About **2 700 tests**:

| Area | What is covered |
|---|---|
| `test/chess/` | every rule, including perft counts on standard positions; small boards; the AI; ≥ 90 % coverage |
| `test/content/` | every lesson, level and quest: valid schema, legal positions, solvable, all voice keys in three languages |
| `test/features/` | every screen: behaviour, double taps, back gestures, time limit, data deletion |
| goldens | screens on a 320×568 phone and an iPhone 17, both age modes, large text |
| `test/architecture/` | layer rules: no Flutter in `lib/chess/`, no feature-to-feature imports |
| `test/tools/` | the asset, voice and release tools |

## How we work

The work goes in **stages** (brief §9). Each stage is built on a branch. It is merged into `main` only when `tools/ci.sh` is green and the owner has approved.

The project is built with **Claude Code**. The main session plans the stage and hands the work to subagents in [`.claude/agents/`](.claude/agents/):

| Role | Agents |
|---|---|
| Build | `flutter-developer`, `chess-engine-specialist` |
| Design and content | `ux-designer`, `learning-content-designer`, `localization-specialist` |
| Review | `code-reviewer`, `qa-engineer`, `security-privacy-reviewer` |

Every change is reviewed for code quality and tested. Anything that touches data, storage, links or dependencies also gets a privacy review.

Other coding agents start from [`AGENTS.md`](AGENTS.md). Code, comments, commit messages and docs are in English.

## Documentation

| Document | What it holds |
|---|---|
| [`docs/PROJECT_BRIEF.md`](docs/PROJECT_BRIEF.md) | The product brief; the source of truth for *what* to build (Russian) |
| [`CLAUDE.md`](CLAUDE.md) | Project rules, architecture, Definition of Done, workflow |
| [`docs/HANDOFF.md`](docs/HANDOFF.md) | Where the work stands and what is open |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Every architecture and product decision, D-001 to D-033 |
| [`docs/ux/`](docs/ux/) | Screen specs: map, lesson, board, mini-games, rewards, parent zone |
| [`docs/content/`](docs/content/) | Lesson and reward schemas |
| [`docs/l10n/`](docs/l10n/) | Glossary, voice sample |
| [`docs/ASSET_PROMPTS.md`](docs/ASSET_PROMPTS.md) | Briefs for every picture, sound and voice |
| [`docs/PRIVACY_POLICY_DRAFT.md`](docs/PRIVACY_POLICY_DRAFT.md) | Privacy policy draft |
| [`docs/RELEASE_CHECKLIST.md`](docs/RELEASE_CHECKLIST.md) | The steps to the App Store and Google Play |
| [`docs/ONLINE_ROADMAP.md`](docs/ONLINE_ROADMAP.md) | How online features could come later, safely |

## License

No license has been chosen yet. All rights reserved.
