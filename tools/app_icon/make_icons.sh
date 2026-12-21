#!/usr/bin/env bash
# Builds every app icon and launch image from the two SVGs in this folder.
# macOS only: Quick Look (qlmanage) draws the SVG exactly, strokes included
# (ImageMagick's own SVG renderer drops them); ImageMagick resizes.
#   uhu.svg          the icon: Uhu on #195B50, full bleed (D-032)
#   uhu_adaptive.svg the same owl, smaller, inside Android's adaptive-icon
#                    safe zone (66 of 108 dp), for the foreground layer
# Usage: tools/app_icon/make_icons.sh   (then commit the generated PNGs)
set -euo pipefail
cd "$(dirname "$0")/../.."
src=tools/app_icon
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

qlmanage -t -s 1024 -o "$tmp" "$src/uhu.svg" >/dev/null
qlmanage -t -s 1024 -o "$tmp" "$src/uhu_adaptive.svg" >/dev/null
full="$tmp/uhu.svg.png"
adaptive="$tmp/uhu_adaptive.svg.png"

# Opaque sRGB PNG of size $2 x $2 from $1 into $3 (stores reject alpha).
png() { magick "$1" -resize "$2x$2" -background '#195B50' -alpha remove -alpha off -strip "$3"; }

# iOS: every size listed in the app icon set.
ios=ios/Runner/Assets.xcassets/AppIcon.appiconset
python3 - "$ios/Contents.json" <<'PY' | while read -r file px; do png "$full" "$px" "$ios/$file"; done
import json, sys
for i in json.load(open(sys.argv[1]))["images"]:
    pt = float(i["size"].split("x")[0]); scale = int(i["scale"][0])
    print(i["filename"], round(pt * scale))
PY

# iOS launch screen: the owl at 160 pt on the same green.
launch=ios/Runner/Assets.xcassets/LaunchImage.imageset
png "$full" 160 "$launch/LaunchImage.png"
png "$full" 320 "$launch/LaunchImage@2x.png"
png "$full" 480 "$launch/LaunchImage@3x.png"

# Android: legacy icon, adaptive foreground and the launch owl per density.
res=android/app/src/main/res
for pair in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  d=${pair%%:*}; k=${pair##*:}
  px() { python3 -c "print(round($1 * $k))"; }
  mkdir -p "$res/mipmap-$d" "$res/drawable-$d"
  png "$full" "$(px 48)" "$res/mipmap-$d/ic_launcher.png"
  png "$adaptive" "$(px 108)" "$res/mipmap-$d/ic_launcher_foreground.png"
  png "$full" "$(px 160)" "$res/drawable-$d/splash_owl.png"
done

# Google Play listing icon.
png "$full" 512 docs/store/play_icon_512.png
echo "icons written"
