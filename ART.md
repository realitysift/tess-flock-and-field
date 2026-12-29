# How Fields should look

Sol and Jay's art direction, checked against the code by Claude. It leads all scenery work. Jobs: #120 (Offham), then #121 (the other six).

**In one line:** premium, colourful, stylised 3D. An idealised English countryside that is peaceful, nostalgic and unmistakably British. Not photorealistic, not blocky, not toy-like.

## The drawn look (29 December). Where this differs from anything below, this wins.
Jay: everything true to real life, but drawn as a cartoon, in three dimensions. "A very realistic cartoon." He named the animated Trailer Park Boys and Rick and Morty for how drawn they feel, and The Free Shepherd and Stray for quality and mood. Never copy their designs.

**Real:** proportions, anatomy, movement, how light falls, how a Kent farm is laid out.
**Drawn:** clean shapes, a few clear tones instead of noisy detail, confident edges, rich colour.

### Palette for First Paddock

Targets from the two private paintovers, adjusted so cream sheep stand clear of the pasture at 320 px. These are **sRGB screen colours** in the near field before haze. Check the final pixels after lighting. Do not light the same ramp twice.

| Material | Shade | Light | Sun edge |
|---|---|---|---|
| Pasture and blade tips | `#31542D` | `#819636` | `#D9C84C` |
| Oak rails | `#593B30` | `#A5683C` | `#EDAF5E` |
| Ragstone | `#766058` | `#C59D77` | `#FFDA93` |
| Wool | `#A88D73` | `#F3D69E` | `#FFF1C6` |
| Black coat | `#1B1926` | `#303044` | `#805244` |
| White coat | `#AC9EA9` | `#E9D9CF` | `#FFF2D4` |

- **Light.** Use the large form's normal and the direction towards the sun in the same space. Set `d = dot(normal, sun) * visibility` with visibility from 0 in cast shadow to 1 in full sun. Blend shade to light with `smoothstep(0.20, 0.36, d)`. Then blend to the sun edge with `smoothstep(0.82, 0.94, d)` on upper bevels and tips. Keep that patch under 8% of each shape. On black fur confine it to the outer 4% facing the sun.
- **Line.** Espresso `#382832` at 80% opacity. At 720 px render height use 1.6 px on animals, 1.2 px on gates, 1 px on near buildings. Scale by height / 720 and fade opacity by `1 - smoothstep(5, 25, metres)`. Keep subpixel lines soft. No ink on grass, leaves or distant hills.
- **Shape.** Paint the ground and blades with the same 0.25–0.5 m sweeps in world space. Gather 3–5 curved blades into one stroke, with fewer tips past 6 m. Group the ruff into overlapping 3–6 cm locks and the fleece into 8–12 large masses. Lose contrast inside a clump below 2 px. Keep the eye, ear, nose and hoof silhouettes.
- **Distance.** Leave sky and hills intact. Ease scenery towards peach `#F5C994` by 0 to 35% over 20–80 m, counting existing fog. Halve that amount for sheep and the gate. Late morning uses `#F6DEAD` at 25% maximum. Winter keeps bare trees and the same low golden light.
- **Check.** At 320 px wide the first read should be Tess, then cream backs and the gate. Compare at the same tick during a turn as well as at rest. The paintings guide colour and shape only. Keep the game's markings, animal count, buildings and controls.

**Tie-breakers, so nobody has to ask Jay.** In order:
1. Smooth on a phone beats pretty.
2. Judge from behind the dog at phone size, not close up.
3. Sheep and gates must be easy to see.
4. If one part looks like another game, fix that before improving the best part.
5. Realistic in shape, cartoon in surface.
6. Warm and nostalgic beats cool and dramatic.
7. Still torn? Pick the simpler one, show the picture and carry on.

## The target: Jay's example, 26 December
Jay shared a picture and said this is where the landscape should go. He can attach it in your chat. It stays out of this public repo. What it shows:
- **Low golden light from one side.** Warm on every edge that faces it, soft blue-green in the shade. A pale turquoise sky with a few small peach clouds.
- **Haze that builds with distance.** Four or five layers of hills, each paler and warmer than the one in front, with woods and hedged fields on them.
- **Flowers thick in the foreground.** Banks of purple and pink flower spikes frame the bottom of the view, then thin out into open golden grass.
- **Trees with leafy, broken edges.** You can see light through them. One blossom tree stands alone.
- **One characterful building.** An ivy-covered cottage with a tiled roof, two dormers and brick chimneys, small in the view.

Offham is better than it was, but Jay says the graphics are not there yet. The gap is technique, not effort: solid shapes cannot make leaves, ivy or flowers look like this.

## The leap: painted sheets
1. **Foliage sheet.** One see-through 1024 px picture of leaf sprays, ivy, blossom, flower spikes, grass seed heads and hedge twigs. Trees become a trunk plus 40 to 90 small cards facing different ways, shaded as one round crown (point each card's normals away from the crown's centre). This replaces the solid ball crowns, and most likely with fewer triangles.
2. **Surface sheet.** One 1024 px picture of ragstone, brick, roof tiles, weatherboard, plaster and bark, repeated across real shapes.
3. **Painted distance.** One wide seamless picture per farm of sky, clouds and far hills, on a dome behind everything. It costs almost nothing to draw and gives the haze and depth of the example.
4. **Light to match.** Set the sun's direction and colour, the haze and the shade colour from the painted distance, so near and far belong together.
5. **Foreground banks.** Flower cards in drifts along the field edges, thickest near the start and the gates. None where the player steers or the flock runs.

Make these pictures yourselves with your own image tool, for this game. Do not trace or crop Jay's example, a photo or anyone's game. Keep each under 500 KB as WebP where you can. Use alpha scissor for cut-outs, not blending. Hedges and bushes must still fold away from the lens (`part_leaves` in `lighting.gd`).

**The tree, flower bank and hills are proven (26 December).** Jay's verdict on everything around them: it still looks like Minecraft. Stay in First Paddock until that feeling is gone, in this order. The other farms wait.
1. Buildings: small uneven stone, plaster, worn edges, recessed windows, ivy, slightly sagging roofs. No big square bricks, no log-cabin walls.
2. Grass and ground: layered, thinner blades that blend into the ground. No bare flat green. Tiny flowers instead of loose square petals.
3. Hedges and the other trees: the same real leaves, uneven outlines, detailed bark.
4. Fences: weathered, slightly crooked timber. Never move a fence or gate, only its look. The sheep drives depend on them.
5. Shadows and light: paint soft shade into models and ground where things meet. Softer edges between sun and shade.

Judge it from behind Tess at phone size.

## The look
- **Colour:** rich greens, warm gold light, bright wildflowers, blue in the sky. Soft shadows that stay colourful, never grey.
- **Shape:** rounded, slightly uneven and organic. No bare boxes, perfect cylinders or ruler-straight ridges. "Low-poly" is how we build, never how it should look.
- **Surface:** stone, slate, wood and bark have painted detail you can see from the play camera.
- **Depth:** something near, something in the middle and layered hills behind, from every direction Tess can face.
- **Movement:** grass, leaves and clouds drift gently. Wildlife is a bonus, added last.

## If phones force a choice, keep these in this order
1. Light, colour and ground
2. Natural trees, hedges, grass and depth
3. A landmark that makes each farm itself

## Why it looks computer-made today
- `world.gd` builds nearly everything except leaves from one `BoxMesh`, in a single flat colour with no texture. Barns, houses and walls are all scaled boxes.
- The detailed grass (`meadow.gd`) is a 21 m tile centred on the dog. It fades out between 7 and 10 m, and the ground beyond is a different, flatter green.
- Every farm has the same pink sky and the same light (`golden_hour()` in `lighting.gd`).
- Tree crowns are a few leaf meshes repeated, with speckled edges.

## How to build it
- **A shared kit first.** Walls, roofs, stone, timber, trees, hedges and flowers that all seven farms can use. Build it once in Offham.
- **Shape in the mesh, detail in one small texture.** Bevelled edges, sagging roof lines and uneven stones as real geometry. Use the two painted sheets above. No downloaded textures.
- **Vary each copy** by tint, scale and turn, so no two neighbours match.
- **Hide the grass edge** by matching the ground colour and pattern to the grass above it, then fading tall blades into short ones. Do not solve it by adding thousands more blades.
- **Bake soft shading** into vertex colours under eaves, at wall feet and inside crowns. It costs nothing to draw.
- Keep using MultiMesh. Keep random choices off the level's own random numbers, so jobs do not change.
- **Budget:** Offham starts at 1.13 million triangles and 196 draw calls in its heaviest view. Stay under 1.30 million and 256. `look.html` prints both. For the other farms, allow 15% more triangles and 60 more draw calls than each has on `look.html` before you start.
- How it runs on a real phone beats any number here.

## Offham, in three rounds
1. **Light, sky, colour and ground.** Late-afternoon gold under a blue sky, varied grass, the worn track, and no visible grass edge. This comes first because everything else is painted to suit it.
2. **The kit and the village.** Stone barn with hay inside, cottages, church tower, mossy walls.
3. **Growing things and composition.** Better trees, foxgloves, cow parsley and boulders near the camera, layered hills, final balance.

If the buildings are already under way, finish their shapes, then do round 1 before their final colours.

After each round, look at the four Offham pictures and the title screen, then turn right round in the play camera.

## The seven farms
| Farm | Leading idea | Light |
|---|---|---|
| 1. Village Farm | Stone barn, cottages, church tower, foxgloves, daisies | Late-afternoon gold, blue sky |
| 2. Mereworth Meadows | Oast houses, hop poles in rows, blossom hedges, terracotta | Bright late morning |
| 3. Faversham Orchard | Fruit trees, apples, crates, ladders, poplars | Dappled, warm |
| 4. Weald Valley | Winding brook, stone bridge, woodland, bluebells | Early morning, cool with mist |
| 5. North Downs | Chalk tracks, poppies, windmill, huge views | Clear and airy, big clouds |
| 6. Kent Downs Estate | Grand house, old oaks, railings, gravel, clipped yew | Soft and golden |
| 7. Romney Marsh | Still water, reeds, willows, shepherd's hut | Big sunset, for the finale |

Each farm keeps one time of day. Nothing changes while you play.

## Ruled out
- Photorealism, blocky scenery, toy-like buildings and trees
- One farm recoloured seven times
- Flat, repeating fields
- Effects that hide sheep, gates or fences
- Prettier screenshots that make the game stutter
- Changes to how it plays, Tess's looks, her skidding, or the finished jobs
- Reference photos, mockups or concept video in this public repo

## Nature's geometry
From Jay: build the world on the shapes nature and old builders used. **Feel it, do not spot it.** If a farm looks like a diagram, soften it. `game/art/nature.gd` has each recipe ready to call.

| Shape | Use it for |
|---|---|
| Sunflower spiral (`sunflower`) | Trees, flower drifts, bales, Crazy Fields humps. Replaces scattering at random |
| Golden spread (`spread`) | Sizes, lean, turns and tints. Neighbours always differ |
| Golden ratio (`golden`) | Where church, barn and cottages sit in the first view. Heights of roof to wall, spacing of windows |
| Flower of Life (`flower_of_life`) | Village greens, orchard planting outside the fields, stacked barrels |
| Two crossing circles (`arch`) | Pointed church windows and doors, the way masons drew them |
| Snail spiral (`spiral`) | Paths curling up a hill, a future Crazy Fields hole |
| River bend (`meander`) | Streams, tracks, hedge lines beyond the fence |
| Branching | Each split keeps the same total thickness of wood, and turns by the golden angle |
| Cracked mud (Voronoi cells) | Drystone walls, cobbles, dried puddles |

- The land inside every field now rolls: four waves of 34, 21, 13 and 8 m, each turned by the golden angle (`relief.gd`). It is only for looks. It flattens within a few metres of anything standing on it. Put loose things on it with `world.ground_height(p)`.
- **Never** move a fence, gate, pen or obstacle in the 21 jobs to fit a pattern. The recorded wins depend on them. Buildings outside the fence are free to move.

## How a place should feel
Also from Jay. Use these when deciding where things go. The shapes above say how.

- **Feng Shui.** High ground or trees at a building's back, open grass or water in front. Paths curve to a door. Nothing long and straight points at one.
- **Look out, tuck in.** Tess starts every job with something behind her and the whole field open ahead.
- **One landmark.** Each farm has a single tall thing you can see from almost anywhere: church, mill, oak. Nothing else competes with it.
- **Borrowed scenery.** Break a hedge or tree line where it can frame the far hills.
- **Desire lines.** Worn earth where sheep and people would really walk: through gates, round corners, along the shady wall.
- **Wabi-sabi.** One leaning post, one patched roof, moss on the north side. Never the same flaw twice.
- **Empty space.** Leave quiet grass between busy places so the busy places count.
- **Odd numbers.** Trees, bales and flower clumps in 3s and 5s, one bigger than the rest.
