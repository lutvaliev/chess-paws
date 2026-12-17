#!/usr/bin/env bash
# Line coverage of lib/chess/ (Definition of Done: >= 90 %).
# Runs `flutter test --coverage` first unless --no-run is given, then reads
# coverage/lcov.info.
# Usage: tools/coverage_chess.sh [--no-run] [min_percent]   (default min 90)
set -euo pipefail
cd "$(dirname "$0")/.."

run=1
min=90
for arg in "$@"; do
  case "$arg" in
    --no-run) run=0 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) min="$arg" ;;
  esac
done

if [[ $run -eq 1 ]]; then
  flutter test --coverage --suppress-analytics
fi

awk -v min="$min" '
  /^SF:/ { file = substr($0, 4); inchess = (file ~ /lib\/chess\//) }
  inchess && /^LF:/ { lf = substr($0, 4); total += lf; flf[file] = lf }
  inchess && /^LH:/ { lh = substr($0, 4); hit += lh; flh[file] = lh }
  END {
    if (total == 0) { print "no lib/chess entries in coverage/lcov.info"; exit 1 }
    for (f in flf) printf "  %6.2f%%  %4d/%-4d  %s\n", 100 * flh[f] / flf[f], flh[f], flf[f], f
    pct = 100 * hit / total
    printf "lib/chess line coverage: %.2f%% (%d/%d)\n", pct, hit, total
    if (pct < min) { printf "below required %s%%\n", min; exit 1 }
  }' coverage/lcov.info
