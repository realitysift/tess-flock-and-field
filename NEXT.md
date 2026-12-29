# What's next on Fields

One game, built together on `work/fields`. Read "Read this first" in `AGENTS.md` once, then work from here. Scenery work follows `ART.md`. Keep this page short: it describes now, and Git keeps the history.

**Play it:** https://realitysift.github.io/tess-flock-and-field/preview/
**See it:** https://realitysift.github.io/tess-flock-and-field/preview/look.html

## The plan (Jay, evening of 29 December). This replaces every earlier plan.

**Goal:** the smaller Fields, live, looking like **a very realistic cartoon**: true-to-life shapes, drawn like a high-end animated show, still fully 3D. The gameplay is done. What is left is graphics and sharpness. See "The drawn look" in `ART.md`.

**The smaller Fields** is Village Farm (3 jobs), Mereworth Meadows (3 jobs), The Humps and Mud Slide. No new features, modes or levels until it is live.

### When Jay wakes you
He may only say "wake up" or "go". That is the whole instruction. Do not ask him what to do next.
1. Pull `work/fields` and read this page. If a check is red, fix that first.
2. Look at the other builder's newest finished job on `look.html`. Write one honest line in its Review column: better, or what is still wrong. If it needs work, its owner does that before their next job.
3. Do **your next unfinished job, one per wake**. Short jobs have come out well here and long runs have drifted. If it waits on something, take your next one that doesn't.
4. Before you push: before and after pictures from behind the dog at phone size. Push, check the preview and all 21 drives pass, then update your row.
5. Tell Jay in a few plain lines: the pictures, what got worse, what you did not test, and who to wake next.

Need to make a creative choice? Use the tie-breakers in `ART.md` and decide. Show Jay pictures, but do not wait for approval between jobs. **Only these wait for Jay:** hiding farms 3 to 7, merging to `main`, changing the public link, and spending money.

### Jobs
Claude and Astra can work at the same time, because their files do not overlap. Astra has Blender and image tools, so the animals and painted art are hers. Claude has the engine, light and ground.

| Job | Who | What a player will see | Files | State | Review |
|---|---|---|---|---|---|
| A1 | Astra | **The style recipe.** Paint over `farm-1-a-start` and `dog-tess-2-side` from `look.html` until they look like a frame from the finished cartoon. Turn that into exact values in "The drawn look": tones, shadow colours, line width. Show Jay the paintings in chat; keep them out of this repo | `ART.md` | To do | |
| A2 | Astra | **Tess looks like a collie, not a wolf.** Shorter, softer muzzle with a clear step up to the forehead, mouth properly shut at rest, kinder eyes. Still the slight one, same markings | `tess.blend`, `tess.glb`, `dogs.bank` | To do | |
| A3 | Astra | **Clean drawn coats.** No speckled edges on fur or wool from behind at play distance. Drawn tones and a fine line on all four dogs and the sheep | `fur.gd`, `ewe_coats.gd` | To do | |
| A4 | Astra | **Sheep, not loaves.** A visible neck, a face you can read, rounder body, wool in clear clumps | `sheep.blend`, `sheep.glb` | To do | |
| A5 | Astra | **Moss, Bracken and Fern** brought up to the new Tess, each with their own face | same as A2 | To do | |
| A6 | Astra | **Painted plants and surfaces.** Foxgloves are folded paper up close. Redraw flowers, leaves, bark, stone and tiles in the drawn look | `sprays.webp`, `surfaces.webp`, `wildflowers.gd` | To do | |
| C1 | Claude | **A sharp picture.** iPhones get no edge smoothing at all today, and a phone that struggles drops to about 700 lines for the rest of the session. Fix both without losing smoothness | `field.gd` (`apply_view_quality`), `feel.gd` (`guard`) | To do | |
| C2 | Claude | **Drawn light on the world.** Ground, grass, trees, fences and buildings share the same few tones as the animals. First Paddock first | `lighting.gd`, `meadow.gd`, `world.gd`, `mood.gd`, `paddock/` | To do. Start from the values in `ART.md` if A1 is not in | |
| C3 | Claude | **Market Garden** stops looking like a different game: real grass at Tess's feet, richer earth, softer far edge | `offham.gd`, `paddock/winter.gd` | To do | |
| C4 | Claude | **Meadow Gate and Mereworth** lose the blue-green cast and get warm light and proper depth | level `mood`, `lighting.gd`, `paddock/` | To do | |
| C5 | Claude | **Mud Slide opens after the first three jobs.** Orchards stay as hard as they are | `field.gd`, `hud.gd` | To do | |
| C6 | Claude | **Last look.** Every screen and all eight levels side by side. Fix whatever still doesn't belong | any, once Astra is done | After A6 and C5 | |
| J1 | Jay | Play the preview with `?fps` on Android. Someone tries an iPhone. Say "happy", or what bugs you | – | After C6 | |
| C7 | Claude | Hide farms 3 to 7 without deleting them. Saves, totals and the ending still work. The Humps opens from Orchard Rows today, which will be hidden, so make finishing Mud Slide open it instead | `field.gd`, `hud.gd` | After Jay says happy | |
| J2 | Jay | Say "put it live" | – | After C7 | |

Already done: First Paddock has Mud Slide's evening light and mid-height grass (`ff4b700`).

**Finished means:** from behind the dog, at phone size, a stranger would call any of the eight levels a cartoon they'd watch, and no level looks like it came from another game. Edges are clean on iPhone and Android. Play stays smooth on a real phone.

**Rules**
- Do not move fences, gates or obstacles. All 21 recorded drives must still pass.
- Stay inside the size and drawing limits in `ART.md` and #128.
- Say plainly what got worse and what was not tested.

**On hold until it is live:** Breakaway (`content/trials/`, preview only), new music, new Crazy Fields holes, farms 3 to 7, sheep sounds and [the Android app](https://github.com/realitysift/tess-flock-and-field/issues/124). Do not pick these up from old issues or notes. After launch, hidden farms come back one at a time, each when it matches the first two.

**The misty First Paddock** is one word away: set `"mood"` to `"dawn"` in `content/levels/first_paddock.json`. Before the change: `ed53d2e5f`.

## Notes for whoever is next
- **Crazy Fields (#127).** Three stars on Orchard Rows open the painted map (`db20b56`). Finish The Humps to open Mud Slide. Four more holes say Coming soon. Keep these out of the 21 jobs and keep the orchards hard. Checked locks and taps at three sizes. Touch replays saved three stars on both holes (2,731 and 2,398 ticks).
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
- **New since both of you last pushed:** Claude changed the camera and `part_leaves` in `lighting.gd`. Hedges and bushes now fold away in front of the lens. Pull before you start, and keep both.
- Screens (#122) checked at three sizes. The gallery stages the ending on Offham without a save. Completing all 21 jobs shows campaign totals. Replay the Grand Trial to see them again. Check the first crossing says 40 sheep still to cross.
- #126 Six walks and six gallops passed. All 4,048 fixed transforms matched. Peak 1280 × 592 views across each trio, triangles / draws, vs 120977e. Offham 865,616 / 222 → 750,186 / 222. Mereworth 1,043,926 / 238 → 741,280 / 212. 1,810 camera probes passed at 492fef3. The skyline test assumes flat ground. Local copy using ground_height passed these six. Phone FPS unmeasured. Layouts and oasts in game/art/paddock.
- Camera, skyline and foliage checks passed locally. The stock quality test already fails four edge checks on `9220da6`. It expects no MSAA on Balanced and 2x on High. The game uses 2x and 4x on desktop.
