# Final six mission runtime probe — 23 Dec 2026
Engine source: 907d4b9a4f940903f96cc5c424d67de476721c0b; staged fixture source: 5d313173c339dd1d2172146feb1275d61514b785. Godot 4.8.stable.official.6b1d9928d, Linux x86_64 headless. No active content changes.

## Scene test — 24/24 PASS
Run after import: `godot --headless --path . --script tools/content/future_scene_probe.gd -- --test-profile`. Isolate XDG_DATA_HOME/XDG_CONFIG_HOME. Fixture-only unlock bypass; no progression claim. Real scene, rendered-node creation, touch motion, finite unique sheep and sampled static collision, no false win, pause/retry. No visual or physical-device claim.
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

Fields screen title job first_paddock ticks 0 distance 0.0
Fields screen active job woodland_margin ticks 0 distance 0.0
PASS woodland_margin real scene and full flock
PASS woodland_margin real touch, collision, finite/unique sheep, no false win
Fields screen paused job woodland_margin ticks 180 distance 8.48529052734375
PASS woodland_margin pause freezes and resets input
Fields screen active job woodland_margin ticks 180 distance 8.48529052734375
Fields screen active job woodland_margin ticks 0 distance 0.0
PASS woodland_margin retry resets objective
Fields screen active job estate_roundup ticks 0 distance 0.0
PASS estate_roundup real scene and full flock
PASS estate_roundup real touch, collision, finite/unique sheep, no false win
Fields screen paused job estate_roundup ticks 180 distance 8.48529052734375
PASS estate_roundup pause freezes and resets input
Fields screen active job estate_roundup ticks 180 distance 8.48529052734375
Fields screen active job estate_roundup ticks 0 distance 0.0
PASS estate_roundup retry resets objective
Fields screen active job golden_hill ticks 0 distance 0.0
PASS golden_hill real scene and full flock
PASS golden_hill real touch, collision, finite/unique sheep, no false win
Fields screen paused job golden_hill ticks 180 distance 8.48529052734375
PASS golden_hill pause freezes and resets input
Fields screen active job golden_hill ticks 180 distance 8.48529052734375
Fields screen active job golden_hill ticks 0 distance 0.0
PASS golden_hill retry resets objective
Fields screen active job marsh_patrol ticks 0 distance 0.0
PASS marsh_patrol real scene and full flock
PASS marsh_patrol real touch, collision, finite/unique sheep, no false win
Fields screen paused job marsh_patrol ticks 180 distance 8.48529052734375
PASS marsh_patrol pause freezes and resets input
Fields screen active job marsh_patrol ticks 180 distance 8.48529052734375
Fields screen active job marsh_patrol ticks 0 distance 0.0
PASS marsh_patrol retry resets objective
Fields screen active job ditchside_gathering ticks 0 distance 0.0
PASS ditchside_gathering real scene and full flock
PASS ditchside_gathering real touch, collision, finite/unique sheep, no false win
Fields screen paused job ditchside_gathering ticks 180 distance 8.48529052734375
PASS ditchside_gathering pause freezes and resets input
Fields screen active job ditchside_gathering ticks 180 distance 8.48529052734375
Fields screen active job ditchside_gathering ticks 0 distance 0.0
PASS ditchside_gathering retry resets objective
Fields screen active job tess_grand_trial ticks 0 distance 0.0
PASS tess_grand_trial real scene and full flock
PASS tess_grand_trial real touch, collision, finite/unique sheep, no false win
Fields screen paused job tess_grand_trial ticks 180 distance 8.48529052734375
PASS tess_grand_trial pause freezes and resets input
Fields screen active job tess_grand_trial ticks 180 distance 8.48529052734375
Fields screen active job tess_grand_trial ticks 0 distance 0.0
PASS tess_grand_trial retry resets objective
SCENE PROBE failures 0
```

## Dog-only route attempt — 0/6 wins in 30,000 ticks (8m20s game time)
Run `godot --headless --path . --script tools/content/future_route_probe.gd -- woodland_margin 30000` and substitute each ID. Driver reads sheep position and passage state, passes only normal axis input to authoritative Flock.step. These are exploratory gameplay traces, not human playthroughs. Bot timeout does NOT prove permanently trapped animals or unsolvable geometry. No forced wins.

### woodland_margin
```
woodland_margin ticks=18000 pen=64 peak=64 stages={ 0: 110 } dog=(-37.24176, -0.920006) target=woodland_margin-038 goal=(-37.31394, -0.96983)
woodland_margin ticks=21000 pen=64 peak=64 stages={ 0: 110 } dog=(-37.24176, -0.920006) target=woodland_margin-038 goal=(-37.31394, -0.96983)
woodland_margin ticks=24000 pen=64 peak=64 stages={ 0: 110 } dog=(-37.24176, -0.920006) target=woodland_margin-038 goal=(-37.31394, -0.96983)
woodland_margin ticks=27000 pen=64 peak=64 stages={ 0: 110 } dog=(-37.24176, -0.920006) target=woodland_margin-038 goal=(-37.31394, -0.96983)
RESULT woodland_margin won=false sheep=64/110 peak=64 ticks=30000 events=0 ms=66183 target_changes=37
```

### estate_roundup
```
estate_roundup ticks=18000 pen=0 peak=0 stages={ 0: 15, 1: 105 } dog=(-8.763617, 7.321853) target=estate_roundup-001 goal=(-8.458577, 7.29347)
estate_roundup ticks=21000 pen=0 peak=0 stages={ 1: 120 } dog=(8.629396, -1.943599) target=estate_roundup-018 goal=(8.490035, -2.12463)
estate_roundup ticks=24000 pen=22 peak=22 stages={ 1: 120 } dog=(14.58306, -12.41891) target=estate_roundup-118 goal=(14.41657, -12.64208)
estate_roundup ticks=27000 pen=42 peak=42 stages={ 1: 120 } dog=(-10.2972, -15.30179) target=estate_roundup-023 goal=(-10.40353, -15.67008)
RESULT estate_roundup won=false sheep=71/120 peak=71 ticks=30000 events=0 ms=80239 target_changes=60
```

### golden_hill
```
golden_hill ticks=18000 pen=0 peak=0 stages={ 1: 76, 0: 54 } dog=(-10.72081, 0.624944) target=golden_hill-005 goal=(-13.27675, 1.622964)
golden_hill ticks=21000 pen=0 peak=0 stages={ 1: 90, 0: 40 } dog=(12.25319, 41.24265) target=golden_hill-107 goal=(12.11809, 40.92157)
golden_hill ticks=24000 pen=0 peak=0 stages={ 1: 100, 0: 30 } dog=(-14.9378, 20.01595) target=golden_hill-113 goal=(-16.57381, 18.27859)
golden_hill ticks=27000 pen=0 peak=0 stages={ 1: 108, 0: 22 } dog=(-1.04035, 41.04039) target=golden_hill-117 goal=(-1.224065, 40.73236)
RESULT golden_hill won=false sheep=0/130 peak=0 ticks=30000 events=0 ms=83157 target_changes=39
```

### marsh_patrol
```
marsh_patrol ticks=18000 pen=0 peak=0 stages={ 1: 61, 0: 79 } dog=(-6.623278, 6.323616) target=marsh_patrol-047 goal=(-6.191439, 5.975412)
marsh_patrol ticks=21000 pen=0 peak=0 stages={ 1: 88, 0: 52 } dog=(14.34495, -2.175605) target=marsh_patrol-036 goal=(13.79491, -2.688369)
marsh_patrol ticks=24000 pen=0 peak=0 stages={ 1: 94, 0: 46 } dog=(14.55472, 13.24665) target=marsh_patrol-132 goal=(14.62012, 13.83349)
marsh_patrol ticks=27000 pen=0 peak=0 stages={ 1: 108, 0: 32 } dog=(33.26704, 23.72872) target=marsh_patrol-137 goal=(36.00224, 20.8991)
RESULT marsh_patrol won=false sheep=0/140 peak=0 ticks=30000 events=0 ms=84646 target_changes=36
```

### ditchside_gathering
```
ditchside_gathering ticks=18000 pen=0 peak=0 stages={ 1: 108, 0: 42 } dog=(5.019215, 13.04385) target=ditchside_gathering-112 goal=(9.018799, 14.38941)
ditchside_gathering ticks=21000 pen=0 peak=0 stages={ 1: 123, 0: 27 } dog=(-15.02823, 12.59763) target=ditchside_gathering-123 goal=(-16.92834, 11.24126)
ditchside_gathering ticks=24000 pen=0 peak=0 stages={ 1: 124, 0: 26 } dog=(4.886263, 39.55272) target=ditchside_gathering-145 goal=(1.058727, 40.66954)
ditchside_gathering ticks=27000 pen=0 peak=0 stages={ 1: 150 } dog=(-12.08496, 7.874004) target=ditchside_gathering-118 goal=(-11.85667, 7.625126)
RESULT ditchside_gathering won=false sheep=0/150 peak=0 ticks=30000 events=0 ms=104237 target_changes=44
```

### tess_grand_trial
```
tess_grand_trial ticks=18000 pen=0 peak=0 stages={ 0: 50, 1: 110 } dog=(-0.465553, 24.94218) target=tess_grand_trial-092 goal=(-0.508269, 24.58702)
tess_grand_trial ticks=21000 pen=0 peak=0 stages={ 0: 39, 1: 121 } dog=(-22.52874, 34.16312) target=tess_grand_trial-003 goal=(-22.03277, 33.9821)
tess_grand_trial ticks=24000 pen=0 peak=0 stages={ 0: 24, 1: 136 } dog=(-40.41675, 40.56844) target=tess_grand_trial-010 goal=(-45.16007, 41.20273)
tess_grand_trial ticks=27000 pen=0 peak=0 stages={ 0: 23, 1: 137 } dog=(-21.64633, 26.61907) target=tess_grand_trial-010 goal=(-21.00525, 25.03063)
RESULT tess_grand_trial won=false sheep=0/160 peak=0 ticks=30000 events=0 ms=115909 target_changes=40
```

## Verdict
All six load and have functional basic controls. Do not promote to installed campaign until full legitimate route wins, actual UI progression/reload, and visual/performance checks pass. The original controller can settle into an unproductive equilibrium; the recovery probe experiments with shorter pressure distance, target timeout and clearance-aware routing. No claim that this fixes game mechanics. Keep shipped 15 unchanged.

## Follow-up comparative test
Aligned Woodland Margin trial preserves 110 sheep, original pen, gate, obstacles and bounds; only dog and flock starting positions changed. Updated dog-only recovery driver checks geometric fence clearance, initial path cell visibility, and line-of-sight to the targeted sheep. Actual win at 21,158 fixed ticks (352.63s), all 110 in pen, exactly one victory event; original layout and prior controller did not win. Alternative full-width receiving paddock (not recommended by default because it changes level bounds/pen) won 110/110 at 11,854 ticks (197.57s), one event. Both are separate alternatives; no installed files committed. Run after import:
- `godot --headless --path . --script tools/content/future_route_recovery_probe.gd -- woodland_margin_trial 42000`
- `godot --headless --path . --script tools/content/future_route_recovery_probe.gd -- woodland_paddock_trial 42000`

These runs prove actual simulation victory via normal dog axis, not human or device performance. Full scene touch-route and saved progression validation is a distinct follow-up. Other five alternative compact-bank starts remain experimental pending route wins. Do not silently reduce difficulty or promote unverified content.

### Actual UI scene completion — Woodland Margin, aligned start
In disposable checkout only, copied the six staged fixture definitions into content/levels with their original IDs. Used the alternate Woodland flock positions and dog spawn, keeping its original ID. The test script pre-seeded only 15 previous job results as an explicit unlock fixture, then issued Play, normal touch drag inputs and ran the real field physics. No synthetic Woodland completion. Isolate XDG_DATA_HOME/XDG_CONFIG_HOME and use `godot --headless --path . --script tools/content/future_woodland_ui_probe.gd -- --test-profile`.
```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

Fields screen title job first_paddock ticks 0 distance 0.0
Fields screen active job woodland_margin ticks 0 distance 0.0
UI ROUTE 0 pen 0 dog (-22.0, 33.99597)
UI ROUTE 3000 pen 34 dog (-4.244736, 4.144286)
UI ROUTE 6000 pen 54 dog (-30.68241, 8.292958)
UI ROUTE 9000 pen 75 dog (-12.91348, 28.13938)
UI ROUTE 12000 pen 83 dog (-1.783034, 1.307165)
UI ROUTE 15000 pen 90 dog (-56.62525, 8.925724)
UI ROUTE 18000 pen 100 dog (-44.23623, 3.853528)
UI ROUTE 21000 pen 109 dog (-21.62064, 4.013187)
Fields screen results job woodland_margin ticks 21528 distance 1145.26888846999
UI RESULT true pen 110 screen results saved true next true
WARNING: 4 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
Exit 0. 110/110 physical occupancy, actual results screen, stored result reload, next job unlocked. Four ObjectDB instance leaks reported on shutdown; not yet isolated. No human/device/visual test. The winning alternative remains isolated. The original 15 campaign levels have not changed in Git.

### Multi-gate recovery experiments — no promotion

Aligned compact starts, 60,000 ticks (16m40 simulation) each:
```
RESULT ditchside_gathering_trial won=false sheep=76/150 peak=76 ticks=60000 events=0 ms=201708 target_changes=78
RESULT estate_roundup_trial won=false sheep=93/120 peak=94 ticks=60000 events=0 ms=158638 target_changes=127
RESULT golden_hill_trial won=false sheep=83/130 peak=88 ticks=60000 events=0 ms=176597 target_changes=80
RESULT marsh_patrol_trial won=false sheep=79/140 peak=84 ticks=60000 events=0 ms=194193 target_changes=100
RESULT tess_grand_trial_trial won=false sheep=0/160 peak=0 ticks=60000 events=0 ms=191878 target_changes=65
```

Wider gates and full-width receiving paddocks, 42,000 ticks (11m) each:
```
RESULT ditchside_gathering_paddock_trial won=false sheep=49/150 peak=50 ticks=42000 events=0 ms=138443 target_changes=51
RESULT estate_roundup_paddock_trial won=false sheep=84/120 peak=88 ticks=42000 events=0 ms=103521 target_changes=58
RESULT golden_hill_paddock_trial won=false sheep=42/130 peak=44 ticks=42000 events=0 ms=114517 target_changes=56
RESULT marsh_patrol_paddock_trial won=false sheep=84/140 peak=89 ticks=42000 events=0 ms=120639 target_changes=67
RESULT tess_grand_trial_paddock_trial won=false sheep=0/160 peak=0 ticks=42000 events=0 ms=132995 target_changes=48
RESULT woodland_paddock_trial won=true sheep=110/110 peak=110 ticks=11854 events=1 ms=27385 target_changes=23
```

Woodland aligned variant also passed static clearance/ID/reachability: 97,952/97,952 reachable cells, 1,166 conservative pen slots. None of the five other variants achieved a win, so do not promote them. The heuristic selects earlier gate passage before later tasks; its timeouts do not prove a human cannot win. Investigate herd-wide pressure, separation and route recovery before further layout changes. No change to active mission content or production engine.
