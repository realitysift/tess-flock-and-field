#!/usr/bin/env bash
# From the project root after import: bash tools/art/film.sh /tmp/fields-before [level ...]
# Godot 4.8, a display (or xvfb-run -a bash ...), ffmpeg and ffprobe.
set -euo pipefail
out=$(realpath -m "${1:?give a destination outside the checkout}")
case "$out/" in "$PWD/"*) echo 'Keep recordings outside this checkout' >&2; exit 2;; esac
shift
if (( !$# )); then set -- first_paddock market_garden long_meadow mud_slide; fi
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for level in "$@"; do
  [[ "$level" =~ ^[a-z_]+$ ]] || exit 2
  # Movie Maker writes the project viewport. A different aspect crops both HUD edges.
  XDG_DATA_HOME="$tmp/$level" "${GODOT:-godot}" --resolution 1280x720 --fixed-fps 24 \
    --write-movie "$tmp/play.avi" -s tools/art/film.gd -- --test-profile "$level" 2>&1 | tee "$tmp/log"
  if [[ -n ${FIELDS_CLIP_SECONDS:-} ]]; then
    grep -F "CLIPPED $level " "$tmp/log"
  else
    grep -F "FILMED $level " "$tmp/log"
  fi
  if grep -E 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$tmp/log"; then exit 1; fi
  ffmpeg -loglevel error -y -i "$tmp/play.avi" -map 0:v:0 -map 0:a:0 -vf scale=640:360:flags=lanczos -c:v libx264 -crf 16 \
    -pix_fmt yuv420p -c:a aac -b:a 144k -movflags +faststart "$tmp/play.mp4"
  ffprobe -v error -show_entries stream=codec_type,duration,width,height "$tmp/play.mp4"
  [[ $(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$tmp/play.mp4") == 640x360 ]]
  mv "$tmp/play.mp4" "$out/$level.mp4"
  # Keep a phone-sized strip of the first six seconds alongside the full recording.
  ffmpeg -loglevel error -y -i "$out/$level.mp4" -vf 'fps=1,scale=320:180:flags=lanczos,tile=2x3:padding=2:color=0x20382e' \
    -frames:v 1 -q:v 2 "$out/$level-start.jpg"
  rm "$tmp/play.avi"
done

# Include the menu reel once on the art sample. Other branches can opt in locally.
if [[ -z ${FIELDS_CLIP_SECONDS:-} && " $* " == *" first_paddock "* && ( ${GITHUB_REF_NAME:-} == sample/fun || ${FIELDS_MENU_FILM:-} == 1 ) ]]; then
  XDG_DATA_HOME="$tmp/menu" "${GODOT:-godot}" --resolution 1280x720 --fixed-fps 24 \
    --write-movie "$tmp/menu.avi" -s tools/art/menu_film.gd -- --test-profile 2>&1 | tee "$tmp/menu.log"
  grep -F 'MENU FILM failures 0' "$tmp/menu.log"
  if grep -E 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$tmp/menu.log"; then exit 1; fi
  ffmpeg -loglevel error -y -i "$tmp/menu.avi" -an -vf scale=640:360:flags=lanczos \
    -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$out/menus.mp4"
fi
