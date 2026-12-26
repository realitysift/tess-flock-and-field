# What's next on Fields

One game, built together on `work/fields`. Read "Read this first" in `AGENTS.md` once, then work from here. Scenery work follows `ART.md`. Keep this page short: it describes now, and Git keeps the history.

**Play it:** https://realitysift.github.io/tess-flock-and-field/preview/
**See it:** https://realitysift.github.io/tess-flock-and-field/preview/look.html

| # | Job | Suggested | Who | State | Next step | Files |
|---|---|---|---|---|---|---|
| 1 | [Offham looks like the concept video](https://github.com/realitysift/tess-flock-and-field/issues/120) | Astra Medium | Astra Medium | Five First Paddock steps pushed for review | Check the east rail and barn on a phone with Jay. Other farms on hold. | `game/art/`, `game/core/lighting.gd` |
| 2 | [Screens and a real ending](https://github.com/realitysift/tess-flock-and-field/issues/122) | Astra High | Astra High | Done | Half-height hints fade between steps. Close icon and dimmed Nip checked on wide phone, small phone and tablet pictures at `9220da6`. All 21 jobs passed. | `game/ui/`, `survey.gd`, `guide.gd`, `portrait.gd`, `field_hud.gd`, `field.gd` |
| 3 | [Seven farms you can tell apart](https://github.com/realitysift/tess-flock-and-field/issues/121) | Astra Medium | waiting | After Jay likes the new Offham | Mereworth | as job 1 |
| 4 | [Never stutters, always fluffy](https://github.com/realitysift/tess-flock-and-field/issues/123) | Astra High | Astra High | Checking gallery | Closer dogs and painted backgrounds on title, picker, job trail, results and ending. Check 3 sizes | `game/sim/flock.gd`, `game/core/`, `game/ui/` |
| 5 | [The Android app](https://github.com/realitysift/tess-flock-and-field/issues/124) | Astra High | waiting | Last | New package id and one lasting key. The old key is gone | `game/platform/`, `export_presets.cfg` |
| – | Sheep sounds | Claude | waiting | Needs a longer recording | Jay to send or choose one | `assets/sheep.bank` |
| – | Testing, and full jobs with Moss, Bracken and Fern | Claude | ongoing | 62 of 63 dog and job pairs won in the solver at `3e97d39`. Reviews of jobs 1 and 2 are on their issues | | |

The suggested names are only suggestions. Anyone can pick up any line.

## Notes for whoever is next
- Gallop CPU (`1602b92` → `c54a766`). Keep ordered groups until cells change, reuse unchanged neighbour sums and resting targets, and narrow collision and sight checks to nearby rails and rocks. Both `routes.gd` and `chase.gd` passed 21/21 at `4ef0419`. Paired chases matched sheep positions, velocities, targets, gait, pressure, crossings and occupancy for 135,862 ticks.
- Godot 4.8 headless, alternating old/new per tick for each full chase. Median simulation ms by sheep count, 100 **7.07→5.97**, 110 **7.19→3.86**, 120 **5.70→3.30**, 130 **5.19→3.20**, 140 **4.33→2.32**, 150 **5.94→2.93**, 160 **5.28→3.19**. Medians fell 9–29% at 22–90 and changed by ≤0.002 ms at 6–18. Shared runner timings vary. Check Three Gate Trial first on phones (p95 29.60→26.91 ms), then Grand Trial (13.20→10.64). No GPU or phone FPS claim.
- Gallop profiling against `1602b92` (Godot 4.8 headless). Reuse ordered groups until a cell crossing, reuse steering only for unchanged neighbours, and narrow rail and rock checks to local candidates. First 400 Grand Trial ticks, median simulation time 12.52 → 8.01 ms on a busy runner. Full runs in progress. No phone FPS measurement.
- **All four dogs are rebuilt.** `tools/art/collie.py` (shape, coat) and `tools/art/dogs.py` (each dog's build and markings) write `assets/dogs.bank`: run `python3 tools/art/dogs.py assets/dogs.bank`. `fur.gd` draws it as a skin plus hair locks that face the lens. `tess.glb` now only gives bones and clips, and its own body and `repaint_tess.py` are no longer used. Coat colours are stored as they appear on screen. Pictures: "The dogs" in the tour. Judge heads side by side with a real border collie, never on their own.
- **New rule from Jay: running wins.** Stars are for pace, not calm (`pace.gd`). A chase, bark or nip makes sheep gallop. The Calm bar is now the stars still on offer (`pace_bar`, `pace_label` in `hud.gd`). Do not add hints that tell players to slow down. Target times are a first guess and need Jay's thumbs.
- Balanced now smooths its edges (2x MSAA), and draws the title and win screens finer. iPhones keep the old way until someone checks `?smooth` on one. Tess's eyes, nose and ears are redrawn in `fur.gd`.
- **New since both of you last pushed:** Claude changed the camera and `part_leaves` in `lighting.gd`. Hedges and bushes now fold away in front of the lens. Pull before you start, and keep both.
- Screens (#122) checked at three sizes. The gallery stages the ending on Offham without a save. Completing all 21 jobs shows campaign totals. Replay the Grand Trial to see them again. Check the first crossing says 40 sheep still to cross.
- First Paddock only. Village, grass, trees, hedges, rails and soft ground shade in game/art/paddock. All 389 fence pieces and the gate matched their original transforms. Walking, chase, camera and foliage checks passed. Peak observed in 1280 x 640 captures was 177 draws and 600,351 triangles. Device frame rates still need testing.
- Camera, skyline and foliage checks passed locally. The stock quality test already fails four edge checks on `9220da6`. It expects no MSAA on Balanced and 2x on High. The game uses 2x and 4x on desktop.
