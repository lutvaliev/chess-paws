# Chess Paws — Project Rules

A Flutter app (iOS + Android) that teaches chess to children aged 3–10 through a forest world of animal pieces, guided by Uhu the owl.

**Source of truth for product requirements:** `docs/PROJECT_BRIEF.md` (in Russian). If this file and the brief disagree, the brief wins on *what* to build; this file wins on *how* to work.

**Current stage: 10** (remaining lessons and asset lists). Stages 8 (subscription) and 9 (cloud) are skipped until the owner says otherwise: do not start them (D-028). Where to begin: `docs/HANDOFF.md`.

---

## 1. Tech stack (fixed unless changed in `docs/DECISIONS.md`)

- Flutter (latest stable), Dart with sound null safety
- State: Riverpod · Navigation: go_router
- Local storage: offline-first (Drift or Isar — decision recorded in `docs/DECISIONS.md`)
- Optional cloud sync: Supabase or Firebase (decision recorded in `docs/DECISIONS.md`)
- Localization: `flutter_localizations` + ARB (`gen-l10n`) — languages **az, ru, en**
- Animations: Rive (characters), Lottie or Flutter built-ins (UI)
- Purchases: `in_app_purchase` or RevenueCat, behind `EntitlementService`

## 2. Architecture

```
lib/
  app/        root widget, router, theme, DI
  core/       shared widgets, audio, l10n helpers, haptics, utils
  chess/      PURE DART: rules, positions, move generation, AI. No Flutter imports.
  features/   onboarding, map, lessons, minigames, play_vs_ai, rewards,
              daily, parent_zone, paywall, profile
  data/       repositories, local DB, sync
assets/
  content/lessons/*.json   data-driven lessons
  audio/{az,ru,en}/        pre-generated voice lines
  images/ rive/ manifest.yaml
tools/        asset checks, voice-line export
docs/         brief, decisions, asset prompts, privacy draft, online roadmap
```

Rules:
- `lib/chess/` must never import `package:flutter`. It must be testable with `dart test`.
- Features depend on `core/`, `data/` and `chess/` — never on each other directly.
- The game screen talks to an opponent only through the `GameSession` / `Opponent` abstraction (local AI, hotseat, later remote).
- Every progress entity is keyed by `profileId` (single profile in MVP, multiple later).
- Lessons, mini-game levels and daily tasks are **data**, not code. Adding a lesson must not require a code change.
- All assets are referenced through `assets/manifest.yaml`; placeholders must be swappable without code edits.

## 3. Non-negotiable product rules (kids' app)

1. **No ads. No third-party tracking/analytics.** No advertising identifiers.
2. **Parental gate** in front of: purchases, paywall, external links, settings, permission requests, account sign-in.
3. **No dark patterns:** no pressure timers, no "last chance", no streak-loss punishment, no loot boxes, no manipulative notifications.
4. **Voice before text.** In the 3–5 mode the UI contains no text; every instruction has a voice line and a "repeat" button.
5. Tap targets ≥ 64×64 pt in the 3–5 mode, ≥ 48×48 pt elsewhere.
6. Mistakes are never punished — only gentle hints.
7. Minimal data collection. The child's name/nickname stays on device.
8. **No GPL/AGPL dependencies** (e.g. Stockfish). Check every new package's license.
9. Compliance targets: Apple Kids Category, Google Play Families Policy, COPPA, GDPR-K.

## 4. Code rules

- No hardcoded user-facing strings — everything goes through ARB files in all three languages.
- Every voice line is a key (`uhu.lesson.pawn.intro`) mapped to `assets/audio/{lang}/{key}.m4a`.
- Prefer small, composable widgets; no business logic in widgets.
- Use `const` constructors wherever possible; respect "reduce motion" and text scaling.
- Add `Semantics` labels to interactive elements.
- Keep public APIs documented with `///` comments when non-obvious.

## 5. Quality bar / Definition of Done

A stage or task is done only when:
- `flutter analyze` reports no issues
- `flutter test` is green
- `lib/chess/` coverage ≥ 90 % (including perft tests)
- All lesson JSON files validate and are solvable (test)
- New strings exist in az, ru and en
- The relevant subagent reviews (below) have passed or their findings are resolved
- A short report was given to the user: what changed, how to verify it

## 6. Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter test --coverage
dart run build_runner build --delete-conflicting-outputs   # if codegen is used
flutter gen-l10n
```

The Flutter project is created inside this folder with `flutter create --org <org> --project-name chess_paws --platforms ios,android .` during Stage 0 (the folder already contains docs and `.claude/` — that is fine).

## 7. Subagents and workflow

Project subagents live in `.claude/agents/`. The main session is the **orchestrator**: it plans the stage, delegates, and integrates results. Subagents cannot spawn other subagents.

| Agent | Role | When to use |
|---|---|---|
| `flutter-developer` | Implements features in Flutter/Dart | Any app code outside `lib/chess/` |
| `chess-engine-specialist` | Rules, move generation, AI opponent, perft | Anything in `lib/chess/` |
| `ux-designer` | Kid-friendly UX, visual system, asset prompts | New screens, UI changes, `docs/ASSET_PROMPTS.md` |
| `learning-content-designer` | Curriculum, lessons, mini-game levels, puzzles | Lesson/mini-game JSON, pedagogy questions |
| `localization-specialist` | az/ru/en strings, voice-line scripts | Any new/changed user-facing text or voice line |
| `code-reviewer` | Correctness, architecture, maintainability (read-only) | After every implementation task |
| `qa-engineer` | Tests, edge cases, test plans | After every implementation task |
| `security-privacy-reviewer` | Kids' privacy, store compliance, purchases, network (read-only) | Anything touching data, storage, network, purchases, links, permissions, new dependencies |

Standard loop for each task:
1. **Plan** — orchestrator breaks the stage into tasks; asks `ux-designer` / `learning-content-designer` first if the task has UI or content.
2. **Build** — `flutter-developer` or `chess-engine-specialist`.
3. **Text** — `localization-specialist` if strings or voice lines changed.
4. **Verify** — `qa-engineer` and `code-reviewer` (can run in parallel); `security-privacy-reviewer` when the trigger list above applies.
5. **Fix** — route findings back to the builder; repeat 4 until clean.
6. **Report** — summarize to the user and wait for approval before the next stage.

## 8. Language

- Code, comments, commit messages, docs for agents: **English**.
- Conversation with the user: **Russian**.
- Product copy: az / ru / en.
