# Handoff: after Stage 7, before Stage 8

Short notes for the developer who takes over. Rules: `CLAUDE.md`. What to build: `docs/PROJECT_BRIEF.md` (§9, stages). Why things are as they are: `docs/DECISIONS.md`.

## Where we are

Stages 0–7 are built. Stage 7 (D-027) added the child's profile (name, age), the full parent area (progress, weak topics, time in the app, daily limit, sound/music/voice switches, "Delete all data") and the bedtime screen. Stage 6 (D-026) added stickers and the album, costumes, board themes, the daily quest and the reward cards after a level.

| Topic | Read |
|---|---|
| Screens and drawing specs | `docs/ux/rewards.md` |
| Reward and quest data | `docs/content/REWARDS_SCHEMA.md` |
| Data layer | `lib/data/rewards/`, `lib/data/daily/`, `lib/data/usage/`, `lib/data/progress/profile_repository.dart`, database schema v4 |
| Screens | `lib/features/rewards/`, `lib/features/daily/`, `lib/features/parent_zone/`, `lib/features/bedtime/` |

## Setup

- Flutter **3.41.3** / Dart 3.11.1. Do not upgrade alone: `pubspec.lock` and the golden images belong to this version (D-022).
- `flutter pub get`, `flutter gen-l10n`, then run the app. `tools/ci.sh` runs every check and must be green before a push to `main`.
- Generated localizations are not committed. `app_database.g.dart` is.
- Only iOS builds have been verified; there was no Android SDK on the build machine.

## Next: Stage 8

Subscriptions and purchases behind the parental gate (brief §4). Before `kUnlockAll` becomes false, read the Stage 8 notes in D-026: rewards do not respect paid access yet. Before the gate guards purchases, links or sign-in, give it a harder question or a pause after misses, and add a licenses entry behind it (D-024). Parent sign-in (email / Apple / Google) is still out of scope.

Stage 7 leftovers:

- The privacy policy has to list everything in D-026 and D-027 (name and age, time per day, the limit and switches, backups).
- Music: the switch is stored, but there is no music player yet.
- Azerbaijani for a native speaker: the bedtime line uses "Şirin yuxular" (alternative: "Xoş yuxular"), and the other new parent-area strings.
- `lib/main.dart` only starts things; `AppRoot` (`lib/app/app_root.dart`) holds the providers and does the restart after "Delete all data".
- Check on a real phone: the bedtime screen with VoiceOver / TalkBack, the limit across midnight, "Delete all data" followed by the first launch, and that the keyboard does not suggest the child's name elsewhere.

## Still open

- Azerbaijani words for a native speaker: `docs/l10n/GLOSSARY.md`, items 24–31, and the lines `uhu.daily.hint.side_hop_j`, `uhu.daily.intro.side_hop_j` and `uhu.sticker.fox.hint`.
- No recorded voice yet: the app uses the device's voice, or pictures when there is none.
- Needs a real phone: VoiceOver / TalkBack, voice and sound, haptics, map scrolling on an old device, an app kill right after choosing a costume.
- The map ignores taps while a page above it is closing (`lib/core/routing/leaving_pages.dart`), so a double tap does not open something else. Other lists, such as the mini-games hub, do not have this yet: wrap them in `CalmAfterLeaving`. A cancelled back swipe and the reduced-motion case have no test.
- The last QA fixes were looked at on an iPhone 17 simulator: a counting level, double tap on Map, the wardrobe in both modes. Only tests cover small phones and the voice after leaving with two buttons pressed at once.
