# Fields engineering recovery

Use the actual heads of main and work/astra1-engine. Read AGENTS.md and issues 1 and 7, check outstanding reviews, current failures and the TF-01 work register. No gameplay branch is considered green on the strength of a filename, build start or emulator process check.

## Clean source
Use verified TLS. When direct Git is unavailable, the GitHub connector can fetch_commit for each ref. Pin the returned SHA. Use compare_commits from bootstrap 7d4716425705ddfa3fd2ff571a599b9d085b1904 to that SHA for changed paths, plus unchanged bootstrap files. Include .gitignore, README.md and AGENTS.md even if unchanged since bootstrap. Skip removed paths. Use fetch_file with encoding base64, decode it to a clean tree and compare git hash-object to each returned blob SHA before import. If the comparison is incomplete use the full Git tree or a clean runner checkout. Never copy a stale generated .godot directory. Keep the private brief, reference media, local test keys and clear APK outside the repository.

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
continuous dwell. The original four-farm package recorded five exits/returns. With
the wider contact floor the same twelve jobs require 398 real entries
and eight exits/returns on the revised routes. Seven drives use new
recovery casts. Every win must still follow 60 consecutive ticks.

The earlier 46 cm check missed torso intersections. Run the following
additional probes. The posed diagnostic tests a shared interior point.
It exits 1 on either torso or muzzle overlap. Muzzle intersections are
still open even when no torso intersections were sampled. Do not waive
that failure. Body clearance in other play needs visual review.

```sh
godot --headless -s tools/art/fleece_pressure.gd
godot --headless -s tools/art/fleece_pressure.gd -- --routes
```

The installed static index skips empty 3 m cells and excludes distant
pen checks. The optional broadphase test compares every animal and
crossing, occupancy, dwell and result per tick to an exhaustive solver.
The paired measurement before the spacing change covered 160745 ticks.
Headless time is independent of rendering speed.

Run game/platform/live_test.gd with --test-profile immediately after the
normal campaign on the same disposable profile. Leave out --fixed-fps.
It uses visible fields and overlapping orbit, sprint and steering inputs
for 30 seconds on the first and last installed jobs. LIVE_GL measures
draw completions and the first frame with a changed simulation state.
It does not measure display or hardware latency. Headless checks input
only. For Android check the primary Home trace separately from the Low
trial and record both run lengths. The first swipe is now nine seconds.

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
drives intentionally stop at 4/54, 10/62 and 2/70 with zero dwell. Compare the
nearest unpenned sheep with the ordered physical crossing record each tick.
The Hill and Hollow steering trace should target opening two at
tick 2600. Check that reversing back across a fence changes the target,
without scoring. The separate full campaign must win with 54, 62 and 70
and reload all installed scores with hints both on and off. The replays
reached the last three holds at ticks 16140, 20730 and 22430. Confirm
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

## Practice

A first scored win enables practice on that job. Start it from results
or confirm a restart on pause during a replay. No completion event or
score write may occur while practising. The two checks below use separate
contracts. The first checks labels and confirmation commands. The second
wins, taps the real buttons and verifies the persisted file byte for byte.

```sh
godot --headless -s qa/instant/practice_ui_probe.gd
godot --headless --fixed-fps 60 -s game/platform/practice_test.gd -- --test-profile
```

## North Downs chapter

This source has fifteen jobs on five farms. CURRENT.json records the last
verified APK separately. Only count the new jobs on Android when the
matching signed export passes inventory and its private bytes are checked.

The first twelve scores from an older profile must open Downland Drive.
Run chapter_resume.gd with --test-profile on a disposable copy of that
profile before replaying this campaign. Never overwrite a player save.
Keep the same test profile for each full campaign and its map test. The
last row must open Three-Gate Trial with no residual stick input. Downland
Drive must never be mistaken for the Down control. The three original
longer casts remain outside the export in tools/content/fixtures/long_course.
Use downs_drive.gd only for those historical layouts. The shorter layouts
keep the original gate, obstacle and pen geometry.

```sh
godot --headless -s game/platform/rail_spacing.gd
godot --headless -s game/platform/neighbour_test.gd
godot --headless -s game/platform/entry_test.gd -- --contact-detail
godot --headless -s game/platform/downs_passage.gd -- chalk_ridge
godot --headless -s game/platform/downs_passage.gd -- three_gate_trial
godot --headless --fixed-fps 60 -s game/platform/map_touch_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/crowd_test.gd
```

The pen audit records every inward and outward crossing and independently
evaluates the 60 consecutive ticks. Expected final holds are 15036, 20877
and 33230 ticks for 80, 90 and 100 sheep. The separate divider check uses
raw sheep positions and the original gate ends for every forward and
reverse crossing on the two multi-gate jobs. Its pin check records draw
requests, so also inspect trial-plan.png. The crowd test uses synthetic
positions and measures local steering plus manually evaluated poses.
It does not measure a displayed frame, a handset or a scored job.

## Android practice and graphics checks

Run 51243236044 failed the new practice check. The first win, Home and
cold Continue were real, but the four subsequent practice frames had the
same digest and still showed Pause. The test tapped below the button.
At 1280 by 720 the centre of the pause menu's Practice button is (358,400)
and Confirm is (358,202). The alternative Results entry is (507,404).
The desktop touch test now explicitly sets those window dimensions. Check
the new hold log for six sheep, zero dwell and an active unscored session
after 90 consecutive ticks. Verify a second cold Continue into Market
Garden. Inspect the actual field and HUD alongside the log.

Check the package with the exact matching checkout. Every installed job
and the asset manifest must match byte for byte. The content probe also
validates source model hashes, scene import remaps and the compiled script
inventory. It does not compare compiled bytecode with GDScript or validate
the APK signature. Use apksigner separately and match the hash logged by
the clean workflow to the private file.

```sh
python3 tools/qa/apk_probe.py "$APK"
python3 game/platform/package_content.py "$APK"
apksigner verify --verbose --print-certs "$APK"
godot --headless --fixed-fps 60 -s game/platform/quality_test.gd -- --test-profile
```

VIEW_GL prior_balanced restores the previous two shadow projections, 38 m
range, unit mesh threshold and full resolution for a paired comparison.
Balanced uses one 24 m projection. Low disables shadow maps. Compare
actual draw times within a single run. The mobile renderer on API 35 uses
software translation, so sustained long frames remain an open risk until
a handset run. Keep failed evidence, especially missed taps and blank
surfaces, separate from the most recent successful run.

## Close contact and pacing

```sh
godot --headless --fixed-fps 60 -s tools/art/neck_check.gd -- --test-profile
godot --headless --fixed-fps 60 -s tools/art/fleece_pressure.gd -- --shell
godot --headless --fixed-fps 60 -s tools/art/fleece_pressure.gd -- --routes --shell
godot --headless --fixed-fps 60 -s tools/art/fleece_pressure.gd -- --routes --shell --every-tick streamside_drive orchard_sweep
godot --headless -s game/platform/pacing_opening.gd
```

The torso check uses a confirmed interior. The shell check places each
rigid head vertex against the neighbouring torso. Neither tests two
complete heads against each other. Head contact can persist with nose
centres more than 84 mm apart. Preserve both diagnostics.

The optional pacing probe uses analogue inputs for a 3,300 tick first
approach on the archived and installed versions of each Downs
job. A zero first crossing means none occurred. The compact layouts
improved the opening on two fields. Downland Drive needs a wide cast behind each group. Never count short probes as additional jobs on the installed map.

For the independent crossing check run this command on a tree with
game/platform/head_clearance.gd present.

```sh
godot --headless --fixed-fps 60 -s game/platform/head_clearance.gd
```

It compares the 720 rigid triangles of each head in both directions on
Streamside Drive for sheep indices 14 and 17 over ticks 7800 to 8080.
The pre-lift control had 242 affected ticks and the 0ac1b7f1 version had
85. The separate follow-up easing trial had zero in that window. It is
not in the APK built from 6150d73f. Neither a centre-distance heuristic
nor this single pair establishes clearance everywhere.

## Compact screens and private last-field check

The unscaled compact check sends actual joystick and orbit touches while
each starting objective and tutorial is on screen. Run after a completed
campaign in the same disposable test profile. The lower left must work
even when the panel grows. Skip hint must still accept a tap. Mix checks
capture samples from the actual master bus and need a real-time mixer.
Do not apply a fixed frame rate to that probe.

```sh
godot --headless --fixed-fps 60 -s game/platform/compact_touch.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/last_field.gd -- --test-profile
godot --headless -s game/platform/mix_test.gd
python3 game/platform/test_heavy_trace.py
```

The emulator first runs fresh-install, reboot of the game process, Home,
Practice and three-pointer checks using only its own save. A separate
probe then imports the exact desktop-earned test save from the same
checkout using the disposable debug emulator. It verifies bytes, opens
the last field by tapping Continue, moves Tess, raises the camera and
returns Home. Require the matching HEAVY_ANDROID log and visually inspect
android-heavy.png and android-heavyplan.png. Restore the initial Android
save and compare it byte for byte. The test does not demonstrate an
Android campaign playthrough. No save belongs in the evidence archive.

## Verify the compiled runtime

Use the same Godot 4.8 build and a clean working tree from the source
SHA in the sealed bundle. Keep the APK and comparison pack outside
the checkout. In a separate directory for each build, run from the
project root with APK and PACK set to absolute file paths.

```sh
godot --headless --import
godot --headless --export-pack Android "$PACK"
python3 game/platform/package_content.py "$APK"
python3 game/platform/compare_export.py "$APK" "$PACK"
```

PACK must end in .zip. This verifies every compiled game script. The
UID cache and imported scenes have generated identifiers across clean
imports. Their names and non-empty content are checked separately
from the byte comparison. Inspect the Android manifest, signature,
checksum, source receipt and live runs independently.

The clean job runs the two headless campaigns and the rendered campaign
with three separate data directories. Both children must finish before
the timed live GL test. The emulator uses its own fresh save first.

## Fifteen-job verification

The first fifteen-job APK verified on Android used e17601dd. See CURRENT.json.
Do not ascribe later changes to that package. Review Android gestures separately
from the desktop rehearsal. Only the emulator log establishes Android input.

Run the pen audit without test profile flags. Optional job IDs can follow --.
The audit compares each animal against the rectangular pen and actual gate
segment on every tick of the input replay. At the end it uses a separate
fixture to interrupt a 59-tick hold and require 60 fresh ticks. That synthetic
check never contributes to campaign progression. The initial audit found four
steering targets inside or too near solid scenery on Orchard Rows, The Turning
Gate and Valley Gathering. Test waypoints now clear those obstructions.

```sh
godot --headless -s game/platform/pen_crossings.gd
godot --headless --fixed-fps 60 -s game/platform/header_band.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/settings_touch.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/touch_orders.gd -- --test-profile
```

The header check measures authored guidance after resizing. The compact
test also uses intentionally longer strings and needs an earned test save.
Run the PCM mixer check in real time, without a fixed frame rate.
A successful sample comparison does not assess the sound on a phone.

## 07:46 UK · integrated gait and controller checkpoint

Preserve the last signed DEV named in CURRENT.json. Its source is
27e87aedacd85530cfc5b243133472e2f340fa23, integrated via #79 at
fc9ba587f97562f6288d6e065afd5077c23d4252. Test job 158387739859.
The first #79 run on 8f14e45e missed the expected walk band after
sprint lift. A full-travel reading was followed by 0.185 and neutral.
Drive.java now models a gradual return and continuing small movements.
The same verifier saw 0.428 on tick 350, sprint with movement and
orbit on 453, separate lifts on 605 and 757, neutral on 877.
Use only the cold Continue PID for independent review. The shutdown
tail alone drops the first few samples. Extract the block bounded by
BEGIN and END cold Continue controls on newer runs.

The extra final-field check used a desktop-earned profile after the
independent first-win and practice path on the disposable Android 15
x86-64 emulator. All 100 loaded, movement and orbit released, 5.605 m
travel, first-win save restored byte for byte. This is a loading and
input check. Only desktop has a complete campaign. Balanced software
rendering took 547 ms median, 657 ms at p95 across 69 intervals.
Severe stutter remains open. No physical phone or listening result.

After that APK, #74 (39ad6fe8) supplies leg rotations during braking.
#82 (f9bdacb6) binds the art pass and holds a gait within the overlap
at three adjacent thresholds. #83 (1a9f7847) extends the same binding
to reduce loaded-paw slip while steering. #80 (78b00057) changes four
hints, and #81 (e8782946) adds the PID-scoped trace diagnostic.
Use the actual tested SHA and verify all subsequent merges before
comparing a package. The draft last six jobs remain outside the game.

Run the following commands from a clean Godot 4.8 stable import.

```sh
godot --headless --fixed-fps 60 -s game/platform/stride_test.gd -- --test-profile
godot --headless --fixed-fps 60 -s tools/art/paw_check.gd -- --test-profile
godot --headless --fixed-fps 60 -s tools/art/gait_switch_probe.gd -- --test-profile
godot --headless --fixed-fps 60 -s game/platform/turn_test.gd -- --wide
node qa/instant/gesture_diagnose_test.mjs
node tools/qa/gesture_diagnose.mjs cold-continue.log
```

The turn test compares the game to straight braking alone across 374
steering cases, each repeated over 24 phases. The local comparison
had 371 lower peaks and RMS values by more than 0.05 mm and no worse
case, with unchanged contact counts and airborne streaks. Peak residual
slip was 110.692 mm. This requires visual review. For a shorter gate,
omit both -- and --wide. Do not pass --test-profile to the turn script,
which accepts onset numbers. Use an earned test profile for compact
touch, last field and live tests before practice resets the test save.
Always run headless gameplay checks without FIELDS_CAPTURE unless a
specific script supports it. Capture is for the separate rendered run.

Balanced uses a bone-following shadow batch for flocks of 70 and above.
High keeps original shadow casting. Low uses contact marks. The lit
models and gameplay remain identical across shadow treatments.
The paired comparisons and lateral stride camera are diagnostic only.
Frame sequences recorded at a fixed step cannot establish live FPS.
Recheck the final APK independently. Keep the source, version,
size, digest, verdict, gameplay and previous signed fallback together.


## Clean verification before handoff

Start in a fresh Git checkout of the exact build SHA with no edits or
untracked files. The Android job checks the revision before Godot import.
Use a separate checkout for local work. On Ubuntu 24.04 with libzstd,
compare the APK to a clean Godot 4.8 export of the same revision. Keep
the package, output ZIP and any credentials outside the checkout.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 2 --python game/platform/source_check.py
godot --headless --import
godot --headless --export-pack Android ../local-pack.zip
python3 game/platform/package_content.py ../Fields.apk
python3 game/platform/compare_export.py ../Fields.apk ../local-pack.zip
python3 game/platform/scene_check.py ../Fields.apk ../local-pack.zip
```

The Blender check uses 4.3.2 on the local review host and requires all
seven editable projects. It checks external dependencies, compares the exported triangle counts
and materials with the manifest and checks the named bones and clips
against the editable projects.
It cannot prove an identical re-export. The runner checks the shipped
payload separately. The second comparison opens seven compressed models
and one field scene. It checks every expanded byte except the 22 generated
node IDs, checks their counts and uniqueness within each scene and compares
resource path-to-ID mappings independently of their record order. A
changed scene hierarchy requires review before changing the counts.
Neither comparison replaces signature, install or gesture checks.
Never identify a build by size alone. Two older signed builds shared a
byte count but differed in compiled scripts and digests.

## 09:00 clean package and recovery

The release job runs with a fresh recipient and no changes to shipped
gameplay. CURRENT.json names the verified predecessor, never a speculative
result of this run. For this run match the pinned push SHA to source.txt,
the workflow job and the local build. Verify the checksum against the
clear package only in private storage. Keep the last green if any check
fails. New debug certificates can prevent in-place updates. Removing
a previous installation can erase local progress.

Run the mixer with wall time. Accelerating simulation alone can leave
audio buffers empty. The separate diagnostic below is expected to return
nonzero while visible contact issues remain. Keep those failures in the
release report even if the regular regression suite succeeds.

```sh
godot --headless -s game/platform/mix_test.gd
godot --headless --fixed-fps 60 -s tools/art/sole_replay.gd -- --test-profile --strict
```

For the optional local pack, open the intact Android export ZIP with
Godot 4.8 stable via `godot --main-pack ../local-pack.zip`. This is a
desktop compatibility check. Keep the separate Android install evidence.

## Jobs 16 to 21, 25 December 2026

Kent Downs Estate (16-18) and Romney Marsh (19-21) are installed. IDs, titles,
farms, order and flock sizes follow the approved campaign. The staged TF-08
layouts are not used: they shared one 164 x 154 m field and three square blocks
of sheep. Each job now has its own compact layout. Jobs 18, 20 and 21 start a
group in every paddock through the canonical start_stage contract, with
full-width dividers and a full-width pen line.

Recorded drives use the stick only, with no bark or nip. routes.gd, campaign_test.gd
and hedge_test.gd replay them. .github/workflows/final-six.yml runs all three,
the scenery audit and a browser boot of the web export.

On Romney Marsh the internal dividers draw as ditches. Collision is the same
line as a rail; the banks stay inside the 0.4 m sheep clearance.
Not tested: any physical phone. #113 (trot regrounding) is still on hold for its
5/432 delayed Focus failures and is not included here.

## Weight at speed, 25 December 2026

Jay asked for realistic running: slides are wanted. Braking and lateral grip in
Flock.advance_dog now fall from 23 m/s2 at 3 m/s to 10.5 m/s2 (about 1 g) at
6 m/s. Acceleration, top speed and walking are unchanged. All earlier tick
counts in this file predate it. The strict paw-plant limits in brake_sweep.gd
describe the old stop and are no longer a release gate. Final holds:

- first_paddock: 627
- market_garden: 2589
- meadow_gate: 3825
- hedge_bend: 5545
- orchard_edge: 14026
- long_meadow: 9746
- orchard_rows: 30159
- the_turning_gate: 19547
- orchard_sweep: 46476
- valley_gathering: 15056
- streamside_drive: 12568
- hill_and_hollow: 23936
- downland_drive: 7280
- chalk_ridge: 20903
- three_gate_trial: 30204
- woodland_margin: 24999
- estate_roundup: 29412
- golden_hill: 24626
- marsh_patrol: 31485
- ditchside_gathering: 26806
- tess_grand_trial: 33204

The web page (web/shell.html) draws the landscape game sideways when a phone is
upright, caps the pixel ratio at 2 and re-attaches off-screen colour textures on
iOS (godotengine/godot#126426). Add ?debug to the address for on-screen errors.

## Look, feel and dogs, 26 December 2026

Everything here is presentation except the dog traits. Tess is exactly 1.0
throughout, so the final holds above are unchanged.

| File | What it does |
|---|---|
| game/art/fur.gd | Shell fur, coat colours for the four dogs, curly wool on small flocks |
| game/art/meadow.gd | Dense swaying grass that wraps around the dog in the vertex shader |
| game/core/lighting.gd | golden_hour(), dusk sky and loose leaves on trees and hedges |
| game/core/feel.gd | Bark ripple, turf, birds, head look, camera lean, chimes and the detail guard |
| game/core/dogs.gd | The four dogs, their pips and traits |
| game/ui/cosy.gd | Warm menu theme over the existing HUD pages |
| game/core/field.gd turn_view() | Eased, damped camera drag. Camera speed defaults to 0.6 |

The detail guard in feel.gd lowers fur, grass and leaves when play stays under
about 42 frames a second. It never changes input or the simulation.

A build with the "preview" feature uses user://fields-preview.json, copied once
from the live save, and opens every job.

Not tested: frame rate on any phone, full jobs with Moss, Bracken or Fern, and
an Android package with these changes.

### Next, in Jay's order of interest
1. Match the visual concept video: stone walls, cottages, foxgloves, better barns.
2. Fuller recordings. The barks lost their high end in cleaning and the sheep
   calls are cut short. New barks need Jay's original clip, kept private.
3. Markings closer to the real Tess, from photos Jay will share privately.
4. Frame times on a real Android phone and iPhone, with 6 and 160 sheep.
5. A new Android package. The banks are now tracked in assets/.
