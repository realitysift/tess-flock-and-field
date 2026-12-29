# Fields: working agreement

## Read this first (26 December 2026)
This section is current and wins over anything below it. The rest of the file is the plan for the 22-23 December overnight relay. Its deadline, schedule and role rota are over. Its privacy rules still apply.

**State.** All 21 jobs across 7 farms are playable and tested. Read the last sections of `game/platform/HANDOVER.md` before changing anything.

**Jay's decisions. Do not undo these.**
- Tess has weight. Skidding at speed is wanted. Do not spend time on paw-slide or planted-foot limits.
- The look is warm and nostalgic, with thick grass and real fur. It should look like a very realistic cartoon: see "The drawn look" in `ART.md`, which leads it. The menu is a living farm scene with wooden buttons and paw prints, not web panels.
- Children play this. Rewards are earned and shown plainly. No loot boxes, random rewards, near misses, ads or purchases.
- Stars are for pace, never for calm or creeping (`game/core/pace.gd`). Sheep gallop when chased, barked at or nipped, and none of that ever costs a star. Slow play is always allowed and always gets one star.
- Crazy Fields is a separate set of silly levels in `content/crazy/`. Three stars on Orchard Rows opens it. Its levels are not part of the 21 jobs, their unlocks or their totals. One daft idea per level, about a minute each, and nobody can lose.
- Four dogs. Tess is the strongest overall. Her traits stay at exactly 1.0, because the 21 recorded drives depend on them.
- The camera starts gentle, eases in and stays level on a sideways swipe. Only the player tilts it. Nothing in the game may swing it towards the ground. Scenery between the lens and the dog folds away instead (`part_leaves` in `lighting.gd`), so new hedges and bushes should use the leaf material.
- It must stay smooth on iPhone Safari and Android Chrome. The shared preview is the safe place to try things. The live site is not.
- For the four dogs and the sheep, use the [Blender sources](tools/art/source/) and [exporter](tools/art/export_animals.py) in the Animals (#128) note in [NEXT.md](NEXT.md#notes-for-whoever-is-next). The old generators and repaint scripts can overwrite the sculpts and clips.
- Only `assets/voice.bank` and `assets/sheep.bank` are approved for the public repo. Never add Tess's photos, video, original recordings or speech.

**If Jay just says "wake up" or "go"**, follow "When Jay wakes you" in `NEXT.md` on `work/fields`. Do not ask him what to do.

**How to work.** Everyone builds the same game together. There is one shared branch, one preview and one handover note.
- **Start:** `git fetch`, check out `work/fields` and read `NEXT.md`. It says what is done, what is next and who is on what. Put your name on a line and begin.
- **During:** commit small, finished steps to `work/fields`. Pull with rebase before each push. Never force-push or keep a private branch. Others build on what you push, so leave it working.
- **See it:** every push updates https://realitysift.github.io/tess-flock-and-field/preview/ and its `look.html`, which shows all 7 farms, every screen on a wide phone, a small phone and a tablet, and what each farm costs to draw. It also replays all 21 jobs. If a check breaks after your push, fixing it comes first.
- **Stop or swap:** update your line in `NEXT.md` in the same push: what works, what is half done and the next step. Whoever comes next should need nothing else.
- Two people at once is fine if they are on different lines of `NEXT.md`, which lists the files for each. Need a change in someone else's file? Make it small, say so in the commit message and push it soon.
- `main` is the version Jay has approved. One open pull request carries `work/fields` into it. Only Jay's yes merges it, and the live site changes only when he says so.
- A change to `game/sim/`, a level or Tess's traits must keep all 21 recorded drives passing, both the walking ones (`routes.gd`) and the flat-out ones (`chase.gd`).
- Pull requests #75, #91, #96 and #113 are leftovers from 23 December. Do not build on them.
- **Look before you measure.** Open `look.html`, name the three weakest things in your part, fix them and push again. Do at least three rounds before calling it done.
- Judge a change by what a player would notice. Write a test only for something that could break, and push it with the change it protects.
- Report what a player can now see or do. Skip status rounds that change nothing. Say plainly what you did not test.


**Anti-groupthink: build, challenge, prove.** (27 December 2026)
- AI agreement is not evidence. Do not promote an agent's suggestion, repeated opinion or convenient technical compromise into a permanent game rule. Jay's decisions and approved artistic direction take precedence; everything else is a reversible working hypothesis.
- Assign work by demonstrated strengths, not model loyalty or rivalry. One builder owns a change; a different agent reviews it against the player's goal and the actual build, not the builder's confidence. Claude may build directly when that is faster; use another reviewer for Claude's own changes.
- Before endorsing a consequential proposal, identify its strongest downside, one plausible alternative and the evidence that would distinguish them. Do not manufacture disagreement when the evidence is clear. If discussion goes in circles, stop after two exchanges: make a small reversible comparison, or ask Jay one specific question if the choice affects his creative direction.
- Build first, then verify the relevant risk. A normal development round should leave a player-visible improvement, a specific regression fix, or a concrete blocker; no rounds spent exchanging praise, writing status reports or adding speculative test infrastructure. Preserve the existing campaign, save, input, privacy and release checks; use targeted tests for new risks.
- Review independently: look at or play the exact candidate before accepting another agent's verdict. Compare before and after against the approved goal. Say what is worse, not just what passes. A screenshot or a headless test alone does not establish smooth play on a phone.
- Do not silently turn an experimental limitation into a feature or reduce the creative target to make tests pass. Revert an unsuccessful experiment instead of stacking fixes on it. Keep the last working commit recoverable.
- Keep handoffs in NEXT.md short and actionable: actual result, weakest remaining issue, next useful step. Continue on unblocked work without waiting for acknowledgements. Jay should see and approve meaningful creative milestones, not every small engineering choice.

---

# Earlier plan: 22-23 December overnight relay
**Deadline:** 23 Dec 2026 10:00 Europe/London. **Source-only public repo.** No original photographs/video of Tess, personal information, private references, secrets, unlicensed assets, private files, APKs or paid services in this repository. Original game model/rig/animations/textures/code are permitted. Keep private reference media and release APK delivery separate.

## Authority
Jay (creative director) owns the approved specification (16,478 words, shared privately). This public operational overlay does not replace that brief. Full target: 7 original Kent-inspired chapters, 21 escalating jobs, playable Tess from launch; at least 6 genuinely complete individually polished jobs / 3 distinctly different farms is the proposed overnight beta content gate, not automatic authorization to cut the full vision. No placeholder graphics, nonworking buttons, fake wins, forced harm, inaccessible levels, network-required runtime, ads, paywalls or feature claims without evidence. Quality priority: beautiful 3D and responsive movement/camera > coherent/recoverable herd > complete playing path > quantity. Do not declare beta without valid APK and release evidence. If physical Android unavailable, identify exactly what was not tested.

## Roles and ownership
- **Astra 1** `work/astra1-engine`: sole canonical integrator. Engine/export, input, player/camera, simulation, collision, gates, scoring, persistence, bootstrap; builds signed test APK. Own `game/core/`, `game/sim/`, `game/platform/`, engine config, integration. First prove an actual APK smoke and publish module contracts before feature implementation. Lead can delegate bounded fixes after claiming.
- **Astra 2** `work/astra2-art`: original Blender Tess hero model, skin/rig, idle/walk/trot/run/sprint/crouch/bark/nip/celebrate; sheep, wool and multiple coat variants; terrain, trees/hedges/grass, fence/gates, farm objects, light/shadows, environment kit, audio asset collaboration. Own `assets/`, `game/art/`, `tools/art/`; engine-ready exports + editable source + licenses. Show actual in-engine chase-cam views, speed-correct foot contact, profiling. No private dog media committed or shared externally.
- **Sol Instant 1** `work/instant1-levels`: schema-driven farm layouts, seeded sheep spawns, gate/pen geometry, progression and tutorial objectives, increasing challenge, unique mission data and validation. Own `content/`, `tools/content/`. Make first 3 Offham jobs solveable, then distinct Mereworth/Faversham; full 21 via stable data if tested. Do not modify engine or art files; deliver validated data/fixtures.
- **Sol Instant 2** `work/instant2-ux-qa`: UI/HUD, settings, tutorial messages, menu/results/map, audio cues and lifecycle, device/aspect/multitouch test harness, packaging assistance (research and tests, not alternate engine). Own `game/ui/`, `game/audio/`, `qa/instant/`, `tools/qa/`; implement tested narrow interfaces, no core duplication. Support APK smoke validation early.
- **Sol High coordinator/independent QA** `qa/sol-high`: this chat. Cross-chat synthesis, release gate, issue register, build sync, independent actual playthroughs, reproducible faults, performance/visual evaluation, regression, arbitration. Own `qa/independent/`, `coordination/`. Do not rubber-stamp Astra tests. Do not override canonical build.
- **Claude** optional external reviewer on exact pinned source: independent read-only check of highest-risk faults, no dependency, no forced paid credits. If unavailable or silent, continue immediately; Sol High and Instant 2 cover independent QA. No essential build/retrieval job reserved for Claude.

## Handshake & single source
Each chat must select its real role/model, attach this repository and the private brief, clone/fetch actual main, verify SHA, get/read AGENTS.md and report capability, branch, environment, build command and blockers in its issue. Test actual read and branch write; a link alone is not proof. Do not access other project private data. No work on main except Astra 1 for code and coordinator bootstrap/register. Work on own branch from main; avoid cross-owner edits; pull requests with explicit base SHA, changed files, small reproducible tests/logs, screenshot/video references if relevant, next risks; only lead merges after interface and clean build verification. Do not force-push or overwrite last green. If main advances, rebase/merge cleanly; do not manually cherry-pick old artifacts to claim newer source. Commit before handing off; register exact source SHA, build SHA/artifact SHA256, test environment, what is not run. Update coordination through issues/Concord; no claims on behalf of idle agents. If repo retrieval fails, stop that write, report blocker immediately, use useful isolated work, then verify before integration.

## Technical preflight & engineering contract
Godot 4.8 and Blender 4.3.2 were observed in coordinator workspace; Java 21 present; Android SDK/export templates/Gradle/adb not found there. Verify on each actual runner. Prefer Godot with mobile/compatibility renderer and native export *only if* early clean APK pipeline works. Use the public repo's eligible free GitHub Actions runner with official pinned engine/export templates and SDK if local packaging absent; verify availability and no paid workflow. Prove a minimal APK by 21:45 UK before locking engine. If unavailable, lead evaluates one bundled WebGL/native WebView alternative using prior proven Android method; do not launch two parallel game engines. No direct copies of Jump Up art/story or broken architecture. Record engine/tool versions, exact smoke build commands, pinned dependencies, export compatibility and failure route. 
Lead's contract by first checkpoint: metres, coordinate/up axis, forward convention, asset scale/pivots/bind pose, player input struct (move vector, camera delta, sprint, crouch, bark and nip single edges, reset), authoritative fixed 60Hz tick and physics order; dog controller intent/speed/position/pose; sheep unique IDs and spatial-neighbour data; collider/gate/destination schema; mission events and idempotent victory; level JSON validation; save schema and version; UI state/callbacks plus renderer visual state. Use fixed simulation with render interpolation; determine actual engine timestep and tests. Separate physics truth from presentation. All data local and source-controlled. 
Prior Jump Up R26 QA recovery: https://github.com/realitysift/jump-up/blob/qa/r26-f50f33b0144b/qa/r26/README.md ; public QA recovery branch contains R12–26 increments; verify actual recovered code and manifest before copying. R26 game SHA f50f33b0144b8d29ed4d4b10b32bc8c6b49f8913 known from prior QA; transport differs. Reuse pointer ownership, interrupted input reset, lifecycle, save conflict handling and regression/repro patterns; distinguish confirmed fixes from unresolved locomotion, audio, or Depot clock. AJ Labs Test's successful Dildo Dash relay demonstrates independent exact-commit QA, not physical Android validation. No irrelevant legacy or unverified code port.

## Quality and timed gates (UK)
- 20:50–21:45 preflight: all role handshakes, source baseline, selected engine, actual minimal APK build and validity, contracts, asset kit direction, QA fixtures. If SDK/export is blocked, report immediately, never leave package until dawn.
- 21:45–23:45 genuine vertical slice: animated movement and camera; living flock, collisions, gate/pen count, first complete job. Integrate continuously; actual render and input trace, compile and deterministic tests. Art and UI should be visibly integrated, not screenshots from Blender only.
- 23:45–01:45 benchmark Farm 01: natural gaits, bark/nip/crouch, responsive landscape joystick/camera, 3 beginner jobs, step-verified tutorial, full menus/results/save/retry; attractive art compared to approved reference; real APK candidate again. Nothing exposes unfinished functionality.
- 01:45–03:45 extend campaign: distinct farms and hand-tested jobs, progression, beta finale, practice/replay, audio and selector. Aim full 21 jobs when same quality and real test achieved. No recoloured clones, teleport victories or fake counts.
- 03:45–06:15 polish: profile representative first and heaviest scene, 6/20/50/80/100/160 sheep fixtures as feasible, frame time p95, low-percentile/stutters, render and actual input responsiveness; target 60fps / stable 30 fallback, not hypothetical claims. Correct clipping, slides, camera jitter, saves, backgrounding, duplicate results and flock corner deadlocks.
- 06:15–08:30 full clean campaign and regression, actual APK plus offline install/launch on any accessible named device or emulator (label distinction), visual comparison, fix P0/P1, no expansion until green. 
- 08:30 feature freeze; final 90 minutes clean package/independent verification, checksum/source matching, release notes, delivery. No speculative changes. Deliver by 10:00, report missed gates instead of pretending.

## Cadence / independent work
Start each role immediately after user activation, then create *its own* bounded hourly automation in its own correctly selected chat if authorized; confirm exact schedule, timezone, model, repo retrieval. Proposed rounds :00 Astra 1, :05 Astra 2, :20 Instant 1, :30 Instant 2, :45 coordinator; every role starts from latest green and writes its branch & issue. No waiting for another agent: work own backlog or tests; escalate after one blocked attempt, no repeated idle rounds. Use actual scheduling capabilities / availability only; hours do not prove background work. Stop all recurring development at release handover; final coordinator check 10:00. 
Every update: status + time, task/role, checked-out SHA, source/artifact SHA, actual changed paths, exact commands/results, screenshots/trace if relevant, P0/P1 defects, next action, blocker, APK status. Commit real incremental improvements not merely updates. Sole lead merges; preserve last green. 
Verdicts: VERIFIED PASS, FAIL, BLOCKED, NOT RUN, IMPLEMENTED awaiting test. P0 crash/cannot launch/win/save; P1 major broken core/graphics/control/performance; P2 polish, P3 optional. No hiding skips or treating synthetic test as physical device proof.

## Release gates
1. Verified reproducible clean source + APK; checksum and version.
2. Actual polished original 3D hero dog, moving limbs/gaits/pose blends, realistic sheep and three visually distinct farms; reference compare with real capture.
3. Camera-relative analog joystick/multitouch and action buttons; no stuck input/diagonal overspeed or sliding/jitter; pause/resume/rotation clean.
4. Coherent flock at varying density, pressure/release, approach angle, sheep de-clump/recover, collisions true gates; non-graphic bark/nip with correct local state, cooldown, eligibility.
5. Unique physical sheep inside pen for dwell; exactly one result, retry/progression; no goal teleport or false score.
6. Tutorial beginner actions verified, six polished jobs / three farms proposed minimum, coherent start-middle-finale, stable replay/practice; record actual inventory vs full 21 goal.
7. Functional title/play/map/dog/settings, HUD touch accessibility, audio, local versioned saves, reset/recovery, best scores stable.
8. Performance actual representative test with device/scene/preset, frame-time, stutters, loading, touch; quality settings real. No phone FPS fabricated from desktop.
9. Valid real APK, manifest/ABI/permissions/size/checksum, offline play and install if supported; actual real Pixel or emulator explicit; not tested if unavailable.
10. Independent exact-build QA, no P0/P1 blockers; privacy/licensing/source manifest; actual gameplay footage not concept.
Deliver APK privately via approved file delivery, source commit/tag, SHA256 and consolidated report, actual gameplay capture, player guide and known limits. Public repo source-only; preserve full vision and tell Jay if proposed beta scope or deadline not satisfied.
