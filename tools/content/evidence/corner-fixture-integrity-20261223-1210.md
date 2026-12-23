# FIELDS-02 — corner fixture integrity, 23 December 2026, 12:10 UK

Read exact integrated main `c6e34d55f44dc106142bb31a0a151de78fc6e104` and QA head `c7e52b61ae8c577313a2b89ca72df6da0233d14a` via GitHub connector. Executed independent JavaScript static comparison of 20 pairs of JSON files from these pinned refs (15 live content/levels sources and five original isolated *_trial sources). Compared serialized bounds, fences, gates, pen, obstacles, seed, dwell and environment; checked one sheep with original ID, measured point-to-segment distance against every fence.

**20/20 pass:** zero differences in the eight fields, each fixture retains an original sheep ID, sheep starts 1.5m inward along both axes from NW corner, dog 7m and 5m inward. Minimum distance to every fence for sheep 1.5m, dog 5m in all cases. This confirms the prior corner failures use unmodified geometry; it is not a new runtime reproduction.

| source | original sheep count | geometry / initial position checks |
|---|---:|---|
| first_paddock | 6 | PASS |
| market_garden | 10 | PASS |
| meadow_gate | 14 | PASS |
| hedge_bend | 18 | PASS |
| orchard_edge | 22 | PASS |
| long_meadow | 26 | PASS |
| orchard_rows | 32 | PASS |
| the_turning_gate | 38 | PASS |
| orchard_sweep | 46 | PASS |
| valley_gathering | 54 | PASS |
| streamside_drive | 62 | PASS |
| hill_and_hollow | 70 | PASS |
| downland_drive | 80 | PASS |
| chalk_ridge | 90 | PASS |
| three_gate_trial | 100 | PASS |
| estate_roundup (isolated) | 120 | PASS |
| golden_hill (isolated) | 130 | PASS |
| marsh_patrol (isolated) | 140 | PASS |
| ditchside_gathering (isolated) | 150 | PASS |
| tess_grand_trial (isolated) | 160 | PASS |

## Retest caveat for lead
Current future_corner_pressure_probe.gd returns failure if no pin occurs, because recovered is set only after pinned_at >= 0 and r > 2.5. A fix that prevents corner pinning entirely may therefore report exit 1 despite useful motion. Inspect pinned_at, final position and trace, not exit alone. Require either actual pin then sustained exit from the corner, or demonstrable prevention with escape under the same input; merely failing to reach the sheep is not prevention. Existing probe breaks at first radius crossing, so sustained recovery requires a follow-through test, and normal full campaign wins/save/reload remain separate gates.

## Environment / release
Scheduled runner: no godot or godot4 in PATH or either specified fallback path. Git TLS CA securely supplied, but direct git failed DNS resolution of github.com. Connector read and isolated branch write available. No new Godot run, no physical Android or campaign completion claim. Earlier runtime evidence remains in future-five-relay-20261223.md. Integrated main still the same HUD merge when checked; no corner fix verified. No active levels or engine edits, no merge or APK change. Keep #90 fallback and do not block lead visual packaging for unverified future missions.
