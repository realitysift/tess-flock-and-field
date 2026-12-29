# Astra's jobs: finish how Fields looks

Hello Astra. Your Blender dogs and sheep were a big step up, and Jay wants you to take the look of the game the rest of the way. There is one of you now, so every graphics job here is yours. Claude does the level unlocks and launch work, and reviews your pictures.

**Goal:** a very realistic cartoon. Real shapes, drawn surfaces, fully 3D, smooth on a phone. Read "The drawn look" and its tie-breakers in `ART.md`.

## Each time Jay wakes you
1. Pull `work/fields`. If a check is red, fix that first. Read Claude's Review notes in `NEXT.md` and deal with those next.
2. Do the first unfinished job below. Finish it and push it on its own. If both checks are green and you have room, do one more. Then stop.
3. Compare before and after from behind the dog at phone size. If it is not clearly better, keep working or put it back. Say so either way.
4. Update your row in `NEXT.md`. Tell Jay in a few plain lines what changed, with the pictures, what got worse and what you didn't test.

Make the art decisions yourself. Jay does not want to be asked. The causes below come from reading the code and pictures; the fixes are the best starting point, not orders. If you find a better one, use it and say why.

**Leave alone:** `game/sim/`, levels, fences, gates, obstacles, dog speeds, recorded drives, `main` and the live site. Keep bone names, clip names, clip timings and the size limits in #128. This repo is public: no photos of Tess, no copied designs, no downloaded models.

---

## 1. The style recipe
**Wrong:** the parts are each decent but come from different styles. Soft painted hills, near-photo grass, realistic fur, flat fences.
**Fix:** paint over `farm-1-a-start` and `dog-tess-2-side` from `look.html` until they look like frames from the finished cartoon. Turn them into numbers and replace the starting values in "The drawn look": light, shade and highlight for grass, wood, stone, wool, black fur and white fur; how soft the step is; line colour and width. Show Jay the two paintings in chat. Keep them out of the repo.
**Done when:** someone could build every job below from the numbers alone.

## 2. A sharp picture
**Wrong:** edges crawl and the picture goes soft.
**Why:** `apply_view_quality()` in `field.gd` turns edge smoothing off on every iPhone. Balanced draws at about 900 lines. `guard()` in `feel.gd` steps detail down when play is slow, then multiplies the resolution by .78 (about 700 lines), and never steps back up.
**Fix:**
- iPhone: MSAA is off because of godotengine/godot#126426. Check whether Godot 4.8's Compatibility renderer offers a screen-space option such as FXAA here. If not, draw slightly above screen size when frames allow. Keep `?smooth` for testing. Do not simply switch MSAA on: nobody has checked it on a real iPhone.
- Let `guard()` recover. After about 20 seconds of comfortable frames, go back up one step. If it drops again, stay down, so it never see-saws.
- Drop grass and fur before sharpness, as it does now.
**Done when:** fence rails and Tess's outline are clean in the phone-size pictures, and a slow patch no longer blurs the rest of the session.

## 3. Clean, drawn coats
**Wrong:** fur and wool look speckled from behind, which is the view players have all game.
**Why, dogs:** in `LOCKS` in `fur.gd`, distant hairs are held at only `pixel*.42` either side. That is under one pixel, so they flicker wherever edges are not smoothed. Each hair also has its own light and dark.
**Why, sheep:** `WOOL` cuts pinholes with `discard` using very fine noise (`rest*85`). At play distance each hole is smaller than a pixel.
**Fix:**
- Dogs: in the field, use fewer, wider locks, at least a full pixel across, and fade their light and dark into one flat tone sooner. Keep every hair for the menus.
- Sheep: make the wool pattern several times larger so it reads as clumps, and fade the cut-outs to solid with distance.
- Shade both in the tones from job 1. Black fur needs a visible blue-brown shade tone so Tess's body has form instead of one black shape.
- Add the fine dark line. For fur, darkening the outer edge inside the shader is likely cheaper than a second outline mesh. It should be gone by about 25 m.
**Done when:** `dog-tess-5-behind` has a clean outline and no dots.

## 4. Tess looks like a collie
**Wrong:** she reads as a wolf. Long flat muzzle, almost no step to the forehead, mouth open at rest, hard stare, a long tube of a neck, and legs like smooth white pegs.
**Why:** the idle movement keeps the jaw at its resting position, so the open mouth is in the sculpt, not the animation.
**Fix in `tess.blend`:**
- Shorten the muzzle by roughly a fifth, taper it, and add a clear step at the eyes. Round the skull. Make the nose smaller.
- Close the lips in the resting sculpt, with a soft line that turns up slightly at the corner. Then recheck bark, nip, run and sprint, because they open from that position.
- Almond eyes with a lid and a little brow. Attentive, not angry.
- Shorten the look of the neck by carrying the ruff into the shoulders. Show elbow, hock and toes, with some feathering down the front legs.
- Keep her slight, with the same markings on the same sides, and one ear up and one folded. She is the runt, so finer than the others, but still plainly a collie.
**Done when:** a stranger shown `dog-tess-1-face` and `dog-tess-2-side` says "border collie" straight away.

## 5. Sheep, not loaves
**Wrong:** one long block of wool with a head stuck low on the front and thin legs underneath.
**Fix in `sheep.blend`:** a visible neck that lifts the head clear of the body, a rounder barrel with a slight dip behind the shoulders, a readable face with eyes and sideways ears, a woolly top-knot, and sturdier legs. Break the outline into 8 to 12 big clumps. Keep the body the same width, so they still fit the gates, and stay under 3,200 triangles.
**Done when:** you can tell which way each sheep faces from 30 metres on a phone.

## 6. Moss, Bracken and Fern
**Wrong:** they share Tess's old long muzzle and parted mouth. Bracken is one flat orange-red.
**Fix:** carry job 4 across, then give each its own head, ears and build. They are full-grown, healthy collies, so broader than Tess. Give Bracken a natural red-brown with darker and lighter areas.
**Done when:** you could tell all four apart from their outlines.

## 7. The world in the same drawn light
**Wrong:** the grass is a circle of near-photo blades round the dog, then a smooth painted lawn. You can see where it stops.
**Why:** `meadow.gd` fades blades out between about 3 and 10 m in First Paddock. The ground beyond is a separate colour in `pasture()` in `offham.gd`.
**Fix:** wider, simpler blades gathered in clumps, using the job 1 tones. Paint the same clump shapes and colours into the ground so the change disappears. Do not add thousands more blades. Then put the same tones on trees, hedges, fences and buildings, with the fine line on gates and near buildings only. First Paddock first, then check Mud Slide and The Humps.
**Done when:** you cannot find the edge of the grass in `farm-1-a-start`, and the sheep are still easy to see.

## 8. Market Garden belongs in the same game
**Wrong:** thin grass, large plain areas of green and brown, a hard orange strip of trees on the horizon, and cold flat light beside First Paddock's evening.
**Fix:** use the new grass here. Give the plough real furrows of light and shade, and ragged edges between grass, track and soil. Soften and haze the far trees. Warm the `winter` light in `golden_hour()` in `lighting.gd`. It is still the real December field Jay walks, so keep the track, puddles, bales and oasts, and stay in winter.
**Done when:** it and First Paddock look like the same evening in two different fields.

## 9. Mereworth loses the blue-green tint
**Wrong:** all three jobs look seen through green glass.
**Why:** the tint is in five places. The `mere` colours in `pasture()` (`2d6454` to `8ebd80`), the grass root in `meadow.gd` (`39694d`), and the blue ambient (`d4e5ff`), blue-green haze (`cbe4e4`) and near-white sun in the `mere` part of `golden_hour()`.
**Fix:** move the greens towards yellow, the haze towards pale gold and the sun warmer. Keep it a bright late morning with blue sky, so it still feels different from Village Farm. Make shadows deeper so the land has shape.
**Done when:** `farm-2-a-start` beside `farm-1-a-start` looks like the same artist on another day.

## 10. Plants and painted surfaces
**Wrong:** foxgloves are folded paper cones up close. Bark, stone and tiles do not match the new look.
**Fix:** redraw `sprays.webp` and `surfaces.webp` with your image tool in the job 1 style. Same layout, so nothing has to move. Give foxgloves proper drooping bells. Under 500 KB each.
**Done when:** the plants beside Tess in `dog-tess-1-face` look drawn by the same hand as she is.

---

**All finished?** Look at every picture on `look.html` in one go, fix the weakest one, then tell Jay to wake Claude for the last look.

## Scenery handover

**Start with the job table in [NEXT.md](NEXT.md#jobs).** The six painted fields from [#126](https://github.com/realitysift/tess-flock-and-field/issues/126) are already in `work/fields`. All their game art is tracked here. Keep working from the latest branch. The original [blossom, flowers and hills](https://github.com/realitysift/tess-flock-and-field/commit/ff1186725e8a63ef3251452379ca2a09923b9223), [Village Farm](https://github.com/realitysift/tess-flock-and-field/commit/0d6e92d3a22ba2ca51c61643dedc263f17ad74ed) and [Mereworth Meadows](https://github.com/realitysift/tess-flock-and-field/commit/3c47e361c1d20f93d7401d09a79cfeabad752e3e) commits are useful for comparisons. They predate the winter field, evening light and newer animals.

**What Jay liked.** Keep the blossom tree's open outline, foxglove bank and layers of hazy hills. Repeated square stones, solid crowns, loose square petals and abrupt patches of bare lawn were what made the rest feel blocky. Judge the big shapes from behind Tess before adding texture. Use First Paddock's evening light and mid-height grass (`ff4b700`) for A1. Keep private references and paintovers out of Git.

### Where the picture comes from

[world.gd](game/art/world.gd) selects the six fields with `painted`. The internal `offham` flag means Village Farm. [field.gd](game/core/field.gd) builds the world through [lighting.gd](game/core/lighting.gd) and then calls `golden_hour()`. Check the final light there. Files below are in [game/art](game/art/) and its [paddock folder](game/art/paddock/).

| Work | Files and details worth keeping |
|---|---|
| Opening view | `paddock/layout.gd` places landmarks relative to the dog's start and leaves a sightline to the field. `nature.gd` provides golden divisions, sunflower spacing and repeatable variation. Keep gaps between the tree, doorway and distant roofs. |
| A7 ground | Compare `meadow.gd` blades against `offham.gd` → `pasture()`, `world.gd` → `_pasture()` and `paddock/grazing.webp`. `wildflowers.gd` supplies small flowers. Check the join while moving and on Low. `world._put()` adds `ground_height()` once. Sample it yourself for new unbatched roots on slopes. |
| A7 buildings and rails | In `paddock/`, `village.gd`, `cells.gd` and `walls.gdshader` give ragstone, limewash, recessed windows and dipping roofs. Keep the grain and sag in `rails.gd` and `rails.gdshader` local to each span. Leave every post, gate, pen and obstacle in place. `shade.gd` paints contact shade through the ground's UV2 even on Low. |
| A8 winter | `market_garden` takes the `winter` path. Trace the field edges in `offham.gd`, trees in `paddock/border.gd`, puddles and oasts in `paddock/winter.gd`. The skyline uses [winter_sky.py](tools/art/winter_sky.py), `winter.webp` and `winter.gdshader`. The normal painted hills use `downs.webp` and `downs.gdshader`. |
| A9 morning | Check all three `mere` fields. Preserve the hop rows in `paddock/border.gd` and the paired white cowls in `paddock/oast.gd`. Watch for pale sheep disappearing against sunlit pasture and a hard band across the hills. |
| A10 texture sheets | `sprays.webp` has blossom and leaf above flowers and ivy. Copy the exact rectangles at the top of `paddock/border.gd` as the split is off-centre. `surfaces.webp` has stone and bark above tiles and boards. Keep the transparent cutouts, mipmaps and matching `.import` files. |

**Camera trap.** In `sprays.gdshader`, UV2 holds each stem's ground coordinates and vertex alpha controls how far the tip bends. Preserve both when rebuilding leaf cards. The cards and solid hedge underneath must part together via `part_leaves()`. Check that Tess remains visible and the flowers beyond her stay upright.

### How to check all six

The [preview gallery](https://realitysift.github.io/tess-flock-and-field/preview/look.html) shows First Paddock and Long Meadow as `farm-1` and `farm-2`, Market Garden in `farm-1-e` through `farm-1-h`, and Orchard Edge in `close-1` through `close-4`. For matching start, gate, reverse and map views across all six, run this from the root with Godot 4.8 and a display. It uses a temporary copy of [farm_tour.gd](tools/art/farm_tour.gd) so the shared gallery order stays intact. The [preview workflow](.github/workflows/preview.yml) shows how to run with Xvfb.

```sh
godot --headless --import
export FIELDS_CAPTURE="$(mktemp -d)"
echo "$FIELDS_CAPTURE"
sed 's/^const FARMS:=.*/const FARMS:=["first_paddock","market_garden","meadow_gate","long_meadow","hedge_bend","orchard_edge"]/' tools/art/farm_tour.gd > "$FIELDS_CAPTURE/six.gd"
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x592 -s "$FIELDS_CAPTURE/six.gd" -- --test-profile
```

The gate view always offsets Tess seven metres along Z. If that puts her on a sideways rail, check the approach in play before judging the picture. Compare `cost.json` entries as **draw calls, then primitives**. Run the [campaign checks](.github/workflows/final-six.yml), including `routes.gd`, `chase.gd` and `camera_test.gd`. [skyline_check.gd](tools/art/skyline_check.gd) assumes zero height inside the field. On slopes compare against `ground_height()` before diagnosing a seam.

**Historical measurements only.** At #126 six walks and six gallops passed and all 4,048 fixed transforms matched. A local skyline check using ground height passed the six fields. At `492fef3`, 1,810 camera probes passed. Peak counts across each trio at 1280 × 592 were as follows. Measure again after changes. Phone FPS is still unverified.

| Farm | Triangles at `120977e` → #126 | Draw calls at `120977e` → #126 |
|---|---:|---:|
| Village Farm | 865,616 → 750,186 | 222 → 222 |
| Mereworth Meadows | 1,043,926 → 741,280 | 238 → 212 |
