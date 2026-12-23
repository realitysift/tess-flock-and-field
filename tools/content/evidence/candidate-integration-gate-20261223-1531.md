# TF-08 — fail-closed candidate integration gate

Exact current main 69df8567c41be138298ba0c14206b337b8b0a171. No active content changes from c0fd540, no production modifications. Current engine ignores initial_stage, so do not promote distributed-start candidates.

## Completion evidence (isolated candidates)
Original active campaign c0fd540 replay completed 15/15 with 15 persisted results reloaded. Last two candidates on 0cbfcba sustained dwell, no state writes:
```
CAMPAIGN 15 reloaded 15
RESULT estate_roundup_trial won=true sheep=120/120 peak=120 ticks=45283 events=1 ms=144303 target_changes=35
RESULT golden_hill_compact_trial won=true sheep=130/130 peak=130 ticks=43942 events=1 ms=182590 target_changes=135
RESULT marsh_patrol_aligned_funnel_trial won=true sheep=140/140 peak=140 ticks=56427 events=1 ms=185774 target_changes=74
RESULT ditchside_gathering_compact_trial won=true sheep=150/150 peak=150 ticks=35960 events=1 ms=154163 target_changes=50
RESULT tess_grand_trial_distributed_trial won=true sheep=160/160 peak=160 ticks=50564 events=1 ms=219240 target_changes=81
```

Woodland previous main c6e34d55 actual scene win; Estate previous full actual scene save and unlock. Golden, Marsh, Ditchside, Grand still require full-scene save/progression on agreed final candidate bytes. Physics wins do not authorize promotion.

## Authored-stage static validation
tools/content/fixtures/alternatives/golden_hill_authored_stage_trial.json {0: 44, 1: 43, 2: 43}
tools/content/fixtures/alternatives/ditchside_gathering_authored_stage_trial.json {0: 50, 1: 50, 2: 50}
tools/content/fixtures/alternatives/tess_grand_trial_authored_stage_trial.json {0: 40, 1: 40, 2: 40, 3: 40}

All six geometry/static checks passed (810 sheep). 12/12 deliberately invalid stage cases rejected. Two new fixture files differ from respective winning candidates only by test ID and per-sheep initial_stage. Actual simulation setup/retry check on current main correctly exposes missing support:
```
AUTHORED_STAGE ditchside_gathering_authored_stage_trial retry=0 expected=100 actual=0 pen=0 victory=false valid=false
AUTHORED_STAGE ditchside_gathering_authored_stage_trial retry=1 expected=100 actual=0 pen=0 victory=false valid=false
AUTHORED_STAGE golden_hill_authored_stage_trial retry=0 expected=86 actual=0 pen=0 victory=false valid=false
AUTHORED_STAGE golden_hill_authored_stage_trial retry=1 expected=86 actual=0 pen=0 victory=false valid=false
AUTHORED_STAGE tess_grand_trial_authored_stage_trial retry=0 expected=120 actual=0 pen=0 victory=false valid=false
AUTHORED_STAGE tess_grand_trial_authored_stage_trial retry=1 expected=120 actual=0 pen=0 victory=false valid=false
```

Release gates: require lead-owned stage initialization (no pen occupancy or victory preseed), reverse/re-entry crossing checks, actual HUD counts, all six latest full scene results/save/next/retry, entire 21-job fresh progression, physical Android/visual/performance review by lead. Preserve original 15 and last verified APK. No production merge or public APK.
