# How Fields should look

Sol and Jay's art direction, checked against the code by Claude. It leads all scenery work. Jobs: #120 (Offham), then #121 (the other six).

**In one line:** premium, colourful, stylised 3D. An idealised English countryside that is peaceful, nostalgic and unmistakably British. Not photorealistic, not blocky, not toy-like.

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
- **Shape in the mesh, detail in one small texture.** Bevelled edges, sagging roof lines and uneven stones as real geometry. One shared painted texture, 1024 px at most, for stone, slate, wood, plaster and bark. Paint it ourselves. No downloaded textures.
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
| 1. Offham Village Farm | Stone barn, cottages, church tower, foxgloves, daisies | Late-afternoon gold, blue sky |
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
