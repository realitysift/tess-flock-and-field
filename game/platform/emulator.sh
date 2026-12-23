#!/usr/bin/env bash
# A disposable emulator on the standard runner, with the same signed universal APK.
set -euo pipefail
apk="$(realpath "$1")"
out="$(realpath "$2")"
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
image='system-images;android-35;default;x86_64'
export ANDROID_AVD_HOME="$RUNNER_TEMP/fields-avd"
mkdir -p "$ANDROID_AVD_HOME"
unset XDG_CONFIG_HOME XDG_DATA_HOME
sdkmanager --install emulator "$image" >"$RUNNER_TEMP/fields-sdk.log"
if [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
  sudo setfacl -m "u:$(id -un):rw" /dev/kvm
fi
echo no | avdmanager create avd --force --name fields --package "$image" --device pixel_5
test -s "$ANDROID_AVD_HOME/fields.ini"
emulator -list-avds | grep -Fx fields
emulator -avd fields -no-window -no-boot-anim -no-snapshot -no-audio -gpu lavapipe -cores 2 -memory 3072 >"$RUNNER_TEMP/fields-avd.log" 2>&1 &
pid=$!
finish() {
  adb logcat -b crash -d -v brief | tail -45 || true
  adb logcat -d -v brief | grep -Ei 'godot\s*\(|FATAL EXCEPTION|ANR in uk.ajlabs|Killing .*uk.ajlabs|Failed loading|Fields screen|Fatal signal' | tail -60 || true
  adb emu kill || true
}
trap finish EXIT
adb start-server
for attempt in $(seq 1 100); do
  if ! kill -0 "$pid"; then tail -40 "$RUNNER_TEMP/fields-avd.log"; exit 1; fi
  if [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; then break; fi
  sleep 2
done
test "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1
adb shell wm size 720x1280
adb shell wm density 240
adb shell input keyevent 82
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell svc wifi disable
adb shell svc data disable
adb shell getprop ro.product.cpu.abi
adb shell dumpsys SurfaceFlinger | grep "GLES:" || true
adb install --no-incremental -r "$apk"
pkg=uk.ajlabs.tess.daytest
component="$(adb shell cmd package resolve-activity --brief "$pkg" | tail -1 | tr -d '\r')"
# A resumed activity can be hidden behind a Quickstep ANR. Wait for the
# freshly resized home screen to settle before starting Godot. Never
# dismiss an app error or count a tap aimed at another process.
wait_for_focus() {
  local target="$1" focus attempt consecutive=0
  for attempt in $(seq 1 30); do
    focus="$(adb shell dumpsys window | grep 'mCurrentFocus=' || true)"
    if [[ "$focus" == *" $target/"* && "$focus" != *"Not Responding"* ]]; then
      consecutive=$((consecutive + 1))
      if [ "$consecutive" -ge 3 ]; then echo "Ready $focus"; return 0; fi
    else
      echo "Waiting for $target, saw $focus"
      consecutive=0
    fi
    sleep 1
  done
  return 1
}
home="$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -1 | cut -d/ -f1 | tr -d '\r')"
test -n "$home"
adb shell input keyevent KEYCODE_HOME
wait_for_focus "$home"
adb logcat -c
adb logcat -G 8M || true
start_game() { adb shell am start -W -n "$component"; sleep 10; }
capture_game() {
  adb exec-out screencap -p > "$out/android-$1.png"
  adb shell pidof "$pkg"
  adb shell dumpsys activity activities | grep -m1 -E '(topResumedActivity|mResumedActivity)' || true
}
start_game
# First-run AOSP can overlay its immersive help even with a running Activity.
adb shell input tap 928 284
sleep 3
wait_for_focus "$pkg"
capture_game title
adb shell input tap 348 242
sleep 7
capture_game field
adb shell input swipe 180 540 180 446 9000
sleep 3
capture_game drive
primary_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
adb shell input keyevent KEYCODE_HOME
wait_for_focus "$home"
# A focused Launcher can still be transitioning away from the game's
# surface. Finish Home before relaunch and require a rendered frame.
home_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
for attempt in $(seq 1 15); do
  adb logcat -d -v brief --pid="$home_pid" > "$RUNNER_TEMP/home-log"
  if grep -Fq 'OnStop:' "$RUNNER_TEMP/home-log"; then break; fi
  sleep 1
done
grep -E 'OnPause:|OnStop:|Fields screen paused' "$RUNNER_TEMP/home-log"
start_game
wait_for_focus "$pkg"
test "$(adb shell pidof "$pkg" | tr -d '\r')" = "$home_pid"
for attempt in $(seq 1 12); do
  capture_game resume
  # A solid black 1280x720 PNG was 5336 bytes on the API 35 runner.
  # Reject blank captures before tapping. Still require the exact lifecycle
  # trace and inspect the actual pause screen separately after the run.
  if [ "$(stat -c %s "$out/android-resume.png")" -gt 30000 ]; then break; fi
  echo "No rendered pause frame yet, attempt $attempt"
  sleep 1
done
test "$(stat -c %s "$out/android-resume.png")" -gt 30000
adb logcat -d -v brief > "$RUNNER_TEMP/playlog"
if grep -Fq 'Fields screen paused' "$RUNNER_TEMP/playlog"; then
  adb shell input tap 349 148
  sleep 3
  capture_game continued
  adb logcat -d -v brief > "$RUNNER_TEMP/continue-log"
  node tools/qa/android_trace.mjs "$RUNNER_TEMP/continue-log" first_paddock --resume-only
  # A stationary 40 px deflection is ~43% after the radial dead zone.
  # Time-limited real input, no direct control of scene or simulation state.
  adb shell input motionevent DOWN 180 540
  adb shell input motionevent MOVE 180 500
  for attempt in $(seq 1 45); do
    if [ "$attempt" = 5 ]; then capture_game approach; fi
    adb logcat -d -v brief > "$RUNNER_TEMP/settle-log"
    if grep -Fq 'Fields screen results job first_paddock' "$RUNNER_TEMP/settle-log"; then
      sleep 2
      capture_game result
      break
    fi
    sleep 1
  done
  adb shell input motionevent UP 180 500
  if [ ! -s "$out/android-approach.png" ]; then capture_game approach; fi
  if [ ! -s "$out/android-result.png" ]; then echo "No emulator results evidence on this drive"; fi
fi
adb shell am force-stop "$pkg"
start_game
wait_for_focus "$pkg"
capture_game relaunch
adb logcat -d -v brief >"$RUNNER_TEMP/fields-log.txt"

if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource|Failed loading scene' "$RUNNER_TEMP/fields-log.txt" > "$RUNNER_TEMP/problems"; then head -25 "$RUNNER_TEMP/problems"; exit 1; fi
node tools/qa/android_trace.mjs "$RUNNER_TEMP/fields-log.txt" first_paddock
grep -F "Fields draws " "$RUNNER_TEMP/fields-log.txt" || true
python3 game/platform/trace.py "$RUNNER_TEMP/fields-log.txt"
test -s "$out/android-result.png"
echo "Emulator trace passed through results. Inspect rendered evidence separately."
# After a force-stop the next job must be unlocked on disk. A screenshot of
# the title alone does not distinguish a saved profile from a fresh one.
cold_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
adb shell input tap 348 242
sleep 7
capture_game saved
adb logcat -d -v brief --pid="$cold_pid" > "$RUNNER_TEMP/cold-log"
grep -F 'Fields screen active job market_garden ticks 0 distance 0' "$RUNNER_TEMP/cold-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/cold-log"; then exit 1; fi
echo "Cold Continue entered the second job on PID $cold_pid"

# Capture an actual second-job drive privately after the required trace.
# Do not record the launcher or retain an incomplete capture as evidence.
wait_for_focus "$pkg"
adb shell screenrecord --time-limit 10 --size 960x540 --bit-rate 3000000 /sdcard/drive.mp4 &
recorder=$!
sleep 2
adb shell input swipe 180 540 178 473 5500
if wait "$recorder" && adb shell pidof "$pkg" && adb pull /sdcard/drive.mp4 "$RUNNER_TEMP/drive.mp4" && test -s "$RUNNER_TEMP/drive.mp4"; then
  cp "$RUNNER_TEMP/drive.mp4" "$out/drive.mp4"
  echo "Drive clip recorded for private review"
else
  echo "No usable screen recording. Retain stills."
fi
test "$(adb shell pidof "$pkg" | tr -d '\r')" = "$cold_pid"
adb logcat -d -v brief --pid="$cold_pid" > "$RUNNER_TEMP/drive-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/drive-log"; then exit 1; fi

# Check the selector separately after the save and resume assertions.
adb shell am force-stop "$pkg"
start_game
wait_for_focus "$pkg"
selector_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
adb shell input tap 350 371
sleep 3
capture_game portrait
adb shell input swipe 1120 370 800 370 1500
sleep 3
capture_game rotated
adb shell input tap 350 182
sleep 3
capture_game selected
adb logcat -d -v brief --pid="$selector_pid" > "$RUNNER_TEMP/portrait-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/portrait-log"; then exit 1; fi
grep -F 'Fields selected Tess after orbit radians' "$RUNNER_TEMP/portrait-log" | awk '{if ($NF < -1.3 && $NF > -1.8) ok=1; print} END {exit !ok}'

# No saves or profile shortcuts. Job two was unlocked during this run.
wait_for_focus "$pkg"
adb shell input tap 350 305
sleep 4
capture_game map
adb shell input tap 350 305
sleep 5
capture_game mapplay
adb logcat -d -v brief --pid="$selector_pid" > "$RUNNER_TEMP/map-log"
grep -F 'Fields screen active job market_garden ticks 0 distance 0' "$RUNNER_TEMP/map-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/map-log"; then exit 1; fi

# Measure the initial active window separately from the pause. Log elapsed
# monotonic time, so a fixed-step simulation cannot conceal dropped steps.
adb logcat -d -v monotonic --pid="$primary_pid" > "$RUNNER_TEMP/balanced-timing"
grep -F "Fields screen" "$RUNNER_TEMP/balanced-timing" || true
# Optional A/B trial. Choose Low through the actual settings menu, save,
# restart, open the same job from the map, then repeat the original drag.
# No timing verdict without a matching quality label in the draw trace.
adb shell am force-stop "$pkg"
start_game
wait_for_focus "$pkg"
adb shell input tap 350 435
sleep 3
adb shell input tap 350 492
sleep 2
capture_game presets
adb shell input keyevent KEYCODE_DPAD_UP
sleep 1
adb shell input keyevent KEYCODE_DPAD_CENTER
sleep 5
capture_game quality
adb shell am force-stop "$pkg"
start_game
wait_for_focus "$pkg"
second_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
adb shell input tap 350 305
sleep 4
adb shell input tap 350 242
sleep 7
capture_game repeat
adb shell input swipe 180 540 180 446 9000
sleep 3
capture_game repeatdrive
adb shell input keyevent KEYCODE_HOME
wait_for_focus "$home"
adb logcat -d -v monotonic --pid="$second_pid" > "$RUNNER_TEMP/repeat-timing"
grep -E 'Fields (screen|draws)' "$RUNNER_TEMP/repeat-timing" || true
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/repeat-timing"; then exit 1; fi
if ! grep -q 'Fields draws first_paddock low ' "$RUNNER_TEMP/repeat-timing"; then
  echo 'LOW TRIAL UNVERIFIED. Do not compare presets.'
fi

# Open the previously earned unscored replay via the real pause menu.
# Keep this separate from the strict first-win lifecycle trace above.
start_game
wait_for_focus "$pkg"
test "$(adb shell pidof "$pkg" | tr -d '\r')" = "$second_pid"
capture_game replaypause
if grep -q 'Fields screen results job first_paddock' "$RUNNER_TEMP/repeat-timing"; then
  adb shell input tap 507 404
else
  grep -F 'Fields screen paused job first_paddock' "$RUNNER_TEMP/repeat-timing"
  adb shell input tap 358 400
  sleep 4
  capture_game practiceconfirm
  if cmp -s "$out/android-replaypause.png" "$out/android-practiceconfirm.png"; then echo "Practice tap did not change the pause screen"; exit 1; fi
  adb shell input tap 358 202
fi
sleep 6
capture_game practice
adb shell input motionevent DOWN 180 540
adb shell input motionevent MOVE 180 500
for attempt in $(seq 1 100); do
  adb logcat -d -v brief --pid="$second_pid" > "$RUNNER_TEMP/practice-log"
  if grep -q 'Fields practice held first_paddock count 6 ticks .* dwell 0 screen active won false' "$RUNNER_TEMP/practice-log"; then break; fi
  sleep 1
done
adb shell input motionevent UP 180 500
sleep 2
capture_game practicehold
grep -F 'Fields practice held first_paddock count 6' "$RUNNER_TEMP/practice-log"
grep -q 'dwell 0 screen active won false' "$RUNNER_TEMP/practice-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/practice-log"; then exit 1; fi
adb shell am force-stop "$pkg"
start_game
wait_for_focus "$pkg"
post_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
test "$post_pid" != "$second_pid"
adb shell input tap 348 242
sleep 7
capture_game afterpractice
adb logcat -d -v brief --pid="$post_pid" > "$RUNNER_TEMP/after-log"
grep -F 'Fields screen active job market_garden ticks 0 distance 0' "$RUNNER_TEMP/after-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/after-log"; then exit 1; fi
echo "Cold Continue after practice entered Market Garden on PID $post_pid"

# Run only on this fresh API 35 test emulator with the verified game in front.
# The test package targets itself, so it cannot restart the saved game process.
test -n "${FIELDS_FINGERS:-}"
adb get-serialno | grep -Ex 'emulator-[0-9]+'
adb shell getprop | grep -E '^\[ro\.(boot|kernel)\.qemu\]: \[1\]'
adb install --no-incremental "$FIELDS_FINGERS"
wait_for_focus "$pkg"
test "$(adb shell pidof "$pkg" | tr -d '\r')" = "$post_pid"
adb shell am instrument -w uk.ajlabs.fieldschecks/.Drive > "$RUNNER_TEMP/finger-result"
cat "$RUNNER_TEMP/finger-result"
grep -q 'fields_gesture=complete' "$RUNNER_TEMP/finger-result"
test "$(adb shell pidof "$pkg" | tr -d '\r')" = "$post_pid"
capture_game released
adb logcat -d -v brief --pid="$post_pid" > "$RUNNER_TEMP/finger-log"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/finger-log"; then exit 1; fi
# The shutdown log is a rolling tail. Preserve the complete PID-scoped
# control trace for independent review, including the initial walk.
echo 'BEGIN cold Continue controls'
grep -F 'Fields controls market_garden ' "$RUNNER_TEMP/finger-log"
echo 'END cold Continue controls'
python3 game/platform/fingers/verify.py "$RUNNER_TEMP/finger-log"

# The fresh-install and lifecycle checks above are complete. On this job's
# disposable AVD only, exercise the last field using a byte-for-byte copy
# of the profile earned by campaign_test. Never include this in a win count.
test "$ANDROID_AVD_HOME" = "$RUNNER_TEMP/fields-avd"
adb get-serialno | grep -Ex 'emulator-[0-9]+'
test "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 || test "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1
heavy_job="$(python3 game/platform/heavy_trace.py "$FIELDS_EARNED")"
adb shell am force-stop "$pkg"
adb exec-out run-as "$pkg" cat files/fields-v1.json > "$RUNNER_TEMP/first-win.json"
test -s "$RUNNER_TEMP/first-win.json"
adb shell run-as "$pkg" mv files/fields-v1.json files/fields-v1.original
restore_first() {
  adb shell am force-stop "$pkg"
  adb shell run-as "$pkg" mv files/fields-v1.original files/fields-v1.json
  adb exec-out run-as "$pkg" cat files/fields-v1.json | cmp - "$RUNNER_TEMP/first-win.json"
}
trap 'restore_first; finish' EXIT
adb shell -T "run-as $pkg sh -c 'cat > files/fields-v1.json'" < "$FIELDS_EARNED"
adb exec-out run-as "$pkg" cat files/fields-v1.json | cmp - "$FIELDS_EARNED"
echo "Separate final field probe using desktop-earned profile"
sha256sum "$FIELDS_EARNED"
start_game
wait_for_focus "$pkg"
heavy_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
test -n "$heavy_pid"
adb shell input tap 348 242
sleep 10
wait_for_focus "$pkg"
adb logcat -d -v brief --pid="$heavy_pid" > "$RUNNER_TEMP/heavy"
grep -F "Fields screen active job $heavy_job " "$RUNNER_TEMP/heavy"
capture_game heavy
adb shell input swipe 180 540 180 463 10500
sleep 3
adb shell input swipe 805 211 805 566 5500
sleep 5
capture_game heavyplan
adb shell input keyevent KEYCODE_HOME
wait_for_focus "$home"
adb logcat -d -v brief --pid="$heavy_pid" > "$RUNNER_TEMP/heavy"
grep -E 'Fields (draws|screen|controls)' "$RUNNER_TEMP/heavy"
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|[Gg]odot.*ERROR:|Fatal signal|Failed to load resource' "$RUNNER_TEMP/heavy"; then exit 1; fi
python3 game/platform/heavy_trace.py "$FIELDS_EARNED" "$RUNNER_TEMP/heavy"
restore_first
trap finish EXIT
echo 'Original Android first-win profile restored byte for byte'
