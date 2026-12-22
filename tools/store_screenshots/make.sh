#!/usr/bin/env bash
# Draws the store screenshots and the Google Play banner into build/store
# (not in git; about 40 s). Needs ImageMagick. See docs/store/README.md.
set -euo pipefail
cd "$(dirname "$0")/../.."
rm -rf build/store
flutter test tools/store_screenshots/make_test.dart
# Stores refuse PNG files with an alpha channel.
find build/store -name '*.png' -print0 | xargs -0 -P 4 -n 8 magick mogrify -alpha off -strip -define png:color-type=2
echo "$(find build/store -name '*.png' | wc -l | tr -d ' ') pictures in build/store"
