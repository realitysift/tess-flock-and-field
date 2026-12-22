# TF content checkpoint — Offham
Contract: TF v1 from issue #7, 21:11 UK, Godot XZ metres, 0.29 m dog / 0.40 m sheep radii, physical fences with explicit gaps, all sheep simultaneous in pen for 1 s. Mission IDs are stable; order determines linear unlock progression (engine must enforce). No required intermediate event: Meadow Gate's physical divider enforces traversal.

| Job | Design | Flock | Static gap |
| --- | --- | ---: | --- |
| First Paddock | Straight broad gathering, clear northern pen | 6 | 6 m |
| Market Garden | Two clusters and a stray, turn into eastern pen around obstacles | 10 | 6 m |
| Meadow Gate | Two linked fields, collect two strays, then change heading into far pen | 14 | 7 m transit, 6 m final |

Proposed tutorial events pending engine/UI element contract: First Paddock: actual move, gentle pace, look at flock, approach from behind, enter pen; Market Garden: collect stray via wide arc, back away to regroup, optional crouch; Meadow Gate: align through one gate, turn toward final pen, optional bark/nip in valid range. Never force bark/nip to win. Hints cannot block play. No hard timer. All authored geometry is fictional.

Static: `python3 tools/content/validate_levels.py`; regression: `python3 -m unittest discover -s tools/content -p 'test_*.py' -v`. Conservative grid audit uses 0.65 m sheep clearance (0.40 + 0.25 allowance), tests all sampled clear cells, safe spawns, aperture and pen capacity. It does NOT simulate flock flow, terrain heights, real collisions, victory, save or actual player control. Runtime playability NOT RUN. Tutorial array intentionally empty until lead agrees element schema. Art props and terrain heights pending art kit contract. Pen sizes and flock counts subject to actual playtest.

## TF v1.1 — 21:20 round
Offham now uses the agreed tutorial event keys and environment `offham`; engine must allow skip and optional bark/nip, and verify event transitions without blocking victory. Four geometry candidates (orders 4–7: Hedge Bend, Orchard Edge, Long Meadow, Orchard Rows) live under `tools/content/fixtures/candidates/`, NOT `content/levels/`; do not expose to players until real playthrough and art verification. All use the v1 schema, static open gates, environment keys and unchanged full-campaign order. If promoting a candidate, move its file into runtime levels and remove its fixture copy; preserve unique IDs and sequential order. Candidate validation is available through `python3 -m unittest discover -s tools/content -p 'test_*.py' -v`. Actual runtime playability, flock recovery, tutorials and finale are not yet verified. Candidate spawn grids are provisional and deterministic, to be tuned in-engine. No private reference material included.
