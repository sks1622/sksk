#!/usr/bin/env bash
# Today's boots #2 (chelsea boots, brush → put on → out the door).
# Same look as reels/boot-ritual: "Today's boots" on the first shot, natural colour,
# original sound, whole takes cut at action points, alternating punch-ins.
# Usage: bash build.sh <clip folder>   (needs *1000022891..897.mp4)
set -euo pipefail
SRC=${1:?clip folder}
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
node "$HERE/overlays.mjs" "$WORK/ov"
clip() { ls "$SRC"/*"$1".mp4 | head -1; }

# clip  start  length  zoom  title
SHOTS=(
  "1000022893 0.20 3.40 1.00 1"   # boot waiting, brush comes in; title
  "1000022895 0.80 2.40 1.20 0"   # brushing close
  "1000022896 0.30 3.70 1.00 0"   # last strokes, leg leaves, boot ready
  "1000022897 0.00 3.20 1.15 0"   # foot in, cuff drops over the boot
  "1000022891 0.70 4.20 1.00 0"   # walk off, out the door
)

n=0
for s in "${SHOTS[@]}"; do
  read -r c st len z title <<<"$s"
  v="[0:v]fps=30,scale=iw*$z:ih*$z,crop=1080:1920:(iw-1080)/2:(ih-1920)*0.75,eq=contrast=1.03:saturation=0.97,format=yuv420p"
  if [ "$title" = 1 ]; then fc="$v[b];[b][1:v]overlay,format=yuv420p[o]"; extra=(-loop 1 -i "$WORK/ov/title.png"); else fc="$v[o]"; extra=(); fi
  fo=$(echo "$len - 0.04" | bc)
  ffmpeg -v error -y -ss "$st" -t "$len" -i "$(clip "$c")" "${extra[@]}" \
    -filter_complex "$fc;[0:a]afade=t=in:d=0.04,afade=t=out:st=$fo:d=0.04[a]" -map "[o]" -map "[a]" -t "$len" \
    -c:v libx264 -preset medium -crf 19 -c:a aac -b:a 160k -ar 48000 "$WORK/$n.mp4"
  echo "file '$WORK/$n.mp4'" >> "$WORK/list.txt"; n=$((n+1))
done
ffmpeg -v error -y -f concat -safe 0 -i "$WORK/list.txt" -c copy -movflags +faststart "$HERE/exports/todays-boots-2.mp4"
echo "done: $HERE/exports/todays-boots-2.mp4"
