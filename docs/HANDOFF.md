# Handoff: after Stage 6, before Stage 7

Short notes for the developer who takes over. Rules: `CLAUDE.md`. What to build: `docs/PROJECT_BRIEF.md` (§9, stages). Why things are as they are: `docs/DECISIONS.md`.

## Where we are

Stages 0–6 are built. Stage 6 (D-026) added stickers and the album, costumes, board themes, the daily quest and the reward cards after a level.

| Topic | Read |
|---|---|
| Screens and drawing specs | `docs/ux/rewards.md` |
| Reward and quest data | `docs/content/REWARDS_SCHEMA.md` |
| Data layer | `lib/data/rewards/`, `lib/data/daily/`, database schema v3 |
| Screens | `lib/features/rewards/`, `lib/features/daily/` |

## Setup

- Flutter **3.41.3** / Dart 3.11.1. Do not upgrade alone: `pubspec.lock` and the golden images belong to this version (D-022).
- `flutter pub get`, `flutter gen-l10n`, then run the app. `tools/ci.sh` runs every check and must be green before a push to `main`.
- Generated localizations are not committed. `app_database.g.dart` is.
- Only iOS builds have been verified; there was no Android SDK on the build machine.

## Next: Stage 7

Profile, age modes, parent zone, parental gate, screen-time limit (brief §3.6, §3.7). Start from `lib/features/parent_zone/` and D-024. Carry-overs from Stage 6 are at the end of D-026:

- "Delete all data" must clear all four tables at once and leave nothing recoverable.
- What the privacy policy has to list.
- Revisit the backup rules once the child's name is stored (D-020).

Before Stage 8 switches purchases on, read the Stage 8 notes in D-026: rewards do not respect paid access yet.

## Still open

- Azerbaijani words for a native speaker: `docs/l10n/GLOSSARY.md`, items 24–31, and the lines `uhu.daily.hint.side_hop_j`, `uhu.daily.intro.side_hop_j` and `uhu.sticker.fox.hint`.
- No recorded voice yet: the app uses the device's voice, or pictures when there is none.
- Needs a real phone: VoiceOver / TalkBack, voice and sound, haptics, map scrolling on an old device, an app kill right after choosing a costume.
- The map ignores taps while a page above it is closing (`lib/core/routing/leaving_pages.dart`), so a double tap does not open something else. Other lists, such as the mini-games hub, do not have this yet: wrap them in `CalmAfterLeaving`. A cancelled back swipe and the reduced-motion case have no test.
- The last QA fixes were looked at on an iPhone 17 simulator: a counting level, double tap on Map, the wardrobe in both modes. Only tests cover small phones and the voice after leaving with two buttons pressed at once.
