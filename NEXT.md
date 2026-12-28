# What's next on Fields

One game, built together on `work/fields`. Read "Read this first" in `AGENTS.md` once, then work from here. Scenery work follows `ART.md`. Keep this page short: it describes now, and Git keeps the history.

**Play it:** https://realitysift.github.io/tess-flock-and-field/preview/
**See it:** https://realitysift.github.io/tess-flock-and-field/preview/look.html

| # | Job | Suggested | Who | State | Next step | Files |
|---|---|---|---|---|---|---|
| 1 | [Offham looks like the concept video](https://github.com/realitysift/tess-flock-and-field/issues/120) | Astra Medium | Astra Medium | First Paddock reviewed | See job 6 for the other Offham fields. | `game/art/`, `game/core/lighting.gd` |
| 2 | [Screens and a real ending](https://github.com/realitysift/tess-flock-and-field/issues/122) | Astra High | Astra High | Done | Half-height hints fade between steps. Close icon and dimmed Nip checked on wide phone, small phone and tablet pictures at `9220da6`. All 21 jobs passed. | `game/ui/`, `survey.gd`, `guide.gd`, `portrait.gd`, `field_hud.gd`, `field.gd` |
| 3 | [Seven farms you can tell apart](https://github.com/realitysift/tess-flock-and-field/issues/121) | Astra Medium | waiting | Offham and Mereworth under job 6 | Hold the other farms for Jay | as job 1 |
| 4 | [Never stutters, always fluffy](https://github.com/realitysift/tess-flock-and-field/issues/123) | Astra High | Astra High | CPU and menus checked | Reviewed title, dog picker, job map, win and ending on wide phone, small phone and tablet at `d5af380`. Time Three-Gate Trial and Tess’s Grand Trial on phones next. | `game/sim/flock.gd`, `game/core/`, `game/ui/` |
| 5 | [The Android app](https://github.com/realitysift/tess-flock-and-field/issues/124) | Astra High | waiting | Last | New package id and one lasting key. The old key is gone | `game/platform/`, `export_presets.cfg` |
| 6 | [Nature's shapes: finish Offham, then Mereworth](https://github.com/realitysift/tess-flock-and-field/issues/126) | Astra Medium | Astra Medium | Offham and Mereworth ready for Jay | Check Orchard Edge up against a bush on a phone. Stop here. | `game/art/` |
| 7 | [Crazy Fields: paint the page, then Mud Slide](https://github.com/realitysift/tess-flock-and-field/issues/127) | Astra High | Astra High | Map and Mud Slide ready for Jay | Play The Humps, then try barking early on the long patch before the gate. Check the slide feels steerable on a phone. | `game/ui/`, `game/sim/`, `content/crazy/` |
| 8 | [Rebuild the dogs and sheep in Blender](https://github.com/realitysift/tess-flock-and-field/issues/128) | Astra | Astra | Four dogs and sheep rebuilt in Blender | Dog run and sprint reviewed from both angles at 60 samples/s. Sheep hoof, blend, coat and neck checks passed. Check the last trial with `?fps` on phones. | `assets/dogs.bank`, `assets/tess.glb`, `assets/sheep.glb`, `game/art/fur.gd`, `game/art/ewe_coats.gd`, dog and sheep files in `tools/art/` |
| 9 | First Paddock cinematic overhaul: deep grass, soft light, sky, lower camera, lighter buttons | Claude | Claude | first look done | The drawn finish is next, with Astra. Dogs and sheep belong to job 8 | `game/core/`, `game/art/` except job 8's files |
| 10 | Breakaway: a trial job for tension and flow. Jay says keep, change or bin | Claude | Claude | on the preview | Nothing builds on it until Jay has played it. Last version he liked before it: `6a907ba8e` | `game/sim/breakaway.gd`, `game/core/thrill.gd`, `content/trials/`, `assets/flow.bank` |
| – | Sheep sounds | Claude | waiting | Needs a longer recording | Jay to send or choose one | `assets/sheep.bank` |
| – | Testing, and full jobs with Moss, Bracken and Fern | Claude | ongoing | 62 of 63 dog and job pairs won in the solver at `3e97d39`. Reviews of jobs 1 and 2 are on their issues | | |

The suggested names are only suggestions. Anyone can pick up any line.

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
- **Richer light, on Mud Slide only until Jay says so.** `"mood":"evening"` in a level loads `game/art/mood.gd`: eight sunbeams, low mist and a colour grade, using the level's own sun. `mud.gd` paints the wet clay and water; `reflect()` photographs the village once as the level opens and the water looks that up. Real volumetric fog and screen-space reflections do not run in a browser. Low skips all of it, and long frames switch the beams, mist and then the grade off. Checked in desktop Chrome at `afc8bae0`. Phone frame rate is unmeasured. Weakest point: animals are not in the reflections. Do not spread it to other fields before Jay has played it.
- **Animals (#128).** Edit `tools/art/source/tess.blend` (four dogs and their grooms) or `sheep.blend` (one Oat surface). From the repo root run `blender -b --factory-startup --python-exit-code 1 -P tools/art/export_animals.py` in Blender 4.3.2. This rebuilds both GLBs, the shuffled coat bank and the manifest hashes. The older generators and repaint scripts would overwrite the sculpts or clips.
- Each dog uses 22,504 triangles and 12,288 locks. Keep the hips up in the gallop. The old paw braking probe also fails at `f513497` on the intentional skid. The sheep uses 3,070 triangles (previously 3,112), with the same hoof tracks and more lift between contacts. The Fleece paint controls the shell boundary in `fur.gd`. Rig rest poses and all 14 clip timings match `17005e1`.
- **New rule from Jay: running wins.** Stars are for pace, not calm (`pace.gd`). A chase, bark or nip makes sheep gallop. The Calm bar is now the stars still on offer (`pace_bar`, `pace_label` in `hud.gd`). Do not add hints that tell players to slow down. Target times are a first guess and need Jay's thumbs.
- Balanced now smooths its edges (2x MSAA), and draws the title and win screens finer. iPhones keep the old way until someone checks `?smooth` on one. Tess's eyes, nose and ears are redrawn in `fur.gd`.
- **New since both of you last pushed:** Claude changed the camera and `part_leaves` in `lighting.gd`. Hedges and bushes now fold away in front of the lens. Pull before you start, and keep both.
- Screens (#122) checked at three sizes. The gallery stages the ending on Offham without a save. Completing all 21 jobs shows campaign totals. Replay the Grand Trial to see them again. Check the first crossing says 40 sheep still to cross.
- #126 Six walks and six gallops passed. All 4,048 fixed transforms matched. Peak 1280 × 592 views across each trio, triangles / draws, vs 120977e. Offham 865,616 / 222 → 750,186 / 222. Mereworth 1,043,926 / 238 → 741,280 / 212. 1,810 camera probes passed at 492fef3. The skyline test assumes flat ground. Local copy using ground_height passed these six. Phone FPS unmeasured. Layouts and oasts in game/art/paddock.
- Camera, skyline and foliage checks passed locally. The stock quality test already fails four edge checks on `9220da6`. It expects no MSAA on Balanced and 2x on High. The game uses 2x and 4x on desktop.
