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
