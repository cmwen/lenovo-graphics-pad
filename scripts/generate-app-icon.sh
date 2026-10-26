#!/usr/bin/env bash
# Regenerate every Android launcher icon bitmap from the SVG masters in
# assets/app-icon. Run from anywhere; paths are resolved from this script.
#
#   bash scripts/generate-app-icon.sh
#
# Requires ImageMagick 7 (`magick`) built with an SVG renderer (RSVG delegate).
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v magick >/dev/null 2>&1; then
  echo "error: ImageMagick 7 (magick) is required to generate app icons" >&2
  exit 1
fi

src=assets/app-icon
res=android/app/src/main/res

# density:size pairs. Legacy launcher icons are 48dp at each bucket; adaptive
# icon layers are 108dp at each bucket.
legacy=("mdpi:48" "hdpi:72" "xhdpi:96" "xxhdpi:144" "xxxhdpi:192")
adaptive=("mdpi:108" "hdpi:162" "xhdpi:216" "xxhdpi:324" "xxxhdpi:432")

# 8-bit truecolor with maximum compression: the sources are flat art and smooth
# gradients, and 16-bit output inflated the background layers by ~10x.
render() { # <source.svg> <destination.png> <size>
  magick -background none "$1" -filter Lanczos -resize "${3}x${3}" \
    -strip -depth 8 -define png:compression-level=9 "$2"
}

for entry in "${legacy[@]}"; do
  density=${entry%%:*}
  size=${entry##*:}
  out="$res/mipmap-$density/ic_launcher.png"
  mkdir -p "$(dirname "$out")"
  render "$src/icon.svg" "$out" "$size"
  echo "wrote $out (${size}x${size})"
done

for entry in "${adaptive[@]}"; do
  density=${entry%%:*}
  size=${entry##*:}
  dir="$res/drawable-$density"
  mkdir -p "$dir"
  render "$src/icon-adaptive-background.svg" "$dir/ic_launcher_background.png" "$size"
  render "$src/icon-adaptive-foreground.svg" "$dir/ic_launcher_foreground.png" "$size"
  render "$src/icon-adaptive-monochrome.svg" "$dir/ic_launcher_monochrome.png" "$size"
  echo "wrote $dir/ic_launcher_{background,foreground,monochrome}.png (${size}x${size})"
done

echo "app icons regenerated from $src"
