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

# clip  start  end
# Every take is from the same tripod angle, so the cuts are match cuts: each cut point is
# the pair of frames that look most alike (pose, hands, brush), found by comparing frames.
# No zoom jumps and no dissolves. One slow push-in runs through the whole video without
# resetting at cuts, so the frame keeps a gentle movement.
SHOTS=(
  "1000022893 0.40 4.87"   # boot waiting, brush comes in, brushing; title
  "1000022895 1.75 3.06"   # brushing (stops before the brush slips at 3.2-4.6)
  "1000022896 2.08 3.90"   # last strokes, leg leaves, boot ready
  "1000022897 0.30 4.85"   # foot in, cuff drops, standing
  "1000022891 0.00 4.20"   # walk off, out the door
)

n=0; TOTAL=0; TITLE_END=0
for s in "${SHOTS[@]}"; do
  read -r c st en <<<"$s"
  len=$(echo "$en - $st" | bc)
  fo=$(echo "$len - 0.02" | bc)
  ffmpeg -v error -y -ss "$st" -t "$len" -i "$(clip "$c")" \
    -filter_complex "[0:v]fps=30,setsar=1,format=yuv420p[o];[0:a]aresample=48000,afade=t=in:d=0.02,afade=t=out:st=$fo:d=0.02[a]" \
    -map "[o]" -map "[a]" -t "$len" -c:v libx264 -preset medium -crf 16 -c:a pcm_s16le "$WORK/$n.mkv"
  echo "file '$WORK/$n.mkv'" >> "$WORK/list.txt"
  [ $n = 0 ] && TITLE_END=$len
  TOTAL=$(echo "$TOTAL + $len" | bc); n=$((n+1))
done

ffmpeg -v error -y -f concat -safe 0 -i "$WORK/list.txt" -loop 1 -i "$WORK/ov/title.png" -filter_complex \
  "[0:v]scale=w='trunc(1080*(1+0.06*t/$TOTAL)/2)*2':h=-2:eval=frame,crop=1080:1920:(iw-1080)/2:(ih-1920)*0.75,setsar=1,eq=contrast=1.03:saturation=0.97[b];[b][1:v]overlay=enable='lt(t,$TITLE_END)',format=yuv420p[v]" \
  -map "[v]" -map 0:a -t "$TOTAL" -c:v libx264 -preset medium -crf 19 -c:a aac -b:a 160k -movflags +faststart "$HERE/exports/todays-boots-2.mp4"
echo "done: $HERE/exports/todays-boots-2.mp4"
