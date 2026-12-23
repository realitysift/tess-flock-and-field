# TF-05 — interactive runner restoration and corner regression

Exact integrated source: c0fd54057f12804f93afd537635cdb77c08ad90a. Godot 4.8.stable.official.6b1d9928d Linux headless, clean disposable checkout/import. Git read securely restored with explicit CA bundle. QA files copied from exact 70d002cbacfaaceb1fa82cc1ab68f4465c2d173c.

## Fresh latest-engine evidence
20/20 isolated corner follow-through runs exit 0, all RECOVERED. 48/48 future pair/trio mirrored cases exit 0, 120 individual sheep verdicts: 72 RECOVERED, 48 PREVENTED. All exercised and sustained. No active content or engine changes.

```
0 woodland_margin 2 0
0 woodland_margin 2 1
0 woodland_margin 2 2
0 woodland_margin 3 1
0 woodland_margin 3 0
0 woodland_margin 3 2
0 woodland_margin 2 3
0 estate_roundup 2 0
0 estate_roundup 2 1
0 woodland_margin 3 3
0 estate_roundup 3 0
0 estate_roundup 3 1
0 estate_roundup 2 2
0 estate_roundup 3 2
0 estate_roundup 2 3
0 golden_hill 2 0
0 estate_roundup 3 3
0 golden_hill 3 0
0 golden_hill 2 1
0 golden_hill 2 2
0 golden_hill 2 3
0 golden_hill 3 2
0 golden_hill 3 1
0 marsh_patrol 2 0
0 golden_hill 3 3
0 marsh_patrol 3 0
0 marsh_patrol 2 2
0 marsh_patrol 2 1
0 marsh_patrol 3 1
0 marsh_patrol 2 3
0 marsh_patrol 3 2
0 ditchside_gathering 2 0
0 marsh_patrol 3 3
0 ditchside_gathering 2 1
0 ditchside_gathering 3 0
0 ditchside_gathering 3 1
0 ditchside_gathering 2 2
0 ditchside_gathering 2 3
0 ditchside_gathering 3 2
0 tess_grand_trial 2 0
0 ditchside_gathering 3 3
0 tess_grand_trial 2 1
0 tess_grand_trial 3 0
0 tess_grand_trial 2 2
0 tess_grand_trial 2 3
0 tess_grand_trial 3 1
0 tess_grand_trial 3 2
0 tess_grand_trial 3 3
0 first_paddock_active_north_corner_straggler_fixture_trial
0 downland_drive_active_north_corner_straggler_fixture_trial
0 ditchside_gathering_north_corner_straggler_fixture_trial
0 chalk_ridge_active_north_corner_straggler_fixture_trial
0 golden_hill_north_corner_straggler_fixture_trial
0 estate_roundup_north_corner_straggler_fixture_trial
0 hedge_bend_active_north_corner_straggler_fixture_trial
0 hill_and_hollow_active_north_corner_straggler_fixture_trial
0 long_meadow_active_north_corner_straggler_fixture_trial
0 meadow_gate_active_north_corner_straggler_fixture_trial
0 marsh_patrol_north_corner_straggler_fixture_trial
0 market_garden_active_north_corner_straggler_fixture_trial
0 orchard_edge_active_north_corner_straggler_fixture_trial
0 orchard_rows_active_north_corner_straggler_fixture_trial
0 streamside_drive_active_north_corner_straggler_fixture_trial
0 the_turning_gate_active_north_corner_straggler_fixture_trial
0 orchard_sweep_active_north_corner_straggler_fixture_trial
0 tess_grand_trial_north_corner_straggler_fixture_trial
0 three_gate_trial_active_north_corner_straggler_fixture_trial
0 valley_gathering_active_north_corner_straggler_fixture_trial
```

## Recovered prior interactive logs (old engine c6e34d55, NOT latest runtime)

Actual original campaign touch replay completed 15/15 and reloaded all 15; Estate aligned candidate actual results/save/next progression succeeded (previous 16 prerequisite scores seeded for that test only). Golden compact and Marsh aligned funnel also have real input-only physical wins, but Golden distributed spawn HUD mismatch remains unresolved. No promotion or visual/device claim.

```
TOUCH first_paddock results 6 / 6 saved { "first_paddock": 3 }
TOUCH market_garden results 10 / 10 saved { "first_paddock": 3, "market_garden": 2 }
TOUCH meadow_gate results 14 / 14 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2 }
TOUCH hedge_bend results 18 / 18 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2 }
TOUCH orchard_edge results 22 / 22 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2 }
TOUCH long_meadow results 26 / 26 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2 }
TOUCH orchard_rows results 32 / 32 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2 }
TOUCH the_turning_gate results 38 / 38 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2 }
TOUCH orchard_sweep results 46 / 46 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2 }
TOUCH valley_gathering results 54 / 54 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2 }
TOUCH streamside_drive results 62 / 62 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2, "streamside_drive": 2 }
TOUCH hill_and_hollow results 70 / 70 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2, "streamside_drive": 2, "hill_and_hollow": 2 }
TOUCH downland_drive results 80 / 80 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2, "streamside_drive": 2, "hill_and_hollow": 2, "downland_drive": 2 }
TOUCH chalk_ridge results 90 / 90 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2, "streamside_drive": 2, "hill_and_hollow": 2, "downland_drive": 2, "chalk_ridge": 2 }
TOUCH three_gate_trial summary 100 / 100 saved { "first_paddock": 3, "market_garden": 2, "meadow_gate": 2, "hedge_bend": 2, "orchard_edge": 2, "long_meadow": 2, "orchard_rows": 2, "the_turning_gate": 2, "orchard_sweep": 2, "valley_gathering": 2, "streamside_drive": 2, "hill_and_hollow": 2, "downland_drive": 2, "chalk_ridge": 2, "three_gate_trial": 2 }
CAMPAIGN 15 reloaded 15
Fields screen results job estate_roundup ticks 55627 distance 4053.04520247827
ESTATE UI RESULT true pen 120 screen results saved true next true
RESULT estate_roundup_trial won=true sheep=120/120 peak=120 ticks=45283 events=1 ms=546758 target_changes=35
RESULT marsh_patrol_aligned_funnel_trial won=true sheep=140/140 peak=140 ticks=56427 events=1 ms=753413 target_changes=74
RESULT estate_roundup_trial won=true sheep=120/120 peak=120 ticks=48316 events=1 ms=516183 target_changes=151
RESULT golden_hill_compact_trial won=true sheep=130/130 peak=130 ticks=43942 events=1 ms=719389 target_changes=135
```

Latest full flock route reruns started; no new wins claimed until output completes.
