# Fields engineering recovery

Use the actual heads of main and work/astra1-engine. Read AGENTS.md and issues 1 and 7, check outstanding reviews, current failures and the TF-01 work register. No gameplay branch is considered green on the strength of a filename, build start or emulator process check.

## Clean source
Use verified TLS. When direct Git is unavailable, the GitHub connector can fetch_commit for each ref. Pin the returned SHA. Use compare_commits from bootstrap 7d4716425705ddfa3fd2ff571a599b9d085b1904 to that SHA for changed paths, plus unchanged bootstrap files. Skip removed paths. Use fetch_file with encoding base64, decode it to a clean tree and compare git hash-object to each returned blob SHA before import. If the comparison is incomplete use the full Git tree or a clean runner checkout. Never copy a stale generated .godot directory. Keep the private brief, reference media, local test keys and clear APK outside the repository.

## Reproduce
Run at repository root on Godot 4.8 stable. Test profiles are disposable. Check logs for script errors even when a command exits successfully.

```sh
godot --headless --import
godot --headless -s game/sim/regression.gd
godot --headless -s game/sim/routes.gd
godot --headless -s game/platform/recovery_test.gd
godot --headless --fixed-fps 60 -s game/core/play_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/core/campaign_test.gd -- --test-profile
godot --headless -s qa/instant/hud_smoke.gd
godot --headless -s qa/instant/audio_smoke.gd
godot --headless -s tools/art/verify.gd -- sheep tess
godot --headless -s tools/art/contact.gd
godot --headless -s tools/art/coats_check.gd
python3 -m unittest discover -s tools/content
node tools/qa/tutorial_contract.mjs
```

Routes are test inputs in world XZ. They never set animal positions or scores. Compare the first job in the integrated touch test. Test the actual APK separately. The offscreen GL capture is a desktop render.

## Private Android check

The public repository stores source only. Inspect the workflow and shell scripts at the pinned commit. Use a fresh temporary recipient when no matching private key is available. Generate in a new private directory outside the checkout and retain the key locally only for this round.

```sh
umask 077
vault=$(mktemp -d)
openssl req -new -x509 -newkey rsa:3072 -nodes -days 3 -subj "/CN=Fields ephemeral build recipient" -keyout "$vault/recipient.key" -out game/platform/recipient.crt
```

Commit only the public cert with an updated game/platform/build-id and reviewed source on work/astra1-engine. Use a non-force update guarded by the parent head. Check fetch_commit_workflow_runs with event push, the exact commit and Android smoke workflow. Review job logs, then fetch_workflow_run_artifacts and download_workflow_artifact. Do not share temporary download URLs. The sealed archive contains only encrypted QA files. Never upload clear builds, captured screens or keys to public issues.

```sh
cd "$vault"
unzip -p from-ci.zip check.cms | openssl cms -decrypt -binary -inform DER -inkey recipient.key -out qa.tar
tar tf qa.tar
tar xf qa.tar --no-same-owner
sha256sum -c sha256.txt
cat source.txt
sha256sum Fields.apk
```

Match source.txt to the exact tested commit and the APK digest to the build log. Inspect every screen. A first-use system dialog, missing field, same screen after a drive, missing pause or a crashed process fails the check. Report emulator and physical tests separately. The test pipeline generates a new debug signing identity per fresh worker. Replacing one sideloaded test with another may require removing the old app and losing its local save. Private distribution only. Keep the previous working package and exact source available.

## Motion and next-farm checks

Use a disposable test profile. The default campaign is the shipped inventory.
Offham, Mereworth, Faversham and Weald each have three installed jobs. The hedge test
replays the twelve-job campaign with hints disabled. The meadows test checks
divider crossings, the open crop fence tip and split-flock survey guidance.
The Android check must also continue into Market Garden after a cold start.
Never count a fixture-only result towards installed jobs. The motion test
compares a barking dog with a silent control at the same speed. The separate
brake probe measures near-floor travel, which also includes paws in motion.

```sh
godot --headless --fixed-fps 60 -s game/platform/camera_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/motion_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/hedge_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/meadows_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s tools/art/brake_check.gd
```

When promoting new jobs, extend the normal routes, update the APK inventory
check and the campaign count gate together. Continue measuring reloaded scores. For Android
review, check the separate android-result capture and logs. Desktop result.png
alone cannot establish an emulator victory. Check real tick and distance match
on both sides of resume. Normal audio_smoke.gd runs in real time to drain mixer
voices. Accelerated headless time can exit before the audio thread drains.

## Third farm and touch controls

```sh
godot --headless --fixed-fps 60 -s game/platform/thumb_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/orchard_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/save_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/turn_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/sweep_test.gd -- --test-profile
```

The first check uses the Orchard Edge rescue copy, timer and a 19/22 count.
At 1280×720, three thumb origins must all support movement during a second
finger orbit and release independently. Orchard Rows now ships as the seventh job.
The orchard test replays with the timer on and hints off. The storage test
covers transient and persistent write errors and a concurrent revision.
Recheck independent SAVE-06 from 1213de07715aa778e5e5a30999870f86b9d056de
with its own disposable profile. An interrupted write can still lose progress
if Android kills the app before storage becomes writable again.

Turning Gate and Orchard Sweep now ship as jobs eight and nine. The last two
commands replay the installed campaign on Low and High with the timer on.
Check for 38/38 at tick 20978 and 46/46 at tick 28201 and reload all twelve
scores. Review the length and pressure on the orchard approaches with players.
Retest the independent save_integrity_probe.gd from the QA branch at
59fe52900489995bb696bb30c3ce182c17864a7d in a disposable profile. Malformed
scores and campaign gaps must never replace the last good backup.

## Preview, pen crossings and crowding

```sh
godot --headless --fixed-fps 60 -s game/platform/portrait_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/framing_test.gd -- --test-profile
godot --headless -s game/platform/pressure_test.gd
godot --headless -s game/platform/entry_test.gd -- --contact-detail
godot --headless -s game/platform/broadphase_test.gd
```

Check a full orbit, interrupted touches and a second pointer on Dogs. The
framing check projects the rest mesh. Also inspect the actual Android poses.
The pen audit uses the real solver with recorded steering targets. It checks
each arrival against a crossing through the opening, polygon clearance and
continuous dwell. Across all twelve jobs 398 animals entered. One left and returned on
Orchard Sweep and four on Hill and Hollow. Every win required 60 consecutive ticks.
Before #45 the minimum centre spacing fell below 46 cm on Orchard
Edge (31.6 cm, 68 ticks below threshold), Orchard Rows (43.3 cm, 24 ticks)
and Orchard Sweep (39.8 cm, 40 ticks). Inspect the west pen rail on Orchard
Edge at tick 7566. These distances flag crowding. Mesh overlap needs a visual
check. Stronger general separation disturbed four routes and was discarded.
The local contact correction in #45 and two additional recovery casts left
no pair under 46 cm on those routes. The mirrored rail stress cases improved
from 6 failures to 0. Check for separation without rail penetration, especially
when Tess sprints and barks at a trapped group. With the corrected solver
Orchard Edge reaches the hold at tick 14032 and Orchard Rows at tick 19544.

The optional broadphase test compares an experimental empty-cell filter with
the normal solver every tick, alternating the measurement order. The dog and
sheep positions, occupancy and win state must agree. The filter stays outside
the game. Headless step times do not measure mobile rendering speed.

The VIEW_GL lines compare 30 actual draw intervals after five warm frames
at First Paddock tick 360, Orchard Sweep tick 28074 and Hill and Hollow
tick 22000. The desktop replay
holds input while sampling the fixed view. Compare within the same runner.
Use Android logcat Fields draws separately for active emulator gameplay.

## Installed map and Weald jobs

```sh
godot --headless -s qa/instant/hud_smoke.gd
godot --headless -s qa/instant/map_results_probe.gd
godot --headless --fixed-fps 60 -s game/platform/map_touch_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s tools/art/weald_check.gd -- --test-profile content/levels/{valley_gathering,streamside_drive,hill_and_hollow}.json
godot --headless -s game/platform/weald_drive.gd
godot --headless --fixed-fps 60 -s game/platform/divider_test.gd -- --test-profile
```

The 21-row UI fixture tests list capacity. The actual inventory contains
twelve jobs. The final three were promoted unchanged from PR 44. The short
drives intentionally stop at 4/54, 9/62 and 2/70 with zero dwell. Compare the
nearest unpenned sheep with the ordered physical crossing record each tick.
The original Hill and Hollow steering trace should target opening two at
tick 2600. Check that reversing back across a fence changes the target,
without scoring. The separate full campaign must win with 54, 62 and 70
and reload all twelve scores with hints both on and off. The replays
reached the last three holds at ticks 16111, 15279 and 23931. Confirm
the total in the APK inventory check as well as the source manifest.

The valley, stream and hollow captures use real game input. The weald-
prefix is reserved for a staged camera fixture and cannot establish play.
The lane capture is from actual campaign input. Images prefixed fixture-
are staged camera checks. The Android drive clip is a separate silent
software-emulator recording after a cold restart, unsuitable for phone
performance estimates.

Android automation waits for launcher and game focus. A resumed Activity may
be covered by another process. Inspect the screenshots and logcat. The
first six-job run 51203994814 failed behind a Quickstep dialog. Retain that
failure in the history. Run 51225348312 also failed after Home at tick 518,
with two black captures despite the Activity having resumed. The updated
test gives Android time to stop the previous surface, verifies PID and focus,
and rejects a blank capture before tapping Resume. Inspect the pause screen and
do not infer a permanent fix from a later successful run. For cold save verification require a different PID
at relaunch, then a real Play / Continue tap opening Market Garden on that
new PID, in addition to uninterrupted first-job pause and resume.
