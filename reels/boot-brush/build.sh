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

# clip  start  length  push(end zoom)  title
# Same tripod angle in every take, so shots are joined with short dissolves instead of
# hard punch-in jump cuts, and each shot drifts in slowly so the frame is never static.
SHOTS=(
  "1000022893 0.10 3.70 1.05 1"   # boot waiting, brush comes in; title
  "1000022895 0.60 2.90 1.04 0"   # brushing
  "1000022896 0.20 4.10 1.05 0"   # last strokes, leg leaves, boot ready
  "1000022897 0.00 3.40 1.04 0"   # foot in, cuff drops over the boot
  "1000022891 0.70 4.25 1.05 0"   # walk off, out the door
)
XF=0.40   # dissolve length

n=0; LENS=()
for s in "${SHOTS[@]}"; do
  read -r c st len z title <<<"$s"
  # slow push-in anchored low, where the boots are
  v="[0:v]fps=30,scale=w='trunc(1080*(1+($z-1)*t/$len)/2)*2':h=-2:eval=frame,crop=1080:1920:(iw-1080)/2:(ih-1920)*0.75,setsar=1,eq=contrast=1.03:saturation=0.97,format=yuv420p"
  if [ "$title" = 1 ]; then fc="$v[b];[b][1:v]overlay=format=auto,format=yuv420p[o]"; extra=(-loop 1 -i "$WORK/ov/title.png"); else fc="$v[o]"; extra=(); fi
  ffmpeg -v error -y -ss "$st" -t "$len" -i "$(clip "$c")" "${extra[@]}" \
    -filter_complex "$fc;[0:a]aresample=48000[a]" -map "[o]" -map "[a]" -t "$len" \
    -c:v libx264 -preset medium -crf 18 -c:a pcm_s16le "$WORK/$n.mkv"
  LENS+=("$len"); n=$((n+1))
done

# chain dissolves (video) and crossfades (audio)
inputs=(); for ((i=0;i<n;i++)); do inputs+=(-i "$WORK/$i.mkv"); done
fc=""; vp="[0:v]"; ap="[0:a]"; off=0
for ((i=1;i<n;i++)); do
  off=$(echo "$off + ${LENS[$((i-1))]} - $XF" | bc)
  fc+="${vp}[$i:v]xfade=transition=fade:duration=$XF:offset=$off[v$i];${ap}[$i:a]acrossfade=d=$XF:c1=tri:c2=tri[a$i];"
  vp="[v$i]"; ap="[a$i]"
done
ffmpeg -v error -y "${inputs[@]}" -filter_complex "${fc%;}" -map "$vp" -map "$ap" \
  -c:v libx264 -preset medium -crf 19 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$HERE/exports/todays-boots-2.mp4"
echo "done: $HERE/exports/todays-boots-2.mp4"
