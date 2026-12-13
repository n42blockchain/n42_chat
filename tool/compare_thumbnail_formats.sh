#!/usr/bin/env bash
# Synthetic smoke check only. Codec quality scales differ. No device metrics.
set -euo pipefail
for binary in ffmpeg avifenc avifdec cwebp dwebp cjpeg djpeg; do
  command -v "$binary" >/dev/null || { echo "Missing $binary" >&2; exit 1; }
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
printf 'pixels,avif_bytes,webp_bytes,jpeg_bytes\n'
for size in 96 256 512; do
  ffmpeg -loglevel error -y -f lavfi -i "testsrc2=size=${size}x${size}" -frames:v 1 input.png
  ffmpeg -loglevel error -y -i input.png -frames:v 1 input.ppm
  avifenc -q 75 -s 6 input.png out.avif >/dev/null
  cwebp -quiet -q 75 input.png -o out.webp
  cjpeg -quality 75 input.ppm >out.jpg
  avifdec out.avif decoded.png >/dev/null
  dwebp -quiet out.webp -o webp.png
  djpeg out.jpg >decoded.ppm
  test -s decoded.png && test -s webp.png && test -s decoded.ppm || exit 1
  printf '%d,%d,%d,%d\n' "$size" "$(wc -c <out.avif)" "$(wc -c <out.webp)" "$(wc -c <out.jpg)"
done
