#!/usr/bin/env bash
# Run on a stock Ubuntu GitHub runner with SDK and OpenJDK 17.
set -euo pipefail
export JAVA_HOME="${JAVA_HOME_17_X64:-$JAVA_HOME}"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
root="$PWD"
# Capture source identity before importing Godot or generating test files.
revision=$(git rev-parse HEAD)
test "$revision" = "${GITHUB_SHA:-$revision}"
test -z "$(git status --porcelain=v1 --untracked-files=normal)"
echo "CLEAN SOURCE $revision"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config"
templates="$XDG_DATA_HOME/godot/export_templates/4.8.stable"
mkdir -p "$templates" "$root/build"
cd "$work"
base=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
editor=Godot_v4.8-stable_linux.x86_64
archive=Godot_v4.8-stable_export_templates.tpz
for item in SHA512-SUMS.txt "$editor.zip" "$archive"; do
  curl -fsSL --retry 3 "$base/$item" -o "$item"
done
sha512sum --check --ignore-missing SHA512-SUMS.txt | tee checksums.log
grep -F "$editor.zip: OK" checksums.log
grep -F "$archive: OK" checksums.log
unzip -q "$editor.zip"
unzip -qj "$archive" 'templates/android_debug.apk' 'templates/android_release.apk' -d "$templates"
sdkmanager --install 'platform-tools' 'platforms;android-36' 'build-tools;36.1.0'
export PATH="$ANDROID_HOME/build-tools/36.1.0:$PATH"
cd "$root"
"$work/$editor" --headless --import
settings="$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres"
key="$XDG_DATA_HOME/godot/keystores/debug.keystore"
mkdir -p "$(dirname "$key")"
if [ ! -f "$key" ]; then
  keytool -genkeypair -keystore "$key" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Android Debug,O=Android,C=US'
fi
sed -i -E "/^export\/android\/(android_sdk_path|java_sdk_path|debug_keystore) =/d" "$settings"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\nexport/android/debug_keystore = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" "$key" >>"$settings"
"$work/$editor" --headless --quit-after 12 2>&1 | tee "$work/startup"
if grep -E 'SCRIPT ERROR|ERROR:' "$work/startup"; then exit 1; fi
# Export the unsigned input once. The emulator uses a throwaway signer.
# Keep only encrypted outputs. The private voice input and persistent
# development signing identity never enter this runner.
sed -i 's@^package/signed=true$@package/signed=false@' export_presets.cfg
grep -Fx 'package/signed=false' export_presets.cfg
"$work/$editor" --headless --export-debug Android "$work/unpacked.apk"
git restore -- export_presets.cfg
zipalign -f -P 16 4 "$work/unpacked.apk" "$work/DayInput.apk"
zipalign -c -P 16 4 "$work/DayInput.apk"
apksigner sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --out "$work/Tess.apk" "$work/DayInput.apk"
cd "$work"
apksigner verify --verbose --print-certs Tess.apk
aapt dump badging Tess.apk >badging
grep "^package: name='uk.ajlabs.tess.daytest'" badging
grep 'arm64-v8a' badging
if grep -F android.permission.INTERNET badging; then exit 1; fi
unzip -tq Tess.apk
stat -c %s Tess.apk
sha256sum Tess.apk
git -C "$root" rev-parse HEAD
# Only ciphertext can leave the job, addressed to the temporary QA public cert.
mkdir "$work/check"
cp Tess.apk "$work/check/Fields.apk"
cp DayInput.apk "$work/check/"
cd "$root"
git rev-parse HEAD >"$work/check/source.txt"
python3 tools/qa/apk_probe.py "$work/Tess.apk"
python3 game/platform/package_content.py "$work/Tess.apk"
"$work/$editor" --headless --export-pack Android "$work/compiled.zip" >"$work/pack-check" 2>&1
if grep -E "SCRIPT ERROR|ERROR:" "$work/pack-check"; then exit 1; fi
python3 game/platform/compare_export.py "$work/Tess.apk" "$work/compiled.zip"
python3 game/platform/scene_check.py "$work/Tess.apk" "$work/compiled.zip"
node qa/instant/gesture_diagnose_test.mjs
unzip -Z1 "$work/Tess.apk" >"$work/names"
for f in assets/assets/manifest.json assets/content/levels/{first_paddock,market_garden,meadow_gate,hedge_bend,orchard_edge,long_meadow,orchard_rows,the_turning_gate,orchard_sweep,valley_gathering,streamside_drive,hill_and_hollow,downland_drive,chalk_ridge,three_gate_trial,woodland_margin,estate_roundup,golden_hill,marsh_patrol,ditchside_gathering,tess_grand_trial}.json assets/game/core/field.tscn.remap; do grep -Fx "$f" "$work/names"; done
if grep -E "\.blend$|\.key$|\.crt$|^assets/qa/" "$work/names"; then exit 1; fi
"$work/$editor" --headless --fixed-fps 60 -s game/core/play_test.gd -- --test-profile 2>&1 | tee "$work/test"
grep -F 'INTEGRATED FAILURES 0' "$work/test"
if grep -E 'SCRIPT ERROR|ERROR:' "$work/test"; then exit 1; fi
"$work/$editor" --headless --fixed-fps 60 -s game/platform/camera_test.gd -- --test-profile 2>&1 | tee "$work/orbit"
grep -F 'pin pairs 297 failures 0' "$work/orbit"
"$work/$editor" --headless --fixed-fps 60 -s game/platform/motion_test.gd -- --test-profile 2>&1 | tee "$work/motion"
grep -F "MOTION failures 0" "$work/motion"
if grep -E "SCRIPT ERROR|ERROR:" "$work/motion"; then exit 1; fi
if grep -E 'SCRIPT ERROR|ERROR:' "$work/orbit"; then exit 1; fi
# Guard gait boundaries, braking and steering on the actual export tree.
for probe in game/platform/stride_test tools/art/paw_check tools/art/gait_switch_probe; do
  log="$work/${probe##*/}"
  "$work/$editor" --headless --fixed-fps 60 -s "$probe.gd" -- --test-profile 2>&1 | tee "$log"
  if grep -E 'SCRIPT ERROR|ERROR:|^FAIL |ObjectDB instances leaked' "$log"; then exit 1; fi
done
grep -Fx 'STRIDE samples 23040 failures 0' "$work/stride_test"
grep -Fx 'PAW failures 0' "$work/paw_check"
grep -Fx 'SWITCH failures 0' "$work/gait_switch_probe"
# No test-profile flag here. This isolated test takes turn onset numbers.
"$work/$editor" --headless --fixed-fps 60 -s game/platform/turn_test.gd 2>&1 | tee "$work/steering"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL |ObjectDB instances leaked' "$work/steering"; then exit 1; fi
grep -Fx 'TURN failures 0' "$work/steering"
grep -E '^SUPPORT samples 194400 modified [1-9][0-9]* .* violations 0$' "$work/steering"

test "$(grep -Ec '^assets/content/levels/.*[.]json$' "$work/names")" = 21
"$work/$editor" --headless -s game/platform/meadows_test.gd
# Run the exhaustive simulation replay and the no-hints campaign in a
# separate user directory. The rendered replay still uses the actual save
# unlocked by its own viewport touches. Propagate either child failure.
(
  set -euo pipefail
  export XDG_DATA_HOME="$work/independent-data" XDG_CONFIG_HOME="$work/independent-config"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
  "$work/$editor" --headless -s tools/art/foliage_check.gd 2>&1 | tee "$work/foliage"
  grep -E '^FOLIAGE jobs [0-9]+ matching corners tested [1-9][0-9]* failures 0' "$work/foliage"
  "$work/$editor" --headless --fixed-fps 60 -s tools/art/head_windows.gd 2>&1 | tee "$work/windows"
  test "$(grep -c 'crossings 0/281' "$work/windows")" = 4
  if grep -E "SCRIPT ERROR|ERROR:" "$work/windows" "$work/foliage"; then exit 1; fi
  "$work/$editor" --headless -s game/sim/routes.gd
  "$work/$editor" --headless --fixed-fps 60 -s game/platform/hedge_test.gd -- --test-profile 2>&1 | tee "$work/hedge"
  grep -F "CAMPAIGN 21 reloaded 21" "$work/hedge"
  if grep -E "SCRIPT ERROR|ERROR:" "$work/hedge"; then exit 1; fi
) &
hidden_pid=$!
export FIELDS_EARNED="$work/earned.json"
# The two input replays and the rendered campaign use independent
# directories. Only the rendered process writes the captures here.
(
  set -euo pipefail
  export XDG_DATA_HOME="$work/gl-data" XDG_CONFIG_HOME="$work/gl-config"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
  export FIELDS_CAPTURE="$work/check"
  export LIBGL_ALWAYS_SOFTWARE=1
  xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s game/core/play_test.gd -- --test-profile 2>&1 | tee "$work/render"
  grep -F 'INTEGRATED FAILURES 0' "$work/render"
  if grep -E 'SCRIPT ERROR|ERROR:' "$work/render"; then exit 1; fi
  xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s game/core/campaign_test.gd -- --test-profile 2>&1 | tee "$work/farms"
  grep -F "CAMPAIGN 21 reloaded 21" "$work/farms"
  for view in budget-balanced budget-balanced-reference budget-low budget-low-reference mereworth hedge-gap orchard_edge long_meadow orchard_rows lanes the_turning_gate turn orchard_sweep sweep valley_gathering valley streamside_drive stream hill_and_hollow hollow downland_drive chalk_ridge three_gate_trial downs-pen ridge-pen gate-trial; do test -s "$work/check/$view.png"; done
  if grep -E 'SCRIPT ERROR|ERROR:' "$work/farms"; then exit 1; fi
  # Read the score file earned by the complete input replay above.
  for check in quality_test survey_test scenery_pair; do
    xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 1280x720 -s "game/platform/$check.gd" -- --test-profile 2>&1 | tee "$work/$check-gl"
    if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/$check-gl"; then exit 1; fi
  done
  test "$(grep -c '^SCENE_GL ' "$work/scenery_pair-gl")" = 4
  grep -F 'SCENERY failures 0' "$work/scenery_pair-gl"
  test -s "$work/check/contact-low.png"
  test -s "$work/check/hollow-plan.png"
  test -s "$work/check/trial-plan.png"
) &
views_pid=$!
# This test runs only the solver. It reads no campaign saves and writes none.
(
  set -euo pipefail
  export XDG_DATA_HOME="$work/pen-data" XDG_CONFIG_HOME="$work/pen-config"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
  "$work/$editor" --headless -s game/platform/pen_crossings.gd 2>&1 | tee "$work/pens"
  grep -Fx 'PEN drives 15 failures 0' "$work/pens"
  if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/pens"; then exit 1; fi
) &
pen_pid=$!
"$work/$editor" --headless -s game/sim/regression.gd
"$work/$editor" --headless -s game/platform/pressure_test.gd
for hold in 2 3; do
  FIELDS_GROUP_HOLD=$hold "$work/$editor" --headless --fixed-fps 60 -s game/platform/group_test.gd 2>&1 | tee "$work/groups-$hold"
  grep -E "^GROUP hold $hold .* mismatches 0 misses 0 in 62 dwell 60 wins 1" "$work/groups-$hold"
  if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/groups-$hold"; then exit 1; fi
done
"$work/$editor" --headless --fixed-fps 60 -s game/platform/fingers/rehearse.gd -- --test-profile 2>&1 | tee "$work/rehearsal"
python3 game/platform/fingers/verify.py "$work/rehearsal" | sed "s/ANDROID_GESTURE/DESKTOP_GESTURE/"
"$work/$editor" --headless --fixed-fps 60 -s game/platform/touch_orders.gd -- --test-profile 2>&1 | tee "$work/order-check"
grep -Fx "TOUCH ORDERS checks 1971 failures 0" "$work/order-check"
if grep -E "SCRIPT ERROR|ERROR:|^FAIL " "$work/order-check"; then exit 1; fi
grep -Fx 'PASS neutral and braked' "$work/rehearsal"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/rehearsal"; then exit 1; fi
for probe in game/platform/neighbour_test game/platform/rail_spacing game/platform/head_clearance qa/instant/audio_gain_probe; do
  "$work/$editor" --headless --fixed-fps 60 -s "$probe.gd" 2>&1 | tee "$work/${probe##*/}"
  if grep -E 'SCRIPT ERROR|ERROR:|^FAIL |ObjectDB instances leaked' "$work/${probe##*/}"; then exit 1; fi
done
grep -Fx 'AUDIO gain probe checks 15 failures 0' "$work/audio_gain_probe"
grep -Fx "PEN RAIL failures 0" "$work/rail_spacing"
grep -E "^NEIGHBOURS ordered queries [1-9][0-9]* passes 45$" "$work/neighbour_test"
grep -Fx 'HEAD triangles 720 each, 14/17 samples 281 crossings 0' "$work/head_clearance"
"$work/$editor" --headless --fixed-fps 60 -s tools/art/fleece_pressure.gd -- --shell 2>&1 | tee "$work/poses"
grep -Fx 'All head pair-samples 0' "$work/poses"
grep -F 'torso pair-samples 0 muzzle samples 0' "$work/poses"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/poses"; then exit 1; fi
"$work/$editor" --headless --fixed-fps 60 -s game/core/campaign_test.gd -- --test-profile 2>&1 | tee "$work/campaign"
grep -F "CAMPAIGN 21 reloaded 21" "$work/campaign"
if grep -E "SCRIPT ERROR|ERROR:" "$work/campaign"; then exit 1; fi
wait "$hidden_pid"
cp "$XDG_DATA_HOME/godot/app_userdata/Fields/fields-test.json" "$FIELDS_EARNED"
python3 game/platform/heavy_trace.py "$FIELDS_EARNED"
python3 game/platform/test_heavy_trace.py
"$work/$editor" --headless --fixed-fps 60 -s game/platform/last_field.gd -- --test-profile 2>&1 | tee "$work/last-field"
grep -Fx "LAST FIELD failures 0" "$work/last-field"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/last-field"; then exit 1; fi
"$work/$editor" --headless --fixed-fps 60 -s game/platform/compact_touch.gd -- --test-profile 2>&1 | tee "$work/touch-band"
grep -E "^COMPACT TOUCH checks [1-9][0-9]* failures 0$" "$work/touch-band"
"$work/$editor" --headless -s game/platform/mix_test.gd 2>&1 | tee "$work/mix"
grep -Fx "MIX failures 0" "$work/mix"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/touch-band" "$work/mix"; then exit 1; fi
"$work/$editor" --headless --fixed-fps 60 -s game/platform/map_touch_test.gd -- --test-profile 2>&1 | tee "$work/unlocked"
grep -Fx "PASS final job entered on earned save" "$work/unlocked"
grep -Fx "MAP TOUCH failures 0" "$work/unlocked"
if grep -E "SCRIPT ERROR|ERROR:|^FAIL " "$work/unlocked"; then exit 1; fi
for probe in qa/instant/settings_layout_probe game/platform/settings_touch game/platform/header_band; do
  "$work/$editor" --headless --fixed-fps 60 -s "$probe.gd" -- --test-profile 2>&1 | tee "$work/${probe##*/}"
  if grep -E "SCRIPT ERROR|ERROR:|^FAIL |ObjectDB instances leaked" "$work/${probe##*/}"; then exit 1; fi
done
grep -Fx "SETTINGS/LAYOUT checks 174 failures 0" "$work/settings_layout_probe"
grep -Fx "SETTINGS TOUCH failures 0" "$work/settings_touch"
test "$(grep -c '^HEADER .* checks 51 bad 0 ' "$work/header_band")" = 4
"$work/$editor" --headless -s qa/instant/hud_smoke.gd
"$work/$editor" --headless -s qa/instant/map_results_probe.gd
"$work/$editor" --headless -s game/platform/weald_drive.gd
"$work/$editor" --headless -s qa/instant/practice_ui_probe.gd 2>&1 | tee "$work/practice-ui"
grep -F "PRACTICE UI failures 0" "$work/practice-ui"
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/practice-ui"; then exit 1; fi
for check in practice_test quality_test shadow_switch divider_test save_test thumb_test framing_test map_touch_test; do
  "$work/$editor" --headless --fixed-fps 60 -s "game/platform/$check.gd" -- --test-profile 2>&1 | tee "$work/$check"
  if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/$check"; then exit 1; fi
done
grep -Fx 'CAST updates 672 toggles 56 failures 0' "$work/shadow_switch"
# Every parallel child must succeed before the live, unpaced GL
# measurement. Keep its own earned profile for subsequent views.
wait "$views_pid"
wait "$pen_pid"
export XDG_DATA_HOME="$work/gl-data" XDG_CONFIG_HOME="$work/gl-config"
export FIELDS_CAPTURE="$work/check" LIBGL_ALWAYS_SOFTWARE=1
render_result=0
# No fixed-FPS override here. Use the save just earned by the GL replay.
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --resolution 960x540 -s game/platform/live_test.gd -- --test-profile 2>&1 | tee "$work/live"
grep -F 'LIVE failures 0' "$work/live"
test "$(grep -c '^LIVE_GL ' "$work/live")" = 2
if grep -E 'SCRIPT ERROR|ERROR:' "$work/live"; then render_result=1; fi
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s tools/art/grass_check.gd -- --test-profile 2>&1 | tee "$work/blades"
if grep -E 'SCRIPT ERROR|ERROR:' "$work/blades"; then render_result=1; fi
for view in chase cross raised; do test -s "$work/check/$view-11.png"; done
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s tools/art/orchard_check.gd -- --test-profile 2>&1 | tee "$work/trees"
if grep -E 'SCRIPT ERROR|ERROR:' "$work/trees"; then render_result=1; fi
for view in rows survey gate; do test -s "$work/check/fixture-$view.png"; done
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 1280x720 -s game/platform/portrait_test.gd -- --test-profile 2>&1 | tee "$work/portrait"
grep -F 'PORTRAIT failures 0' "$work/portrait"
if grep -E 'SCRIPT ERROR|ERROR:' "$work/portrait"; then render_result=1; fi
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s tools/art/weald_check.gd -- --test-profile 2>&1 | tee "$work/weald"
for view in ridge bank brook rock; do test -s "$work/check/weald-$view.png"; done
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/weald"; then render_result=1; fi
# Staged views use the installed layouts. Keep these separate from campaign captures.
downs=()
for id in downland_drive chalk_ridge three_gate_trial; do
  path="content/levels/$id.json"
  downs+=("$path")
done
xvfb-run -a "$work/$editor" --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 -s tools/art/downs_check.gd -- --test-profile "${downs[@]}" 2>&1 | tee "$work/downs"
for id in downland_drive chalk_ridge three_gate_trial; do
  for angle in start survey; do test -s "$work/check/downs-$id-$angle.png"; done
done
if grep -E 'SCRIPT ERROR|ERROR:|^FAIL ' "$work/downs"; then render_result=1; fi
# Self-contained instrument APK exists only on the disposable test runner.
# Keep core install and emulator receipts even if instrument compilation fails.
mkdir "$work/touch"
if bash game/platform/fingers/build.sh "$work/touch" "$key"; then
  export FIELDS_FINGERS="$work/touch/fingers.apk"
else
  echo "Touch instrumentation compilation failed"
  render_result=1
fi
emulator_result=0
timeout 720 bash game/platform/emulator.sh "$work/Tess.apk" "$work/check" || emulator_result=$?
echo "Emulator exit $emulator_result"
cd "$work/check"
files=(Fields.apk DayInput.apk *.png source.txt)
if [ -s drive.mp4 ]; then files+=(drive.mp4); fi
sha256sum "${files[@]}" >sha256.txt
tar cf "$work/qa.tar" "${files[@]}" sha256.txt
openssl cms -encrypt -binary -aes-256-gcm -in "$work/qa.tar" -outform DER -out "$root/build/check.cms" "$root/game/platform/recipient.crt"
exit $((emulator_result + render_result))
