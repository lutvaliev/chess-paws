#!/usr/bin/env bash
# Local CI: the same checks the Definition of Done requires (CLAUDE.md §5).
# Usage: tools/ci.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "▶ pub get";        flutter pub get --suppress-analytics
echo "▶ gen-l10n";       flutter gen-l10n
echo "▶ format check";   dart format --output=none --set-exit-if-changed lib test tools
echo "▶ analyze";        flutter analyze --suppress-analytics
echo "▶ test";           flutter test --coverage --suppress-analytics
echo "✅ all checks passed"
