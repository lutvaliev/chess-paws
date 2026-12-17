# Chess Paws

Chess-learning app for children aged 3–10 (Flutter, iOS + Android).

- `docs/PROJECT_BRIEF.md` — full product brief (Russian)
- `CLAUDE.md` — project rules, architecture, Definition of Done, agent workflow
- `docs/DECISIONS.md` — architecture and product decisions
- `docs/ux/`, `docs/l10n/GLOSSARY.md` — UX specs and terminology
- `.claude/agents/` — Claude Code subagents: flutter-developer, chess-engine-specialist,
  ux-designer, learning-content-designer, localization-specialist, code-reviewer,
  qa-engineer, security-privacy-reviewer

## Getting started

Requirements: Flutter stable (3.41+), Xcode for iOS, Android Studio / Android SDK for Android.

```bash
flutter pub get
tools/ci.sh            # format check, analyze, all tests
flutter run            # on a simulator or device
```

Useful:

```bash
tools/coverage_chess.sh                  # lib/chess coverage (≥ 90 % required)
dart run tools/gen_placeholder_sfx.dart  # regenerate placeholder sounds (macOS)
```

In debug builds the home screen has a Playground button to try the board.
