# TF-04 — remaining five, before 12:10 relay
Tested integrated main c6e34d55f44dc106142bb31a0a151de78fc6e104, Godot 4.8.stable.official.6b1d9928d, Linux headless. No active content, production engine, profile or art changes. All probe motion uses normal Flock.step dog axis/actions; no sheep state/occupancy assignment.

## Candidate layouts
- `*_distributed_trial`: three/four discrete starting groups in different fields; preserves original fences/gates/pen/counts. 5/5 static clearance/ID/reachability passes. **Not release eligible** without guide agreement: passage counter starts at zero for groups already downstream, so HUD gap progress may remain inaccurate.
- `*_compact_trial`: trims empty acreage, makes end boundary the receiving pen back, keeps original multi-gate sequence and counts. 5/5 static passes.
- `*_funnel_trial`: sloped fence wings on compact variants, same gates and counts. Ditchside's first 6m sloped wings had one isolated static raster cell; 4m revision passed. All five final static passes.
- `*_aligned_funnel_trial`: three discrete groups start in first paddock, preserving correct gate accounting. 5/5 static clearance/reachability passes.
- `*_rounded_corner_trial`: experimental circular obstacle at each outer corner, **not approved or validated for release**, derived from the exact trap reproduced below.

## Actual independent recovery fixtures
`godot --headless --path . --script tools/content/future_wall_recovery_probe.gd -- <fixture-id> 18000`.
Thirty distinct one-sheep cases: first fence left/right, last gate left, pen left/right outside, and NW field corner for each of five jobs. These are isolated diagnostics, not wins of the complete missions. 25/30 passed, 5/30 failed. Initial five first-fence fixtures also passed an earlier run.

```
RESULT ditchside_gathering_first_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=1057 events=1 ms=669 target_changes=1
RESULT ditchside_gathering_last_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=280 events=1 ms=96 target_changes=1
RESULT ditchside_gathering_north_corner_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=37877 target_changes=1
RESULT ditchside_gathering_pen_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=689 events=1 ms=535 target_changes=1
RESULT ditchside_gathering_pen_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=818 events=1 ms=530 target_changes=1
RESULT ditchside_gathering_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=1119 events=1 ms=841 target_changes=1
RESULT estate_roundup_first_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=930 events=1 ms=470 target_changes=1
RESULT estate_roundup_last_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=279 events=1 ms=105 target_changes=1
RESULT estate_roundup_north_corner_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=18830 target_changes=1
RESULT estate_roundup_pen_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=749 events=1 ms=360 target_changes=1
RESULT estate_roundup_pen_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=757 events=1 ms=364 target_changes=1
RESULT estate_roundup_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=822 events=1 ms=273 target_changes=1
RESULT golden_hill_first_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=966 events=1 ms=563 target_changes=1
RESULT golden_hill_last_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=288 events=1 ms=59 target_changes=1
RESULT golden_hill_north_corner_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=21887 target_changes=1
RESULT golden_hill_pen_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=761 events=1 ms=387 target_changes=1
RESULT golden_hill_pen_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=770 events=1 ms=401 target_changes=1
RESULT golden_hill_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=1042 events=1 ms=784 target_changes=1
RESULT marsh_patrol_first_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=803 events=1 ms=294 target_changes=1
RESULT marsh_patrol_last_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=274 events=1 ms=124 target_changes=1
RESULT marsh_patrol_north_corner_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=34630 target_changes=1
RESULT marsh_patrol_pen_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=753 events=1 ms=275 target_changes=1
RESULT marsh_patrol_pen_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=752 events=1 ms=377 target_changes=1
RESULT marsh_patrol_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=858 events=1 ms=294 target_changes=1
RESULT tess_grand_trial_first_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=1353 events=1 ms=1111 target_changes=1
RESULT tess_grand_trial_last_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=304 events=1 ms=99 target_changes=1
RESULT tess_grand_trial_north_corner_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=23076 target_changes=1
RESULT tess_grand_trial_pen_left_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=744 events=1 ms=466 target_changes=1
RESULT tess_grand_trial_pen_right_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=753 events=1 ms=371 target_changes=1
RESULT tess_grand_trial_straggler_fixture_trial won=true sheep=1/1 peak=1 ticks=1378 events=1 ms=922 target_changes=1
```

All five NW corner tests pin the sheep near (-81.6,76.6), while the dog cannot position north/west of the ewe. Dog-only routes at the other tested trouble spots succeed. This is a plausible real permanent trap, not proof merely from a failed full-flock bot. Lead issue #2 comment 7991761642 requests a deterministic engine remedy; content-only rounded obstacles are being investigated separately. The five NW cases must be included in regression.

## Full-flock runs (snapshot, not final for running tests)

### path
```
fields-path-ditchside_gathering.log: RESULT ditchside_gathering_trial won=false sheep=57/150 peak=61 ticks=48000 events=0 ms=455662 target_changes=66
fields-path-estate_roundup.log: RESULT estate_roundup_trial won=false sheep=113/120 peak=119 ticks=48000 events=0 ms=293762 target_changes=137
fields-path-golden_hill.log: RESULT golden_hill_trial won=false sheep=77/130 peak=83 ticks=48000 events=0 ms=299431 target_changes=71
fields-path-marsh_patrol.log: RESULT marsh_patrol_trial won=false sheep=112/140 peak=113 ticks=48000 events=0 ms=311347 target_changes=62
fields-path-tess_grand_trial.log: RESULT tess_grand_trial_trial won=false sheep=0/160 peak=0 ticks=48000 events=0 ms=228971 target_changes=62
```

### distributed
```
fields-distributed-ditchside_gathering.log: ditchside_gathering_distributed_trial ticks=36000 pen=100 peak=107 stages={ 2: 48, 0: 102 } dog=(-7.31132, -16.42578) target=ditchside_gathering-141 goal=(-6.0, -19.0) sheep=(-20.83204, -30.08053)
fields-distributed-estate_roundup.log: RESULT estate_roundup_distributed_trial won=false sheep=115/120 peak=118 ticks=48000 events=0 ms=630811 target_changes=112
fields-distributed-golden_hill.log: golden_hill_distributed_trial ticks=42000 pen=125 peak=129 stages={ 2: 49, 0: 81 } dog=(17.5615, -25.97301) target=golden_hill-074 goal=(28.0, -19.0) sheep=(81.41074, -10.58283)
fields-distributed-marsh_patrol.log: marsh_patrol_distributed_trial ticks=39000 pen=113 peak=114 stages={ 1: 93, 0: 47 } dog=(-21.64934, -32.14608) target=marsh_patrol-063 goal=(-20.00712, -27.57823) sheep=(-17.02966, -28.53858)
fields-distributed-tess_grand_trial.log: RESULT tess_grand_trial_distributed_trial won=false sheep=155/160 peak=159 ticks=48000 events=0 ms=570050 target_changes=89
```

### compact
```
fields-compact-ditchside_gathering.log: ditchside_gathering_compact_trial ticks=33000 pen=130 peak=130 stages={ 2: 50, 0: 100 } dog=(7.731378, -30.82565) target=ditchside_gathering-098 goal=(5.388567, -31.20625) sheep=(3.389591, -33.63836)
fields-compact-estate_roundup.log: estate_roundup_compact_trial ticks=45000 pen=115 peak=119 stages={ 1: 80, 0: 40 } dog=(-6.613925, -15.47026) target=estate_roundup-037 goal=(-10.17095, -21.08137) sheep=(-10.3489, -24.17625)
fields-compact-golden_hill.log: golden_hill_compact_trial ticks=42000 pen=124 peak=128 stages={ 2: 45, 0: 85 } dog=(44.19904, -13.57003) target=golden_hill-072 goal=(47.25388, -12.60117) sheep=(47.12608, -19.6)
fields-compact-marsh_patrol.log: marsh_patrol_compact_trial ticks=36000 pen=115 peak=120 stages={ 1: 91, 0: 49 } dog=(41.80521, -6.999816) target=marsh_patrol-015 goal=(41.89689, -6.996735) sheep=(44.6, -9.952478)
fields-compact-tess_grand_trial.log: tess_grand_trial_compact_trial ticks=33000 pen=58 peak=61 stages={ 3: 34, 2: 5, 1: 1, 0: 120 } dog=(-13.71242, -23.83078) target=tess_grand_trial-003 goal=(-13.02392, -23.85318) sheep=(-9.05213, -24.6)
```

### sweep
```
fields-sweep-ditchside_gathering.log: ditchside_gathering_compact_trial ticks=45000 pen=93 peak=94 stages={ 0: 132, 2: 17, 1: 1 } dog=(-4.55732, -30.89305) target=ditchside_gathering-082 goal=(-9.096074, -31.79302) sheep=(-8.586137, -34.24827)
fields-sweep-estate_roundup.log: RESULT estate_roundup_compact_trial won=false sheep=59/120 peak=60 ticks=48000 events=0 ms=459162 target_changes=83
fields-sweep-golden_hill.log: golden_hill_compact_trial ticks=36000 pen=100 peak=102 stages={ 0: 89, 2: 39, 1: 2 } dog=(-27.55196, -3.736297) target=golden_hill-028 goal=(-26.78113, -6.250164) sheep=(-25.64946, -2.4)
fields-sweep-marsh_patrol.log: RESULT marsh_patrol_compact_trial won=false sheep=94/140 peak=97 ticks=48000 events=0 ms=595185 target_changes=83
fields-sweep-tess_grand_trial.log: tess_grand_trial_compact_trial ticks=36000 pen=88 peak=92 stages={ 0: 150, 3: 9, 1: 1 } dog=(-19.21149, -14.63115) target=tess_grand_trial-049 goal=(-24.29043, -15.33673) sheep=(-27.96572, -9.379194)
```

### funnel
```
fields-funnel-ditchside_gathering.log: RESULT ditchside_gathering_funnel_trial won=false sheep=87/150 peak=92 ticks=48000 events=0 ms=407416 target_changes=96
fields-funnel-estate_roundup.log: estate_roundup_funnel_trial ticks=42000 pen=82 peak=84 stages={ 0: 57, 1: 63 } dog=(21.96125, 31.38064) target=estate_roundup-023 goal=(18.93563, 33.46329) sheep=(25.93864, 33.41873)
fields-funnel-golden_hill.log: golden_hill_funnel_trial ticks=33000 pen=103 peak=105 stages={ 0: 89, 1: 6, 2: 35 } dog=(2.218629, -14.36957) target=golden_hill-003 goal=(4.371125, -15.40783) sheep=(6.114684, -17.28644)
fields-funnel-marsh_patrol.log: marsh_patrol_funnel_trial ticks=30000 pen=86 peak=88 stages={ 0: 90, 1: 50 } dog=(6.40626, 21.86772) target=marsh_patrol-062 goal=(2.721332, 21.28501) sheep=(2.760515, 18.76973)
fields-funnel-tess_grand_trial.log: tess_grand_trial_funnel_trial ticks=33000 pen=82 peak=82 stages={ 0: 152, 3: 6, 1: 2 } dog=(30.21012, -8.63465) target=tess_grand_trial-095 goal=(34.50256, 4.153425) sheep=(32.00324, 4.09519)
```

### persist
```
fields-persist-estate_roundup.log: estate_roundup_trial ticks=36000 pen=49 peak=49 stages={ 1: 56, 0: 64 } dog=(74.15949, 10.22729) target=estate_roundup-066 goal=(77.34178, 9.692287) sheep=(74.27501, 3.4)
fields-persist-marsh_patrol.log: marsh_patrol_trial ticks=21000 pen=34 peak=34 stages={ 0: 106, 1: 34 } dog=(3.57772, -0.488284) target=marsh_patrol-049 goal=(3.663455, -1.438766) sheep=(3.983923, -4.591086)
```

### long
```
fields-long-estate_roundup.log: estate_roundup_trial ticks=30000 pen=50 peak=53 stages={ 1: 119, 0: 1 } dog=(-12.06986, -8.246601) target=estate_roundup-025 goal=(-12.55947, -10.55523) sheep=(-12.49582, -13.71379)
fields-long-marsh_patrol.log: marsh_patrol_trial ticks=27000 pen=48 peak=48 stages={ 0: 24, 1: 116 } dog=(11.49222, -23.81778) target=marsh_patrol-098 goal=(10.267, -26.30996) sheep=(9.832392, -29.45012)
```

### retention
```
fields-retention-estate_roundup.log: estate_roundup_trial ticks=18000 pen=22 peak=22 stages={ 1: 99, 0: 21 } dog=(-22.10377, 5.79722) target=estate_roundup-093 goal=(-25.22627, 6.672379) sheep=(-21.64823, 12.70712)
fields-retention-marsh_patrol.log: marsh_patrol_trial ticks=18000 pen=9 peak=9 stages={ 1: 49, 0: 91 } dog=(3.603388, 5.82736) target=marsh_patrol-077 goal=(1.002731, 27.3042) sheep=(1.307605, 24.21923)
```

### wall
```
fields-wall-ditchside_gathering.log: ditchside_gathering_aligned_funnel_trial ticks=18000 pen=3 peak=3 stages={ 0: 76, 1: 56, 2: 18 } dog=(-4.213641, -27.0493) target=ditchside_gathering-098 goal=(-4.91519, 20.77958) sheep=(-4.965922, 17.67999)
fields-wall-estate_roundup.log: estate_roundup_aligned_funnel_trial ticks=18000 pen=32 peak=33 stages={ 0: 42, 1: 78 } dog=(-5.196731, -0.207857) target=estate_roundup-088 goal=(-7.294323, -0.902923) sheep=(-7.660361, -4.012015)
fields-wall-golden_hill.log: golden_hill_aligned_funnel_trial ticks=21000 pen=0 peak=1 stages={ 2: 23, 1: 46, 0: 61 } dog=(9.373088, -24.7141) target=golden_hill-017 goal=(50.79203, 35.79203) sheep=(48.6, 33.6)
fields-wall-marsh_patrol.log: marsh_patrol_aligned_funnel_trial ticks=12000 pen=15 peak=15 stages={ 0: 92, 1: 48 } dog=(11.63902, -14.82913) target=marsh_patrol-017 goal=(11.6057, -15.52687) sheep=(11.20248, -18.64086)
fields-wall-tess_grand_trial.log: tess_grand_trial_aligned_funnel_trial ticks=9000 pen=0 peak=0 stages={ 2: 9, 1: 23, 0: 127, 3: 1 } dog=(-14.96, 14.27827) target=tess_grand_trial-095 goal=(-15.0, 25.0) sheep=(-22.23414, 41.7375)
```

### stray
```
fields-stray-estate_roundup_compact_trial.log: estate_roundup_compact_trial ticks=12000 pen=25 peak=26 stages={ 1: 67, 0: 53 } dog=(2.82283, -1.7268) target=estate_roundup-071 goal=(2.416843, -2.882486) sheep=(1.213801, -5.805985)
fields-stray-estate_roundup_trial.log: estate_roundup_trial ticks=18000 pen=29 peak=30 stages={ 0: 20, 1: 100 } dog=(-10.34228, -11.06013) target=estate_roundup-039 goal=(-10.73906, 11.12682) sheep=(-10.82286, 8.027955)
fields-stray-golden_hill_compact_trial.log: golden_hill_compact_trial ticks=12000 pen=48 peak=50 stages={ 0: 94, 1: 23, 2: 13 } dog=(14.03789, -25.07043) target=golden_hill-070 goal=(13.60065, -27.50356) sheep=(13.06288, -30.63259)
fields-stray-tess_grand_trial_distributed_trial.log: tess_grand_trial_distributed_trial ticks=12000 pen=3 peak=3 stages={ 2: 15, 1: 22, 0: 121, 3: 2 } dog=(-4.427973, 5.287164) target=tess_grand_trial-030 goal=(-5.111328, 3.579537) sheep=(-4.567307, 0.479805)
```

### rounded
```
fields-rounded-ditchside_gathering_rounded_arc_straggler_fixture_trial.log: RESULT ditchside_gathering_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=22200 target_changes=1
fields-rounded-ditchside_gathering_rounded_side_join_straggler_fixture_trial.log: RESULT ditchside_gathering_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=22901 target_changes=1
fields-rounded-ditchside_gathering_rounded_wall_join_straggler_fixture_trial.log: RESULT ditchside_gathering_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=49744 target_changes=1
fields-rounded-estate_roundup_rounded_arc_straggler_fixture_trial.log: RESULT estate_roundup_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=21752 target_changes=1
fields-rounded-estate_roundup_rounded_side_join_straggler_fixture_trial.log: RESULT estate_roundup_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=20784 target_changes=1
fields-rounded-estate_roundup_rounded_wall_join_straggler_fixture_trial.log: RESULT estate_roundup_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=40764 target_changes=1
fields-rounded-golden_hill_rounded_arc_straggler_fixture_trial.log: RESULT golden_hill_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=24089 target_changes=1
fields-rounded-golden_hill_rounded_side_join_straggler_fixture_trial.log: RESULT golden_hill_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=20449 target_changes=1
fields-rounded-golden_hill_rounded_wall_join_straggler_fixture_trial.log: RESULT golden_hill_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=38807 target_changes=1
fields-rounded-marsh_patrol_rounded_arc_straggler_fixture_trial.log: RESULT marsh_patrol_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=21264 target_changes=1
fields-rounded-marsh_patrol_rounded_side_join_straggler_fixture_trial.log: RESULT marsh_patrol_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=24605 target_changes=1
fields-rounded-marsh_patrol_rounded_wall_join_straggler_fixture_trial.log: RESULT marsh_patrol_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=48102 target_changes=1
fields-rounded-tess_grand_trial_rounded_arc_straggler_fixture_trial.log: RESULT tess_grand_trial_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=30455 target_changes=1
fields-rounded-tess_grand_trial_rounded_side_join_straggler_fixture_trial.log: RESULT tess_grand_trial_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=38289 target_changes=1
fields-rounded-tess_grand_trial_rounded_wall_join_straggler_fixture_trial.log: tess_grand_trial_rounded_wall_join_straggler_fixture_trial ticks=15000 pen=0 peak=0 stages={ 0: 1 } dog=(-74.94058, 75.03656) target=tess_grand_trial-001 goal=(-80.62081, 73.13403) sheep=(-78.62364, 76.59977)
```

## Blender source asset audit
Blender 4.3.2 headless successfully imported gate, sheep, Tess and smock mill from the exact integrated checkout. This verifies importability and reported mesh/armature data only; no rendered visual review, animation assessment, or physical Android gameplay performed. No art modification.
ASSET_AUDIT {"name": "gate", "mesh_objects": 1, "vertices": 1848, "armatures": 0, "world_bbox_blender_xyz": [4.028, 0.182, 1.21]}
ASSET_AUDIT {"name": "sheep", "mesh_objects": 2, "vertices": 2698, "armatures": 1, "world_bbox_blender_xyz": [1.902, 2.0, 2.0]}
ASSET_AUDIT {"name": "tess", "mesh_objects": 2, "vertices": 12500, "armatures": 1, "world_bbox_blender_xyz": [1.902, 2.0, 2.0]}
ASSET_AUDIT {"name": "smock_mill", "mesh_objects": 1, "vertices": 2296, "armatures": 0, "world_bbox_blender_xyz": [15.221, 9.56, 20.41]}

## Confirmation: standard axis and bark corner pressure sweep

All five pinned within 45–49 ticks and remained pinned throughout 12,000 ticks (200 seconds), despite alternating accessible approach positions and normal bark input. Rounded obstacle mitigation 0/15 successful; reject it.

```
CORNER_PRESSURE ditchside_gathering_north_corner_straggler_fixture_trial pinned_at=49 recovered=false max_after_pin=0.61277455091476 final=(-81.6, 76.6)
CORNER_PRESSURE estate_roundup_north_corner_straggler_fixture_trial pinned_at=46 recovered=false max_after_pin=0.61445236206055 final=(-81.6, 76.6)
CORNER_PRESSURE golden_hill_north_corner_straggler_fixture_trial pinned_at=45 recovered=false max_after_pin=0.61932533979416 final=(-81.6, 76.6)
CORNER_PRESSURE marsh_patrol_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.60003978013992 final=(-81.6, 76.6)
CORNER_PRESSURE tess_grand_trial_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.61572742462158 final=(-81.6, 76.6)
```

```
RESULT ditchside_gathering_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=22200 target_changes=1
RESULT ditchside_gathering_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=22901 target_changes=1
RESULT ditchside_gathering_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=49744 target_changes=1
RESULT estate_roundup_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=21752 target_changes=1
RESULT estate_roundup_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=20784 target_changes=1
RESULT estate_roundup_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=40764 target_changes=1
RESULT golden_hill_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=24089 target_changes=1
RESULT golden_hill_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=20449 target_changes=1
RESULT golden_hill_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=38807 target_changes=1
RESULT marsh_patrol_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=21264 target_changes=1
RESULT marsh_patrol_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=24605 target_changes=1
RESULT marsh_patrol_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=48102 target_changes=1
RESULT tess_grand_trial_rounded_arc_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=30455 target_changes=1
RESULT tess_grand_trial_rounded_side_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=38289 target_changes=1
RESULT tess_grand_trial_rounded_wall_join_straggler_fixture_trial won=false sheep=0/1 peak=0 ticks=18000 events=0 ms=56507 target_changes=1
```

## Active campaign regression: corner vulnerability

All 15 active level definitions were independently copied to isolated one-sheep fixtures, using original geometry and a valid initial sheep/dog position near the NW corner. Actual axis and bark input (same probe) pushed every sheep to contact with both outer walls in 46–50 ticks. 15/15 failed to recover in 12,000 ticks. This demonstrates a general core recovery defect in shipped geometry, not failure of normal campaign routes.

```
CORNER_PRESSURE chalk_ridge_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.59680813550949 final=(-69.6, 59.6)
CORNER_PRESSURE downland_drive_active_north_corner_straggler_fixture_trial pinned_at=48 recovered=false max_after_pin=0.59444802999496 final=(-64.6, 54.6)
CORNER_PRESSURE first_paddock_active_north_corner_straggler_fixture_trial pinned_at=49 recovered=false max_after_pin=0.5969158411026 final=(-24.6, 22.1)
CORNER_PRESSURE hedge_bend_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.60607755184174 final=(-39.6, 32.6)
CORNER_PRESSURE hill_and_hollow_active_north_corner_straggler_fixture_trial pinned_at=46 recovered=false max_after_pin=0.5949250459671 final=(-59.6, 49.6)
CORNER_PRESSURE long_meadow_active_north_corner_straggler_fixture_trial pinned_at=48 recovered=false max_after_pin=0.60367673635483 final=(-47.6, 35.6)
CORNER_PRESSURE market_garden_active_north_corner_straggler_fixture_trial pinned_at=49 recovered=false max_after_pin=0.60428857803345 final=(-29.6, 26.6)
CORNER_PRESSURE meadow_gate_active_north_corner_straggler_fixture_trial pinned_at=48 recovered=false max_after_pin=0.60883218050003 final=(-34.6, 29.6)
CORNER_PRESSURE orchard_edge_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.61569261550903 final=(-41.6, 33.6)
CORNER_PRESSURE orchard_rows_active_north_corner_straggler_fixture_trial pinned_at=48 recovered=false max_after_pin=0.6189438700676 final=(-44.6, 37.6)
CORNER_PRESSURE orchard_sweep_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.61293345689774 final=(-55.6, 44.6)
CORNER_PRESSURE streamside_drive_active_north_corner_straggler_fixture_trial pinned_at=46 recovered=false max_after_pin=0.60231798887253 final=(-54.6, 45.6)
CORNER_PRESSURE the_turning_gate_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.61097609996796 final=(-49.6, 41.6)
CORNER_PRESSURE three_gate_trial_active_north_corner_straggler_fixture_trial pinned_at=47 recovered=false max_after_pin=0.60843974351883 final=(-74.6, 64.6)
CORNER_PRESSURE valley_gathering_active_north_corner_straggler_fixture_trial pinned_at=50 recovered=false max_after_pin=0.59763807058334 final=(-51.6, 41.6)
```

Full normal touch campaign regression in progress; current snapshot:
```
TOUCH first_paddock results 6 / 6 saved { "first_paddock": 3 }
TOUCH market_garden results 10 / 10 saved { "first_paddock": 3, "market_garden": 2 }
TOUCH meadow_gate results 14 / 14 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2 }
TOUCH hedge_bend results 18 / 18 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2 }
TOUCH orchard_edge results 22 / 22 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2 }
TOUCH long_meadow results 26 / 26 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2 }
```

## BREAKTHROUGH — Estate Roundup physical completion

Exact aligned start candidate, original geometry/120 sheep/gates. Retention-aware driver kept already-crossed groups deeper rather than abandoning them at the threshold. Only ordinary Flock.step dog axis and sprint; no state writes. 45,283 physics ticks (754.72s), one actual victory event. Full scene touch/profile verification started in separate disposable checkout, not yet complete. Previous 16 jobs are explicitly preseeded for unlock test only. No promotion.

```
RESULT estate_roundup_trial won=true sheep=120/120 peak=120 ticks=45283 events=1 ms=546758 target_changes=35
```
