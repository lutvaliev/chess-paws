# Handoff: after Stage 7, before Stage 8

Short notes for the developer who takes over. Rules: `CLAUDE.md`. What to build: `docs/PROJECT_BRIEF.md` (§9, stages). Why things are as they are: `docs/DECISIONS.md`.

## Where we are

Stages 0–7 are built. Stage 7 (D-027) added the parent zone behind the gate, the child profile with an optional nickname, progress, sound switches, the daily time limit with the bedtime screen, stored unfinished games and "Delete all data".

| Topic | Read |
|---|---|
| Screens and drawing specs | `docs/ux/rewards.md` |
| Reward and quest data | `docs/content/REWARDS_SCHEMA.md` |
| Data layer | `lib/data/rewards/`, `lib/data/daily/`, database schema v3 |
| Screens | `lib/features/rewards/`, `lib/features/daily/` |
| Parent zone, time limit, bedtime | `docs/ux/parent_zone.md` |
| Their code | `lib/features/parent_zone/`, `lib/features/bedtime/`, `lib/data/screen_time/`, `lib/data/erase/`, `lib/app/app_root.dart`, database schema v4 |

## Setup

- Flutter **3.41.3** / Dart 3.11.1. Do not upgrade alone: `pubspec.lock` and the golden images belong to this version (D-022).
- `flutter pub get`, `flutter gen-l10n`, then run the app. `tools/ci.sh` runs every check and must be green before a push to `main`.
- Generated localizations are not committed. `app_database.g.dart` is.
- Only iOS builds have been verified; there was no Android SDK on the build machine.

## Next: Stage 8

Subscription and paywall with a test store (brief §4, D-005, D-006). Before `kUnlockAll` becomes false:

- Rewards do not respect paid access yet: see the Stage 8 notes at the end of D-026.
- The gate question can be answered by a child who reads. Purchases, links and sign-in need a harder one (D-027).
- Only the first three chapters exist, and they are free. Until Stage 10 there is little to sell.

Every new table must be covered by "Delete all data"; a test fails if one is forgotten.

## Still open

- Azerbaijani words for a native speaker: `docs/l10n/GLOSSARY.md`, items 24–31, and the lines `uhu.daily.hint.side_hop_j`, `uhu.daily.intro.side_hop_j` and `uhu.sticker.fox.hint`.
- No recorded voice yet: the app uses the device's voice, or pictures when there is none.
- Needs a real phone: VoiceOver / TalkBack, voice and sound, haptics, map scrolling on an old device, an app kill right after choosing a costume.
- The map ignores taps while a page above it is closing (`lib/core/routing/leaving_pages.dart`), so a double tap does not open something else. Other lists, such as the mini-games hub, do not have this yet: wrap them in `CalmAfterLeaving`. A cancelled back swipe and the reduced-motion case have no test.
- The last QA fixes were looked at on an iPhone 17 simulator: a counting level, double tap on Map, the wardrobe in both modes. Only tests cover small phones and the voice after leaving with two buttons pressed at once.
- Stage 7 on Android has never been compiled: `MainActivity.kt` (recents picture), the backup rules and `values-v28`.
- Stage 7 on a real phone: VoiceOver / TalkBack on bedtime and in the parent zone, the app-switcher cover, the nickname with az and ru keyboards.
- Azerbaijani words of Stage 7 for a native speaker: `docs/l10n/GLOSSARY.md`, items 32–38.
