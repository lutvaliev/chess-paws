<p align="center">
  <img src="docs/store/play_icon_512.png" width="128" alt="Chess Paws icon: Uhu the owl">
</p>

<h1 align="center">Chess Paws</h1>

<p align="center">
  A chess app for children aged 3–10. They learn chess in a forest world of animal pieces, guided by Uhu the owl.<br>
  Flutter · iOS + Android · Azerbaijani, Russian, English · offline, no ads, no tracking
</p>

---

## What it is

Children walk a forest path of chapters. Every stone on the path is a short lesson: Uhu explains, shows, and the child tries it on the board. Mistakes are never punished, only gently hinted at.

**The pieces are animals:**

| Chess | Chess Paws |
|---|---|
| Pawn | Bunny |
| Rook | Beaver |
| Bishop | Little elephant |
| Knight | Pony |
| Queen | Fox |
| King | Lion |

The two teams are **Sun** (white) and **Moon** (black).

**Two age modes:**

- **3–5:** no text at all; every instruction is spoken, with a "say it again" button. Small boards, big tap targets (64 pt), at most a few pieces per task. Full games are allowed too (D-031).
- **6–10:** short text with voice, the full rules up to checkmate, castling, en passant and stalemate.

## Features

- **13 chapters, 57 lessons:** the board, each animal, piece values, check, checkmate, special moves, stalemate and draw, the first full game. The last lesson is a real game against the Hedgehog.
- **Mini-games:** collect carrots, hide the Lion, Bunny battle, where can it go, count the threats, mate in one. Each has levels for both age modes.
- **Play against the forest:** four computer opponents (Hedgehog, Badger, Wolf, Bear) with unlimited take-backs and hints. The AI runs in a background isolate.
- **Rewards:** stars, a sticker album, costumes for the animals, board themes and a daily quest. No streaks, no loot boxes, no pressure.
- **For grown-ups** (behind a parental gate): progress, child profile, language and sound, a daily time limit with a gentle bedtime screen, privacy information, "Delete all data".

## Privacy and safety

This is a kids' app, aiming at Apple's Kids Category and Google Play's Families policy. The rules are in `CLAUDE.md` §3:

- No ads, no analytics, no tracking, no advertising ID, no accounts.
- Everything stays on the device. The app makes no network calls and asks for no permissions.
- A parental gate stands in front of settings and anything for grown-ups.
- No dark patterns, and no punishment for mistakes or missed days.

Details: [`docs/PRIVACY_POLICY_DRAFT.md`](docs/PRIVACY_POLICY_DRAFT.md).

## Status

| Stage | | |
|---|---|---|
| 0–7 | Project, chess core, board, lessons and map, mini-games, AI, rewards, parent zone | ✅ done |
| 10 | All lesson content, asset prompts, voice-line export, asset check | ✅ done |
| 11 | Polish: icon and launch screen, accessibility, performance, privacy page, release docs | ✅ done |
| 8 | Subscription and paywall | ⏸ postponed (D-028) |
| 9 | Optional cloud sync | ⏸ postponed (D-028) |

v1 is planned as a fully free release. **Before the stores:** recorded voice for Uhu in all three languages (the app uses the device's voice until then), the first Android build, and testing on real phones. The full list is in [`docs/RELEASE_CHECKLIST.md`](docs/RELEASE_CHECKLIST.md).

## Getting started

Requirements:

- **Flutter 3.41.3** (Dart 3.11). Use this exact version: `pubspec.lock` and the golden images belong to it (D-022).
- **Xcode 26** or later for iOS.
- **Android SDK** for Android. The Android build has not been verified yet.

```bash
flutter pub get
flutter gen-l10n
flutter run            # on a simulator or a device
```

Generated localizations are not committed; `flutter gen-l10n` (or any `flutter run` / `flutter test`) creates them.

## Checks

```bash
tools/ci.sh                          # format, analyze, all tests (must be green before main)
tools/coverage_chess.sh              # lib/chess coverage, at least 90 %
dart run tools/check_assets.dart     # every asset in the manifest exists; placeholders per kind
dart run tools/voice_lines.dart export    # voice script as build/voice_lines.csv
dart run tools/voice_lines.dart missing   # voice lines without a recording
dart run tools/release_check.dart    # release-only: contact data and flags are set
tools/app_icon/make_icons.sh         # regenerate every icon from the SVGs (macOS)
```

About 2 700 tests cover these areas:

- the chess rules, including perft;
- every lesson being solvable;
- the content files;
- the screens: goldens on small and large phones, all three languages, large text and reduced motion.

## Project layout

```
lib/
  app/        root widget, router, theme
  core/       shared widgets, board, audio, voice, routing, settings
  chess/      pure Dart: rules, move generation, AI (no Flutter imports)
  features/   map, lessons, minigames, play_vs_ai, rewards, daily,
              parent_zone, onboarding, bedtime, profile, playground (debug only)
  data/       Drift database, repositories
assets/
  content/    lessons, chapters, mini-games, daily quests, rewards, voice lines (JSON)
  audio/      voice recordings per language (az, ru, en) and sound effects
  manifest.yaml   every picture and sound, so placeholders swap without code changes
docs/         brief, decisions, UX specs, content schemas, privacy, release
tools/        CI, asset and voice tools, release check, icon generator
```

Lessons, mini-game levels and daily quests are **data**. Adding a lesson needs no code change: see [`docs/content/LESSON_SCHEMA.md`](docs/content/LESSON_SCHEMA.md).

**Tech:**

- Riverpod and go_router.
- Drift (SQLite) for local storage.
- `flutter_localizations` with ARB files.
- Our own pure-Dart chess core. The `chess` package is used only as a test oracle.

There are no GPL/AGPL dependencies.

## Documentation

| | |
|---|---|
| [`docs/PROJECT_BRIEF.md`](docs/PROJECT_BRIEF.md) | Product brief, the source of truth for what to build (Russian) |
| [`CLAUDE.md`](CLAUDE.md) | Project rules, architecture, Definition of Done, workflow |
| [`AGENTS.md`](AGENTS.md) | Instructions for other coding agents |
| [`docs/HANDOFF.md`](docs/HANDOFF.md) | Where the work stands and what is open |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Every architecture and product decision (D-001 …) |
| [`docs/ux/`](docs/ux/) | Screen specs |
| [`docs/content/`](docs/content/) | Lesson and reward data schemas |
| [`docs/l10n/GLOSSARY.md`](docs/l10n/GLOSSARY.md) | Terms in three languages, items for a native speaker |
| [`docs/ASSET_PROMPTS.md`](docs/ASSET_PROMPTS.md) | Briefs for every picture, sound and voice |
| [`docs/RELEASE_CHECKLIST.md`](docs/RELEASE_CHECKLIST.md) | Steps to the App Store and Google Play |
| [`docs/ONLINE_ROADMAP.md`](docs/ONLINE_ROADMAP.md) | How online features could come later, safely |

## How we work

Work is done in stages (brief §9), on a branch. `tools/ci.sh` must be green, and the owner approves before anything goes to `main`.

Claude Code subagents in `.claude/agents/` split the work:

- **Builders:** Flutter developer and chess engine specialist.
- **Design and content:** UX designer, learning content designer and localization specialist.
- **Reviewers:** code reviewer, QA engineer and security/privacy reviewer.

Code, comments and docs are in English.

## License

No license has been chosen yet. All rights reserved.
