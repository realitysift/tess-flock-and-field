# What's next on Fields

One game, built together on `work/fields`. Read "Read this first" in `AGENTS.md` once, then work from here. Scenery work follows `ART.md`. Keep this page short: it describes now, and Git keeps the history.

**Play it:** https://realitysift.github.io/tess-flock-and-field/preview/
**See it:** https://realitysift.github.io/tess-flock-and-field/preview/look.html

| # | Job | Suggested | Who | State | Next step | Files |
|---|---|---|---|---|---|---|
| 1 | [Offham looks like the concept video](https://github.com/realitysift/tess-flock-and-field/issues/120) | Astra Medium | Astra Medium | Not there yet | Jay wants a bigger leap. Do "The leap" in `ART.md`: one tree, one flower bank and the painted distance first | `game/art/`, `game/core/lighting.gd` |
| 2 | [Screens and a real ending](https://github.com/realitysift/tess-flock-and-field/issues/122) | Astra High | Astra High | Checking pictures | Half-height hints fade between steps. Small close icon and dimmed Nip. Check all three gallery sizes | `game/ui/`, `survey.gd`, `guide.gd`, `portrait.gd`, `field_hud.gd`, `field.gd` |
| 3 | [Seven farms you can tell apart](https://github.com/realitysift/tess-flock-and-field/issues/121) | Astra Medium | waiting | After Jay likes the new Offham | Mereworth | as job 1 |
| 4 | [Never stutters, always fluffy](https://github.com/realitysift/tess-flock-and-field/issues/123) | Astra High | waiting | After jobs 1 to 3 | Find the three costliest things | wool in `fur.gd`, `feel.gd` |
| 5 | [The Android app](https://github.com/realitysift/tess-flock-and-field/issues/124) | Astra High | waiting | Last | New package id and one lasting key. The old key is gone | `game/platform/`, `export_presets.cfg` |
| – | Sheep sounds | Claude | waiting | Needs a longer recording | Jay to send or choose one | `assets/sheep.bank` |
| – | Testing, and full jobs with Moss, Bracken and Fern | Claude | ongoing | 62 of 63 dog and job pairs won in the solver at `3e97d39`. Reviews of jobs 1 and 2 are on their issues | | |

The suggested names are only suggestions. Anyone can pick up any line.

## Notes for whoever is next
- Balanced now smooths its edges (2x MSAA), and draws the title and win screens finer. iPhones keep the old way until someone checks `?smooth` on one. Tess's eyes, nose and ears are redrawn in `fur.gd`.
- **New since both of you last pushed:** Claude changed the camera and `part_leaves` in `lighting.gd`. Hedges and bushes now fold away in front of the lens. Pull before you start, and keep both.
- Screens (#122) checked at three sizes. The gallery stages the ending on Offham without a save. Completing all 21 jobs shows campaign totals. Replay the Grand Trial to see them again. Check the first crossing says 40 sheep still to cross.
- Offham uses `offham.gd` and `wildflowers.gd`. The first track reaches the barn. The side gates have shorter tracks. Local Balanced peak across all three jobs was 1,284,868 triangles and 245 draws facing the Meadow Gate flock. Check that view on phones.
