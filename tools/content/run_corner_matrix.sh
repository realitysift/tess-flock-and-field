#!/usr/bin/env bash
# Run from exact disposable main, with QA tools/content copied in. No installs or network.
set -euo pipefail
cd "$(dirname "$0")/../.."
engine="${GODOT_BIN:-}"
if [[ -z "$engine" ]]; then
  engine="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$engine" ]]; then
  for path in /usr/local/bin/godot /opt/godot/4.8/Godot_v4.8-stable_linux.x86_64; do
    if [[ -x "$path" ]]; then engine="$path"; break; fi
  done
fi
[[ -n "$engine" && -x "$engine" ]] || { echo 'BLOCKED: no Godot binary' >&2; exit 2; }
output="${1:-$(mktemp -d)}"
mkdir -p "$output/group" "$output/single"
output="$(cd "$output" && pwd)"
export XDG_DATA_HOME="$output/xdg-data" XDG_CONFIG_HOME="$output/xdg-config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
"$engine" --version
printf 'SOURCE '; git rev-parse HEAD
"$engine" --headless --editor --path . --import --quit >"$output/import.log" 2>&1
export engine output
for id in woodland_margin estate_roundup golden_hill marsh_patrol ditchside_gathering tess_grand_trial; do
  for corner in 0 1 2 3; do for count in 2 3; do printf '%s %s %s\n' "$id" "$count" "$corner"; done; done
done | xargs -P "${JOBS:-4}" -n 3 bash -c 'status=0; "$engine" --headless --path . --script tools/content/mirrored_group_corner_probe.gd -- "$0" "$1" "$2" future >"$output/group/$0-$1-$2.log" 2>&1 || status=$?; echo "$status $0 $1 $2"' >"$output/group/status"
for f in tools/content/fixtures/alternatives/*north_corner_straggler_fixture_trial.json; do basename "$f" .json; done | xargs -P "${JOBS:-4}" -n 1 bash -c 'status=0; "$engine" --headless --path . --script tools/content/future_corner_followthrough_probe.gd -- "$0" >"$output/single/$0.log" 2>&1 || status=$?; echo "$status $0"' >"$output/single/status"
cat "$output/group/status" "$output/single/status"
[[ $(wc -l <"$output/group/status") -eq 48 && $(wc -l <"$output/single/status") -eq 20 ]] || exit 2
if grep -qv '^0 ' "$output/group/status" "$output/single/status"; then exit 1; fi
printf 'PASS 48 group cases and 20 single cases; logs: %s\n' "$output"
