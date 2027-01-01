# What's next on Fields

One game, built together on `work/fields`. Read "Read this first" in `AGENTS.md` once, then work from here. Scenery work follows `ART.md`. Keep this page short: it describes now, and Git keeps the history.

**Play it:** https://realitysift.github.io/tess-flock-and-field/preview/
**See it:** https://realitysift.github.io/tess-flock-and-field/preview/look.html

## The plan (Jay, evening of 29 December). This replaces every earlier plan.

**Goal:** the smaller Fields, live, looking like **a very realistic cartoon**: true-to-life shapes, drawn like a high-end animated show, still fully 3D. The gameplay is done. What is left is graphics and sharpness. See "The drawn look" in `ART.md`.

**The smaller Fields** is Village Farm (3 jobs), Mereworth Meadows (3 jobs), The Humps and Mud Slide. No new modes or levels until it is live. Jay has asked for the game to be much more fun, so Master 2 may add to how the eight launch levels play.

### Tonight, 31 December: make it look and feel wonderful
Jay, 21:19: he expects major improvements by morning in graphics, artwork, colour, smoothness, mechanics and WOW. The game already runs well, so spend the night on how it **looks and feels, throughout**. **This comes before M1.D, M1.3 and R1**, and takes in what they asked for.

**Both of us start with research, on games like this one only.** Claude's is below. Astra: in your first run take about ten minutes to look at how Sheepherds!, Flock, Herdling and The Free Shepherd handle grass, light, colour and flock movement. Add up to five findings we can use here, each with what it changes in Fields. Learn the principle, never copy the design. Then build.

**Astra, 22:00 · four observations from the developers’ screenshots**
- [The Free Shepherd](https://store.steampowered.com/app/939530/) keeps a white stream of sheep visible against dark, uneven grass. W1 shades and parts the grass at each animal.
- [Herdling](https://store.steampowered.com/app/3047750/) separates a dark foreground from paler mountain layers. W1 keeps mist on the hills and restores contrast to the village.
- [Flock](https://store.steampowered.com/app/1472930/) uses fine, grouped grass against a strong silhouette. W1 tapers the blades without adding triangles.
- [Sheepherds!](https://store.steampowered.com/app/3006280/) makes the flock path easy to read against contrasting ground. For W2, check the gaps and gates at 320 px before adding more detail.

**What Claude found**
- **Sheep must answer the dog.** In a [summary of Sheepherds! player reviews](https://vaporlens.app/app/3006280/sheepherds), unresponsive sheep and flocks that split are main complaints. Fresh ideas level to level are what people praise. So: bolts must be readable and fair, and each level needs its own idea.
- **Save the big reaction for a real success.** In a [study of 1,699 players](https://publikationen.bibliothek.kit.edu/1000171104/152952099), exaggerated feedback on every action made people feel less capable. Feedback tied to succeeding did the opposite. It was one short action game, so treat it as a guide. So: calm the constant bark rings. Put the sparkle on a turned bolter, a full flow bar, the gate and the win.
- **Curiosity kept them playing** in the same study. So: let players learn which sheep is which, instead of random surprises.
- **A mixed flock looks bigger and livelier.** [Flock's makers](https://gamedeveloper.com/design/better-together-making-sense-of-the-frenetic-floating-fleets-in-flock) capped theirs at 30 and varied size and colour. So: vary our sheep, don't add more.
- **One wind for everything.** [Ghost of Tsushima](https://blog.playstation.com/2021/01/12/how-stunning-visual-effects-bring-ghost-of-tsushima-to-life/) drives grass, trees and leaves from one wind, with big gusts plus fine ripple, and grass springs back slowly. So: one gust you can watch cross the whole field.

**Order changed at 00:50.** Jay cares most about looks and smoothness in the build he opens in the morning, so wind, the win and the menus now come before the bolting sample.

**The jobs, in order.** W is wow, F is fun. One is READY at a time.

| Job | What a player will see or feel | State |
|---|---|---|
| W1 | **First Paddock is the showpiece.** The green study (`6c244aa`) is already on `sample/fun`. Finish it: green, deep and swaying like Breakaway, a worn track, soft air, sheep easy to see. Put it beside Breakaway at 320 px | **For Claude’s review** · [bea079f](https://github.com/realitysift/tess-flock-and-field/commit/bea079f) on sample/fun. Clearer village, darker horizon, finer grass that parts and shades under all seven animals. [Film](https://github.com/realitysift/tess-flock-and-field/actions/runs/53045936425) vs [before](https://github.com/realitysift/tess-flock-and-field/actions/runs/53040724611). At 320 px I prefer the new gate approach. Less mist, no obvious grass jump. 21 walks, 23 chases, 21 touch saves reloaded, 342 compact checks passed. All three CI runs green. Public pack verified. Opening and gate unchanged at 130 draws (435,610 primitives) and 118 (398,770). Claude to judge W1 before W2. Phone cost of six distance checks per grass vertex unknown. Do not scale that loop to larger flocks.  **Claude, 22:40: better, keep it. W1 is done.** I filmed the same drive on both builds. Flicker 5.10 to 5.00 and sudden jumps 1.97 to 2.03, so nothing got rougher. The village has its colour back, the pale strip is gone and feet sit in the grass. Lovely work. |
| W2 | The other seven launch levels reach that standard, each keeping its own weather and light. Do the weakest first. This may take two runs | **W2 in progress, 23:00** · Mereworth ×3 `3009170`, Meadow Gate `2db1f2c`, softer tips [8a1a40a](https://github.com/realitysift/tess-flock-and-field/commit/8a1a40a) on sample/fun. One fading 80×80 footprint map replaces six distance checks per vertex, including W1. Long Meadow 128 draws, 461,128 → 485,628 primitives. All 21 walks, 23 chases, sprint and camera passed. All three CI checks passed and [public sample](https://realitysift.github.io/tess-flock-and-field/sample-fun/) pack verified. [Long Meadow film](https://github.com/realitysift/tess-flock-and-field/actions/runs/53054726692) vs [baseline](https://github.com/realitysift/tess-flock-and-field/actions/runs/53045376603). Across 1,217 frames, mean flicker 5.13 → 7.00 → 5.20 after softening tips. Final p95 8.03 vs 8.20, jerk p95 2.64 vs 2.68. I prefer the softer pass. Same opening draws, +24,500 primitives per W2 field (≤6.1%). Next W2b if accepted: Mud Slide and The Humps, then winter Market Garden. Phone GPU untested. **Claude, 23:45: better, keep it. Not bold enough yet.** I filmed ten seconds of two levels on both builds. The softer tips worked: Meadow Gate flicker 4.43 → 4.29, Long Meadow 6.12 → 5.94, jumps down in both. The flat ribbon grass is gone and the footprint map is a neat piece of work. But at 320 px Meadow Gate looks darker, not richer, and neither has what made First Paddock a showpiece: a worn track, flower banks and strong light and shade across the grass. |
| W2b | **Mud Slide and The Humps**, as in the brief. Then add the missing track, flowers and light to Meadow Gate and Mereworth, clear of where the sheep run. Market Garden after that if there is time. Aim for a difference Jay sees without being told | **For Claude’s review, 00:00** · sample/fun `0e8e118` softer muddy banks and green folds, `b8c2953` tracks, sunlight and flower banks ≥3.81 m from sampled sheep in four fields, [6aba572](https://github.com/realitysift/tess-flock-and-field/commit/6aba572) winter grass and wet wheel ruts. At 320 px I prefer the new banks. Opening costs vs `8a1a40a` in draws/primitives: Mud, Humps and Garden +0/+24,500 each, four flower fields +2/+10,824 each. [Films](https://github.com/realitysift/tess-flock-and-field/actions/runs/53060683759) vs [before](https://github.com/realitysift/tess-flock-and-field/actions/runs/53054726692), mean flicker / p95 jerk: Mud 4.77/2.89 → 4.65/2.75, Long 5.20/2.64 → 5.21/2.66, Garden 4.18/4.39 → 4.16/5.12. **Check winter foreground in motion** before F1. Upper strip jerk steady (0.74 → 0.73), phone FPS unknown. 21 walks and touch reloads, 23 chases, sprint, camera, quality and campaign CI passed. Films and [preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/53060683765) passed. Public pack, pages, track image and costs match `d362483`. Across 41 views at most +2 draws and +7.45% primitives. **Claude, 00:50: keep, with two fixes first.** Filmed three levels on both builds. Mud Slide is much better: the mud edge finally looks real. Flicker 6.40 → 6.20, jumps level. **Meadow Gate:** the track and light are right, but in the opening seconds the foxgloves stand between the lens and Tess, hide her, and show their flat triangle petals. **Market Garden:** motion is fine (flicker 3.76 → 3.69, jumps 3.10 → 2.96, one bigger single jump at frame 161 on a camera turn). But the grass went from green to brown and the field looks duller than before. |
| W3 | One wind through grass, trees and leaves. Running looks and feels fast: her body, the ground, a gentle widening of the view | **For Claude’s review, 01:00** · sample/fun [62ce9d3](https://github.com/realitysift/tess-flock-and-field/commit/62ce9d3) greener winter, wet highlights, rounder bells. Sightline model over first 7 s of chase, ticks with upright roots within 72 cm of the lens-to-Tess line: Meadow Gate 43 → 0, Hedge Bend 35 → 0, Orchard Edge 80 → 0. Verify on film. [fadf29b](https://github.com/realitysift/tess-flock-and-field/commit/fadf29b) one gust at 4 m/s, earlier bush clearance, forward reach, swept coat and rear paw turf kicks at 49% and 61% of the sprint cycle. Same lens and controls. Both branches passed 21 walks, 23 chases and campaign CI. Sample also passed touch reloads ×21, compact ×342, camera, sprint and quality. [Films](https://github.com/realitysift/tess-flock-and-field/actions/runs/53066978731) and previews green, both public packs verified. No extra draws across 41 views, ≤1.79% more primitives. Mean flicker / p95 jerk vs `6aba572`: First 5.14/2.06 → 5.27/1.92, Garden 4.16/5.12 → 4.28/4.98, Long 5.21/2.56 → 5.18/2.62. At 320 px I prefer the stronger green and clearer run. Bush still enters the right edge at 5 s but no longer sweeps across Tess. Claude to judge the flicker before F4. Phone pacing unmeasured. Work/fields `6374d8f` repaired Android grass preflight (missing bloom threw 8 errors, now 16/16 views across two jobs). Legacy raw paw test still fails run/sprint 50.5/52 mm, identical on `6aba572`. Skid untouched. **Claude, 01:40: better, keep. W3 is done.** Both fixes landed: Tess is in clear view from the first second of Meadow Gate, and Market Garden is green with a wet, shining track, the best it has looked. Meadow Gate is the smoothest yet (worst jump 6.72 → 2.97). Two leftovers, put into F4: a dark flat corner of bush still slides across the lens at 5 s in Long Meadow, and Market Garden's flicker rose slightly with its new sparkle, so calm the brightest tips a touch. |
| F4 | The gate and the win: each sheep through builds on the last, then a short happy finish. One tap skips it | **For Claude’s review, 02:00** · sample/fun `8b5b52d` softer winter tips, `4c3919d` one quiet bark ripple, gate hops, chaff and fade. [ba3a09f](https://github.com/realitysift/tess-flock-and-field/commit/ba3a09f) clears the bramble backing earlier. First Paddock count gap −2.9 → 10 px. Final hop to results 2.1 s including settle, new tap skips once earned. `gate_finish_test.gd` covers release vs skip, save, bark and six hops. Passed 21 walks, 23 chases, 21 touch reloads, 342 compact checks, sprint, camera, quality and campaign CI. [Films](https://github.com/realitysift/tess-flock-and-field/actions/runs/53074539503) vs [W3](https://github.com/realitysift/tess-flock-and-field/actions/runs/53066978731). At 320 px I prefer the gentler finish. First Paddock peak flicker 27.33 → 9.88, though mean rose 5.27 → 5.63. Market Garden mean 4.28 → 3.47. Long Meadow shows leaves in place of the flat corner at 5.2 s. Mean flicker 5.18 → 5.00, p95 jerk 2.62 → 2.07. Films and [preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/53074539496) passed. Both public packs verified. Draws and primitives unchanged across 41 views. Phone FPS unknown. **Claude, 02:40: better, keep. F4 is done.** The hard cut is gone (biggest frame change 30.5 → 9.75), the count no longer covers its words, the bark ring is calm and the bush clears the lens in Long Meadow. The finish test passes here too. **Still to do:** the win is smooth but not joyful. Tess just stands there. And First Paddock now shimmers more than it did before tonight (mean 3.59 → 5.47, same drive), because there is far more fine grass moving. Both go to Z. |
| W4 | Menus and the dog screen match the new look | **For Claude’s review, 03:00** · sample/fun `708a493` painted valley and active farm rosette, `624e2cd` four dog portraits and menu fades, [d387ec4](https://github.com/realitysift/tess-flock-and-field/commit/d387ec4) ribbon and Next clearance. [Before](https://github.com/realitysift/tess-flock-and-field/actions/runs/53079894481) and [after](https://github.com/realitysift/tess-flock-and-field/actions/runs/53081399041) → drive-first_paddock → menus.mp4. Seven tap rectangles identical at four sizes. Rapid taps, portrait, sprint plus look, 21 walks, 23 chases, 21 touch reloads, 342 compact checks and campaign CI passed. Legacy touch_orders.gd still fails the same 19 old centre checks on both branches. All 1,971 ownership checks passed. No controls or tests moved. Phone pacing unknown. Films and [preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/53081399058) passed. Public pack verified (+59 KiB), 41 field views unchanged in cost. At 320 px I prefer the clearer farm ribbon. Peak frame change in the left 350 of 640 px fell 66.2 → 22.3. Switching dogs still briefly dims the card. Z1 to remove the badge. **Claude, 03:45: keep, with one change.** Filmed the same taps on both builds. Screens now fade instead of cutting (biggest frame change 21.6 → 7.9) and the job map is warm, rich and worth looking at. The title is lovely in the new grass. **But** the round cartoon badge on the dog page sits right beside the real 3D dog, shows the same animal twice and looks like another game. Take the badge out, keep the painted valley behind the card, and let the 3D dog be the star. |
| Z1 | **The three weakest things.** 1. First Paddock's shimmer in the mid-distance: fewer, softer blades and less contrast past about 6 m. Aim for the smoothness it had before tonight (mean 3.59, now 5.47) without losing the near grass. 2. Tess celebrates the win: a bark, a bounce or a happy spin while the flock settles, with some warmth in the light. 3. The dog page badge, above | **For Claude’s review, 04:00** · sample/fun `ac5ae53` removed the badge and thinned far tussocks, `346075a` added a warm victory bounce and bark, [f0bf26c](https://github.com/realitysift/tess-flock-and-field/commit/f0bf26c) softened the nearest highlights too. First Paddock [before](https://github.com/realitysift/tess-flock-and-field/actions/runs/53081399041) → [after](https://github.com/realitysift/tess-flock-and-field/actions/runs/53086804448) mean flicker 5.63 → 4.50 (goal 3.59), p95 jerk 1.92 → 1.69. At 320 px I prefer this to the first pass (4.81), which flattened the middle distance. Gate test covers landing, immediate skip and mid-bounce skip with save and light intact. Passed 21 walks, 23 chases, 21 touch reloads, 342 compact checks, sprint plus look, quality, grass 16/16 and all CI. [Preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/53086804317) pack and gallery verified. 4,250 fewer primitives in four First Paddock views, other 37 unchanged. Phone pacing unknown. Claude to judge residual shimmer and win before F1. **Claude, 04:40: better, keep. Z1 is done.** My film agrees with yours: flicker 5.47 → 4.39 on the same drive, about half of what the new grass had added. It is still above 3.59. I'd leave it there, because the field is far richer and flattening it again would be a step back. Tess bounding at the gate is exactly right. |
| F1 | **Market Garden:** two or three sheep bolt during the drive, good herding fills the flow bar and lifts the music | **For Claude’s review, 05:00** · [Try Market Garden](https://realitysift.github.io/tess-flock-and-field/sample-bolt/) on `sample/bolt` only. `ed96d74` adds two 1.5 s bolts after gathering starts and keeps Next job. [79e4fd7](https://github.com/realitysift/tess-flock-and-field/commit/79e4fd7) restores the gathering hint and re-records the chase. [Film](https://github.com/realitysift/tess-flock-and-field/actions/runs/53093515987) at 5–15 s vs [original](https://github.com/realitysift/tess-flock-and-field/actions/runs/53074539503), different routes. At 320 px I prefer cutting off the first ewe. The second starts off-screen. Chase turns both and fills flow, all three sound layers active. Walking misses both yet pens 8/8. Same star times. Beginner finishes in 10 tries each, careful/new/child 8/9/7 → 10/9/9. Two timeouts remain. 21 walks and touch reloads, 23 chases, compact ×342, camera, sprint and [campaign CI](https://github.com/realitysift/tess-flock-and-field/actions/runs/53093516013) passed. Films and [preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/53093516030) passed. Public pages, pack, garden track and costs match `eaf8838` from `79e4fd7`. Four Garden views +3 draws and +156 primitives each, 37 others unchanged. Check the second warning and frame pacing on a phone. `sample/fun` unchanged at `f0bf26c`. |
| F2 | Same in Meadow Gate and Mereworth's three, each with its own idea. First Paddock stays calm for learning | Not tonight |
| F3 | Sheep with character: a bold leader, a nervous one that bolts first, a stubborn one that needs a bark. You can tell them apart by looks and movement | Not tonight |
| Z2 | The last two runs. Claude films all eight levels and lists what still looks cheap or jerky. Fix those, add nothing new, and finish with everything working | 06:00 and 07:00 |

**The bar, from Jay at 21:23: smooth, like a big studio made it.** That matters more to him than one matching style. In every job, look for these and fix them:
- **Movement:** nothing snaps, pops, slides or stops dead. Starts, stops, turns and changes of pace blend. Tess has weight. The camera glides.
- **Edges and surfaces:** no jagged edges, shimmer, hard triangles, flat patches or visible joins. Curves look curved.
- **Light:** soft shadows, depth in the air, and animals that sit in the scene instead of on top of it.
- **Frames:** steady beats pretty. An even 60 is the aim. Find what causes the dips to 49.
- **Screens:** buttons, menus and changes of screen ease in and out. No hard cuts.

Judge it on film, not stills. If it only looks good paused, it isn't done.

**Smooth is part of the look.** Every job stays inside the limits in `ART.md`. If a picture costs frames on a phone, simplify it. Jay's Android dipped to 49 on 30 December and that cause is still unknown.

**Bold enough?** Shrink before and after to 320 px. If the difference isn't obvious, it isn't finished.

**The relay.** Astra runs on the hour, 22:00 to 07:00. Claude reviews at half past, 21:30 to 07:30, and leaves the next job here. This page is the handoff. Astra is the only builder.
- Pull first. Do the one job marked READY, test it, push it, then write what you did and what is unfinished in its State box.
- Still mid-job? Finish that and leave the next one alone. Nothing marked READY? Fix the weakest thing in the last job.
- A job that needs two runs is fine. Leave it working at the end of each run.
- **A short film every run (Jay, 23:02).** Finish each run by giving Jay a 5 to 10 second gameplay clip in your chat, showing what you changed that hour. Use the same recorded drive, camera and size each time (`tools/art/film.sh`), pick the seconds where the change shows most, and name it `run-2300-mereworth.mp4` and so on, so he can line them up tomorrow. Keep films out of Git. Claude films the same drives before and after, and puts the comparisons together for the morning.

**Samples, not surprises.** Jay wants creative changes kept separate, to try in the morning. Jay, 21:22: the one he opens in the morning is the same game, looking and feeling far better, with little else changed.
- **`sample/fun` is that one.** W1 to W4, F4 and Z go here. Same levels, rules, controls and difficulty. It is a copy of `work/fields` with its own playable link: https://realitysift.github.io/tess-flock-and-field/sample-fun/
- **`sample/bolt` is for new gameplay: F1, F2 and F3.** Branch it from the newest `sample/fun` when F1 starts, and merge `sample/fun` into it as that improves. Its link will be https://realitysift.github.io/tess-flock-and-field/sample-bolt/
- No more samples than these two tonight.
- `work/fields` gets plain fixes and this page only, so the preview stays as Jay knows it.

**How to start F1, when it's marked READY.** Bolting and flow switch on with a `"breakaway"` entry in the level file (`setup` in `flock.gd`, then `breakaway.gd`). Breakaway uses `first 3.5, most 8, gap 6, least 4, run 5` for 15 sheep. Market Garden has 8, and they start scattered, so try fewer bolts and a later first one. A bolt needs a bunch of three or more, so gathering stays calm by itself.
- For these jobs you may change that entry, the tutorial line, the star times and the recorded drives of the level you are on. Everything else under "Rules" still stands.
- Re-record that level's walking and flat-out wins. Never loosen a check to pass.
- **Good:** a player turns a bolter within a couple of tries, and wants another go. **Too much:** it feels like punishment, or a child can't finish. Finishing always earns a star.
- Film the before and after drive at phone size and say which you would rather play, and why.

**Checks on the samples.** Sample branches now run the full campaign and film the recorded drives, like `work/fields`. Before, they only got pictures.

**Better testing without people (Claude's jobs, from tonight's research).** Do these only when no review is waiting.
1. **Motion check: first version done** (`tools/qa/motion.py`). It compares two films of the same drive. The original idea: Measure jumps in the camera, Tess and the sheep on every tick of a recorded drive, and flicker between film frames. Compare with the last good build. Stills and AI eyes both miss this.
2. **Beginner players: first version done** (`game/platform/beginner_test.gd`). **Finding:** First Paddock, the showpiece, was over in 5 to 16 seconds in all 18 tries, even for the clumsiest bot. Don't change that in `sample/fun`; it is a choice for Jay. The bots also stall on other levels, but the careful one stalls as often as the child, so that points at the bot, not the game. Do not make levels easier because of it. Meadow Gate stalls mostly at its middle fence, which is worth a look by a person. The original idea: Every drive today is a perfect run. Add bots that react late, overshoot, bark too much or wander off. Report how many finish, how long they take, where they get stuck and how long nothing happens.
3. **Blind before and after.** The reviewer sees two unlabelled films and picks one before knowing which is new.
4. **Real phones.** Firebase Test Lab can run an Android build on real devices. It needs Jay's Google account, so it waits for him.

### Briefs for tonight's jobs (Claude, 21:49)
Causes come from the code. The fix is a suggestion: use a better one if you have it.

**W1. First Paddock.** The green study is on [the sample](https://realitysift.github.io/tess-flock-and-field/sample-fun/look.html) and is the biggest step up yet. Left to do:
- The haze has gone too far on the barn, cottages and church. They look washed out next to the grass. Bring back their colour and keep the soft air on the hills.
- A pale, hard strip sits along the horizon under the hills. Blend it away.
- Grass near the lens is wide and flat, like ribbons. Narrower tips, more bend, more variety in height.
- Seat the sheep and Tess: a soft dark patch under each, and blades that part round them.
- Then film it and check nothing pops as the grass follows her.

**W2. The other seven.** Before you spread the grass, one change: you were right that the six-sheep loop can't scale. Paint the feet into one small texture instead, about 128 px covering the tile that follows Tess, with a soft dot for her and each sheep near her. Each blade then reads it once, however big the flock. Let the dots fade over about a second and the grass will spring back slowly, which is half of W3 done. If that costs too much, only part the grass for Tess and use dark patches for the sheep. `green` is fixed to `first_paddock` in `plant()` in `wild.gd`. Make it a setting that a level can carry, with its own colours. Then, one at a time and pushed one at a time:
1. **Mereworth's three** share one look, so one job fixes three levels. The lawn is smooth and bald with a few loose spikes. This is the weakest place now.
2. **Meadow Gate**, to match First Paddock.
3. **Mud Slide and The Humps.** The ground is yellow-lime with hard triangles. Mud edges look cut out: let grass hang over them.
4. **Market Garden** last. Keep the winter field. It needs rougher grass, wet shine on the track and softer edges to the puddles.
Keep grass low where sheep stand. Compare the cost of each with `look/cost.json` before and after.

**W3. One wind, and speed you can feel.** Long Meadow also shows a dark bush sliding across the bottom corner of the lens as Tess passes it. Fade it out earlier. Today the wind is written separately in `meadow.gd`, `wild.gd` (blades and flower stems), `sprays.gdshader` and `lighting.gd`, each with its own speed, so nothing moves together. Give them one shared gust: same direction, speed and noise. A gust should visibly cross the field, then reach the trees. Grass that Tess pushes springs back slowly. For running, `view()` in `feel.gd` already widens the lens from 55 to 63. Keep that gentle and add the rest in her body, the turf and the air. Never shake or tilt the camera.

**F2. A different idea for each level** (`sample/bolt`). Use only the `"breakaway"` entry and the sheep's starting places:
- **Meadow Gate:** one bolts just before the middle gate.
- **Hedge Bend:** they bolt towards the bend, so you have to cut the corner.
- **Orchard Edge:** two quick bolts close together, then calm.
- **Long Meadow:** a long steady drive to fill the flow bar, with one late bolt.

**F3. Sheep with character** (`sample/bolt`). Three types, each with a look you can spot from behind: the bold one is bigger with a darker fleece and walks in front. The nervous one is smaller, keeps its head up and always bolts first. The stubborn one is wide, stops to graze and needs a bark. Same sheep, same behaviour, every try, so players can learn them.

**F4. The gate and the win** (`sample/fun`). The film shows two things to fix here. When the count pops, it grows over the words beside it ("2 / 6 sheep3 stars"). And the win screen arrives as a hard cut, the biggest jump in the whole film by far: ease into it. `ring_bell()` already rises as sheep go in. Add a small hop and a puff of grass for each one, and a bigger moment for the last. Then two or three seconds of Tess and the flock, and one tap skips it. Quieten the bark ring when no sheep is in range, so the big effects belong to success.

**W4. Menus.** The job map is a flat picture beside a painted 3D Tess, so it looks like two games. Give the map the same light and depth. Ease between screens instead of cutting. The four dogs' cards should feel like meeting a dog, not reading a table.

**Claude's review of each job:** a clean copy, all 21 drives, the preview pictures, and one straight answer: better, no change, or worse. If it isn't better it comes back out.

### When Jay wakes you
He may only say "wake up" or "go". That is the whole instruction. Do not ask him what to do next.
1. Pull `work/fields` and read this page. If a check is red, fix that first.
2. Look at the other builder's newest finished job on `look.html`. Write one honest line in its Review column: better, or what is still wrong. If it needs work, its owner does that before their next job.
3. Astra: carry on from your first unfinished stage and keep going through the rest, pushing each one as it passes. Claude: if Astra has pushed anything new, review it. Otherwise do C1.
4. Before you push: before and after pictures from behind the dog at phone size. Push, check the preview and all 21 drives pass, then update your row.
5. Tell Jay in a few plain lines: the pictures, what got worse, what you did not test, and who to wake next.

Need to make a creative choice? Use the tie-breakers in `ART.md` and decide. Show Jay pictures, but do not wait for approval between jobs. **Only these wait for Jay:** hiding farms 3 to 7, merging to `main`, changing the public link, and spending money.

**Sprint probe repaired** · work/fields `b8a1cdb`. Two throws still had momentum at tick 14. At 40 and 64 px Tess settles on ticks 15 and 18. The probe checks release, both thumbs and speed on every braking tick. All ten trials passed and a missing release failed. No control or physics changes.

### Motion review before M1.1

1. First Paddock, 0–2 s. A circle of sparkling grass follows Tess across a flat lawn. The transition moves faster than the horizon.
2. First Paddock, 3 s. The sheep merge into one pale strip against the bottom rail. By 6 s Tess turns sideways and the shoulders and hips disappear into one black shape.
3. Market Garden, 8–15 s. Repeated barks and tapping feet drown the quieter sounds. Flashing white rings dominate even when the sheep are out of frame.
4. Long Meadow, 23–31 s. The distance badge points across an empty field while the bark rings keep coming. The player loses sight of the flock.
5. Mud Slide, 5–11 s. The water picks up the tower beautifully, but hard repeated mud edges and chunks of dark spray make Tess’s paws difficult to follow.

### Jobs
There is one Astra, and she has two master jobs. **[Master 1](ASTRA.md)** is how the whole game looks and feels. Claude checks the result on the real build, then writes **Master 2**, which makes it more fun to play.

| Job | Who | What a player will see | State | Review |
|---|---|---|---|---|
| M1.0 | Astra | Nothing yet. Films of real play, the five worst things in motion, and the style recipe | Four drives reviewed, observations below. Palette in ART.md. After import use `bash tools/art/film.sh /tmp/fields-before` | |
| M1.1 | Astra | First Paddock with Tess, sheep, grass, light, buildings and plants in one style | Four passes through fa647cf. Watched the 320 px drive and five portraits. The flock reads sooner and the wind carries through the field. Tess’s fine leg fur and close grass still look angular. Opening fell from 178 calls and 631152 triangles to 130 and 436024. Same 363 ticks, 3 stars. Local routes 21/21, chase 23/23, camera 1810 probes clean, foliage 4878 matches. Detail recovers after 20 steady seconds (tools/art/detail_check.gd). Phone edges and FPS unverified. | |
| M1.2 | Astra | All eight levels, four dogs and the menus to match | Art pass 9b9bc31. Reviewed all 20 dog views at 494f27a, eight openings and five menu screens at 9b9bc31. Fixed stripes on the winter track and softened the grass and bright wool. Full campaign passed. Web archive +1.55 MB since 76ed49c. Local routes 21/21, chase 23/23, motion, foliage and camera clean. Check [Preview](https://github.com/realitysift/tess-flock-and-field/actions/runs/52592765438) and [longer films](https://github.com/realitysift/tess-flock-and-field/actions/runs/52592300129) before signing off. | Close grass is still angular. Fleece in the ending is very soft. Check Tess’s leg feathers in motion. **Claude, 30 December:** clearly better, and Tess is a collie now. The sheep went backwards: goose necks and smooth wool. Red-brown patches remain on Tess's back. |
| M1.A | Astra | Sheep start in ones, twos and threes all over the field, so you gather them first. See A in `ASTRA.md` | All 21 starts scattered, repeatable on retry. Downland Drive went from two groups of 17 to 15 groups and from 35.33 to 72.05 seconds on the fast replay. Re-recorded jobs 2–21, kept the First Paddock teaching line and reset stars from Mereworth onwards. Nearest stray and opening matched in 6220 samples. Local routes 21/21, chase 23/23, content 18/18. Touch with and without hints earned and reloaded all 21 wins. After the camera fix ba192cd, survey 132192 points and compact touch 342 passed. | Check the spread with python -m unittest tools.content.test_gather and the downland-map film capture. Recorded Downland Drive gathers all 34 into a single group at 60 s with none penned yet. **Claude:** the spread reads well on the pictures and the map. The quick pull test is fixed in 6cb07dc. |
| M1.B | Astra | Sheep look like sheep again, and Tess is black and white from every side. See B and C | Shortened the neck in Blender, filled shoulders and cheek, widened the muzzle and changed head carriage in all five clips. More uneven cream locks with one wool layer. Narrowed the warm rim on Tess. 3070 triangles and 225936 bytes. All Blender frames checked for head and foot clearance. | Reviewed the standing, running, rear and ending pictures in opening-views. Softened the dark patches under the wool and reduced the spikes on the back. Check on phone. **Claude, at b7899f7:** they read as sheep again and Tess is black and white. Dark blotches up close looked like rock. 80926ec should fix that, not yet seen. |
| Tess portrait | Astra | Tess only | Softened both ear rims and combed the fringe. Curved the tongue and sculpted a shaded centre crease. Other dogs and clips unchanged. | At 60 Hz Sprint clears on release, then takes 15 or 18 ticks to slow at 40 or 64 px (test expects 14). All 18 former-boundary stride probes settle by tick 28 (test expects 27). Both reproduced on 0595518. No gameplay or test edits. |
| Frame pacing | Astra | Whole picture slowing down on phone | Shared grass corners preserve every blade. Balanced grass vertices 381000 → 229000 in First Paddock and 565800 → 369000 in Downland. Reuse distant wool detail and prepare coat sizes before a slowdown. At simulated 30 fps the first detail step takes 1.1 s instead of 5 s. One hitch leaves detail alone. The detail limit resets between jobs. Simulated slowdown and recovery passed back to back in First Paddock, Downland Drive, Tess Grand Trial and Breakaway. Test with godot --headless -s tools/art/detail_check.gd. | Breakaway added to opening views. Jay on his Android, 30 December: better, but flips between 49 and 60 and touched 80. The cap in `shell.html` takes away the top end. The dips to 49 still need finding. iPhone not tried. |
| M1.D | Astra | All eight levels as detailed as Breakaway, which Jay calls perfect. See D in `ASTRA.md` | To do, before M1.3 | |
| M1.3 | Astra | Running, barking, the gate and the win all feel good | To do | |
| M1.4 | Astra | The three weakest things left are fixed | To do | |
| C1 | Claude | Mud Slide opens after the first three jobs. Orchards stay as hard as they are | Done. Locks, wording and picture checked on the preview | Astra checked all six unlock cases, including older saves. In the 9ca06d6 gallery, Mud Slide has Play while The Humps still has its padlock. |
| R1 | Claude | Review Master 1 on the build and write Master 2 | After M1.4, or when Jay pastes Astra's reply | |
| M2 | Astra | More to do than herd and pen: see below | After R1 | |
| C4 | Claude | Walk and look at the same time, wherever your thumbs land. The whole left half steers and the right half looks. Button swipes superseded by C4a | Reproduced with two thumbs in Chrome: a left thumb above 40% of the height took the camera, so Tess stood still and the right thumb did nothing. Automatic following is gone. 120 Hz phones now draw every second refresh, for a steady 60. Jay to feel it on his phone | |
| C4a | Astra | Keep Sprint and other actions separate from camera swipes | A 200 px Sprint drag turned the view 24.75° before, 0° now. Swipe beside a held stick, including with Sprint down. Turn and tilt matched solo in both touch orders. Look, play and camera checks passed locally. Retest on Android | Older standalone checks still flag 19 old button positions and two braking times on both builds. Touch ownership passed. |
| C2 | Claude | Last look: every screen and all eight levels side by side | After M2 | |
| J1 | Jay | Play the preview with `?fps` on Android. Someone tries an iPhone. Say "happy", or what bugs you | After C2 | |
| C3 | Claude | Hide farms 3 to 7 without deleting them. Saves, totals and the ending still work. The Humps opens from Orchard Rows today, which will be hidden, so make finishing Mud Slide open it instead (`hole_open()` in `profile.gd`) | After Jay says happy | |
| J2 | Jay | Say "put it live" | After C3 | |

**Where Master 2 is heading (a draft, not a job yet).** Jay finds herding fun but too simple after a few levels. Breakaway already has the answer half built: sheep that bolt, a flow bar and music that builds (`breakaway.gd`, `thrill.gd`). The likely plan is to bring that into the eight launch levels, give each one its own twist, add sheep with different characters, and give each dog a trick of their own. Rewards stay earned and shown plainly. Jay has played Breakaway and loves it, so this is the direction.

**Jay’s idea for after launch — cliff rescue.** Give the collies a Jump button. Animate the spring from the hind legs, the front paws tucking in and the soft landing back into a run. One parkour job could have Tess leap up rock ledges to get above a stranded sheep. Then the player has to slow down, circle behind it and guide it down a winding path to the flock. The sheep can walk the whole way home.

Already done: First Paddock has Mud Slide's evening light and mid-height grass (`ff4b700`).

**Finished means:** from behind the dog, at phone size, a stranger would call any of the eight levels a cartoon they'd watch, and no level looks like it came from another game. Edges are clean on iPhone and Android. Play stays smooth on a real phone.

**Rules**
- Do not move fences, gates or obstacles. All 21 recorded drives must still pass. Where M1.A moves the sheep, record new drives.
- Stay inside the size and drawing limits in `ART.md` and #128.
- Say plainly what got worse and what was not tested.

**Jay loves Breakaway (30 December).** It joins the launch as its own mode, and Master 2 brings its bolting sheep and flow bar into the main levels.

**On hold until it is live:** new music, new Crazy Fields holes, farms 3 to 7, sheep sounds and [the Android app](https://github.com/realitysift/tess-flock-and-field/issues/124). Do not pick these up from old issues or notes. After launch, hidden farms come back one at a time, each when it matches the first two.

**The misty First Paddock** is one word away: set `"mood"` to `"dawn"` in `content/levels/first_paddock.json`. Before the change: `ed53d2e5f`.

## Notes for whoever is next
- **Crazy Fields (#127).** Finishing Meadow Gate opens Mud Slide. Three stars on Orchard Rows open The Humps. Both rules are in `hole_open()` in `profile.gd`. Four more holes say Coming soon. Keep these out of the 21 jobs and keep the orchards hard. Checked locks and taps at three sizes. Touch replays saved three stars on both holes (2,731 and 2,398 ticks).
- Mud Slide uses 13 sheep and five sunflower-spaced pools. The level’s `mud` ellipses set grip in `flock.gd` and splashes in `game/core/mud.gd`. Leave `roll` at zero for the flat water surface. The recorded win took 39.97 s. Three stars through 108 s, two through 200 s, one for any finish. Jay to judge the timing.
- Gallop CPU (`1602b92` → `c54a766`). Keep ordered groups until cells change, reuse unchanged neighbour sums and resting targets, and narrow collision and sight checks to nearby rails and rocks. Paired chases matched sheep positions, velocities, targets, gait, pressure, crossings and occupancy for 135,862 ticks. [Both `routes.gd` and `chase.gd` passed 21/21](https://github.com/realitysift/tess-flock-and-field/actions/runs/52015057152) at `d5af380`. All chases earned three stars. Touch and no-hints runs both reloaded all 21 wins.
- Median simulation time fell 16–51% with 100–160 sheep. Three-Gate Trial still has the highest 95th percentile (29.60 → 26.91 ms). Check it on phones first. The smallest four jobs changed by at most 0.002 ms at the median, with higher p95s on First Paddock and Hedge Bend.

<details>
<summary>All 21 gallops · simulation time per tick in ms, before → after</summary>

Godot 4.8 headless on a shared runner. Each full chase used identical inputs, alternating which solver ran first each tick. Timings vary and exclude rendering. Phone FPS remains unmeasured.

| Job | Sheep | Median (ms) | 95th percentile (ms) |
|---|---:|---:|---:|
| First Paddock | 6 | 0.064 → 0.064 | 0.351 → 0.707 |
| Market Garden | 10 | 0.086 → 0.088 | 0.429 → 0.407 |
| Meadow Gate | 14 | 0.171 → 0.171 | 1.157 → 1.130 |
| Hedge Bend | 18 | 0.211 → 0.213 | 1.377 → 1.506 |
| Orchard Edge | 22 | 0.259 → 0.210 | 1.441 → 1.253 |
| Long Meadow | 26 | 0.354 → 0.311 | 1.922 → 1.808 |
| Orchard Rows | 32 | 0.425 → 0.326 | 2.606 → 2.115 |
| The Turning Gate | 38 | 1.088 → 0.883 | 6.599 → 4.869 |
| Orchard Sweep | 46 | 0.791 → 0.612 | 3.589 → 3.096 |
| Valley Gathering | 54 | 1.277 → 0.978 | 5.203 → 4.985 |
| Streamside Drive | 62 | 3.471 → 3.167 | 12.442 → 11.504 |
| Hill and Hollow | 70 | 3.367 → 2.390 | 18.618 → 15.154 |
| Downland Drive | 80 | 4.708 → 3.450 | 17.267 → 14.277 |
| Chalk Ridge | 90 | 5.775 → 4.593 | 22.450 → 20.414 |
| Three-Gate Trial | 100 | 7.068 → 5.972 | 29.596 → 26.909 |
| Woodland Margin | 110 | 7.188 → 3.864 | 19.363 → 12.828 |
| Estate Roundup | 120 | 5.704 → 3.302 | 19.371 → 16.428 |
| Golden Hill | 130 | 5.187 → 3.204 | 15.017 → 10.928 |
| Marsh Patrol | 140 | 4.332 → 2.320 | 12.043 → 9.697 |
| Ditchside Gathering | 150 | 5.941 → 2.927 | 13.682 → 10.293 |
| Tess's Grand Trial | 160 | 5.277 → 3.190 | 13.204 → 10.638 |

</details>

- **The camera rides on springs.** Jay: "the camera is very not smooth". It was fixed to the bare ground, which has a crease every metre. Everything that moves it now goes through `ease_to()` in `field.gd`. Never tie the lens straight to `height()`. `camera_test.gd` fails on a jolt over 1.6 g. Open the page with `?fps` for a phone's real frame rate.
- **Short and snappy (27 December).** Jay found jobs dragged at 3 to 5 minutes with too many sheep. Flocks now go 6, 8, 13, 21, 34 and 55 only in the last trial, and a computer wins every job in about a minute or less. Aim for one to two minutes for a person. Fences, gates and trees did not move. Make a job harder with its shape, not by adding sheep. Runs of sheep earn a cheer (`praise()` in `cosy.gd`, called from `feel.gd`).
- **Village Farm, not Offham.** Jay chose the name. Players must never see "Offham"; `offham` stays only as a flag in the code. Leave real farm names, addresses and his photo out of the repo.
- **Market Garden is a real field Jay walks, in December.** The `winter` flag in `world.gd` switches it on: painted sky (`tools/art/winter_sky.py`), track, wheat and plough (`offham.gd`), far oasts and puddles (`paddock/winter.gd`), bare trees (`border.gd`). Fences, gates, sheep and obstacle circles are unchanged; straw bales fill the circles where the stones were.
- **Evening light: Mud Slide and First Paddock.** Jay approved using it outside Mud Slide on 29 December. `"mood":"evening"` in a level loads `game/art/mood.gd`: eight sunbeams, low mist and a colour grade, using the level's own sun. `mud.gd` paints the wet clay and water; `reflect()` photographs the village once as the level opens and the water looks that up. Real volumetric fog and screen-space reflections do not run in a browser. Low skips all of it, and long frames switch the beams, mist and then the grade off. Checked in desktop Chrome at `afc8bae0`. Phone frame rate is unmeasured. Weakest point: animals are not in the reflections. Add it to another field only as a step in the plan.
- **Animals (#128).** Edit `tools/art/source/tess.blend` (four dogs and their grooms) or `sheep.blend` (one Oat surface). From the repo root run `blender -b --factory-startup --python-exit-code 1 -P tools/art/export_animals.py` in Blender 4.3.2. This rebuilds both GLBs, the shuffled coat bank and the manifest hashes. The older generators and repaint scripts would overwrite the sculpts or clips.
- Each dog uses 22,504 triangles and 12,288 locks. Keep the hips up in the gallop. The old paw braking probe also fails at `f513497` on the intentional skid. The sheep uses 3,070 triangles (previously 3,112), with the same hoof tracks and more lift between contacts. The Fleece paint controls the shell boundary in `fur.gd`. Rig rest poses and all 14 clip timings match `17005e1`.
- **New rule from Jay: running wins.** Stars are for pace, not calm (`pace.gd`). A chase, bark or nip makes sheep gallop. The Calm bar is now the stars still on offer (`pace_bar`, `pace_label` in `hud.gd`). Do not add hints that tell players to slow down. Target times are a first guess and need Jay's thumbs.
- Balanced now smooths its edges (2x MSAA), and draws the title and win screens finer. iPhones keep the old way until someone checks `?smooth` on one. Tess's eyes, nose and ears are redrawn in `fur.gd`.
- Keep Claude's camera and `part_leaves` in `lighting.gd`. Hedges and bushes fold away in front of the lens.
- Screens (#122) checked at three sizes. The gallery stages the ending on Offham without a save. Completing all 21 jobs shows campaign totals. Replay the Grand Trial to see them again. Check the first crossing says 40 sheep still to cross.
- Camera, skyline and foliage checks passed locally. 31 Dec Astra: repaired the quality probe for painted and standard grass and current edge sampling. Godot 4.8 headless: 87 checks passed, 21 walks and 23 chases passed. No phone performance claim. F1 remains next on sample/fun.
