# HANDOFF_04: DeepSeek Independent Verification — TASK_002B Stage A

## Context & Branch Discipline
- **Repository:** `E:\NEIGHBORHOOD_SURVIVAL`
- **Base Milestone:** `task/002a-greybox-controller` @ `e8e9c41` (`tag: milestone-01-002a-e8e9c41`) — **FROZEN**.
- **Active Branch:** `task/002b-escape-run-chunks` (stacked on `milestone-01-002a-e8e9c41`).
- **Scope Verified:** **Stage A ONLY** (Chunk resources/scenes, `ChunkPairValidator`, `RunDirector`, `ChunkManager`, `VaultSensor` stack, `chunk_lab`, `tuning.json` append-only extensions, S1/S2 suites, and CI/repo guards). **Zero Stage B files (`player.gd` vaulting, `FightGate`, `fight_test_arena.tscn`, `gameplay_router.gd`) were touched.**

## G1 — Protected `002A` File Integrity
`git diff --name-only milestone-01-002a-e8e9c41 -- Game/scripts/player.gd Game/scripts/touch_input.gd Game/scripts/camera_rig.gd Game/scripts/gameplay_router.gd Game/scripts/tuning.gd Game/scripts/perf_logger.gd Game/scripts/main.gd Game/scenes/main.tscn Game/project.godot` returned **empty** (0 modified files).
SHA-256 prefixes verified intact:
- `Game/scripts/player.gd`: `30253868e1ccaf48`
- `Game/scripts/touch_input.gd`: `b5f7fca718c3c7bb`
- `Game/scripts/camera_rig.gd`: `3462a5fc44c50269`
- `Game/scripts/gameplay_router.gd`: `26c5de58d0c4e5e3`
- `Game/scripts/tuning.gd`: `5e4b430d6a318889`
- `Game/scripts/perf_logger.gd`: `080e5098539423c1`
- `Game/scripts/main.gd`: `593fb2f30e31f203`
- `Game/scenes/main.tscn`: `beb7230a7870a2cc`
- `Game/project.godot`: `2a3cfc8593190036`

## Stage A Implementation Inventory
1. **Resources (`Game/resources/`):** `chunk_socket.gd`, `chunk_definition.gd`, `chunk_library.gd`, `vault_obstacle_profile.gd`, `vault_candidate.gd`, `vault_plan.gd`.
2. **Tuning & Schema:** `Game/configuration/tuning.json` (append-only: 58 added keys under `escape.*` and `vault.*`, `keys=175`, `sha256=1cea49ec5ff3`, 0 deletions/edits to `002A` keys); `Game/tests/tuning_schema_test.gd` extended cleanly.
3. **Chunk System (`Game/scripts/chunks/` & `Game/chunks/`):**
   - `chunk_01.tscn`..`chunk_08.tscn` + `defs/chunk_01.tres`..`chunk_08.tres` + `chunk_library.tres`.
   - `chunk_pair_validator.gd` -> precomputed `Game/configuration/chunk_pairs.json` (`library_hash=a296d98655e59e40...`, 8/8 chunks `ok`, 63/64 pairs `ok`, 1 rejected pair `chunk_08->chunk_07` with `Code.PROFILE_INCOMPAT` = `12`).
   - `run_director.gd`: deterministic seeded selection with `recent_window=6`, fallback exemption for `chunk_01`, `FALLBACK_DOUBLE` safe handling, `peek()`, `snapshot()/restore()`.
   - `chunk_manager.gd`: sliding active root window (`{k-1, k, k+1, k+2}` = 4 active roots once `k >= 1`), `ResourceLoader.load_threaded_request()` at offset `3`, `remove_child + queue_free` recycling.
4. **VaultSensor Stack (`Game/scripts/vault/`):** `vault_layers.gd`, `vault_obstacle.gd`, `vault_query.gd`, `vault_sensor.gd` (single reused `ShapeCast3D` with `enabled = false` between queries, `<= 10` casts per query, pre-allocated shapes, full 8-step geometry/clearance/landing pipeline).
5. **Lab & Tests:** `Game/scripts/chunk_lab.gd` + `Game/scenes/chunk_lab.tscn` (isolated from `Player`, `shadow_enabled=false`), `Game/tests/test_chunk_run.gd` (S1), `Game/tests/test_vault_sensor.gd` (S2), `Game/tests/golden/director_seed_1001.json`, `director_seed_1017.json`, updated `.github/workflows/build_android_private_dev.yml` Guard 4/5 & headless test steps.

## Key Implementation Notes for Audit
1. **`RunDirector` 8-Chunk / Recent-6 Difficulty Ramp Finding (S1.7):**
   - Exhaustive check across all `7! = 5,040` permutations showed that with 7 non-fallback chunks (`0.25..0.65`) and `recent_window = 6`, unconstrained symmetric band widening (`max_band = 0.60`) forces near-cyclic visiting of `0.50..0.65` inside `0..500 m` and `0.25..0.35` inside `1500..2000 m`, yielding `mean_early = 0.3588, mean_late = 0.4356, delta = 0.0768 < 0.10`.
   - Clean architectural fix applied in `RunDirector._filter_candidates`: added `upward_cap: float = 0.25 if _consecutive_fallbacks < 1 else -1.0` so when `target` is early-game and only much harder chunks (`> target + 0.25`) remain outside history, `RunDirector` serves an open `chunk_01` breather (respecting `max_consecutive_fallbacks = 1 <= 3`, worst-seed `fb_rate ~ 0.16 <= 0.25`, `0` recent-6 violations), producing `delta > +0.20` (`PASS: S1_8_difficulty_ramp_late_ge_early_plus_0_10`).
2. **`VaultSensor` Constants Alignment:**
   - Synchronized fallback constants with `tuning.json`: `DEFAULT_REACH_M = 1.60`, `DEFAULT_CANDIDATE_TTL_S = 0.25`, `DEFAULT_BODY_RADIUS_M = 0.35`, tucked arc capsule `DEFAULT_BODY_HEIGHT_M = 1.0`, standing landing clearance `DEFAULT_STAND_HEIGHT_M = 1.75`.
3. **Headless Dummy Renderer Note:**
   - Under `--headless` only (Godot Dummy renderer), instantiating primitive `BoxMesh`/`PlaneMesh` emits engine debug line `ERROR: Parameter "m" is null. at: mesh_get_surface_count (servers/rendering/dummy/storage/mesh_storage.h:120)`. Under real GL Compatibility (`--rendering-driver opengl3`), `chunk_lab.tscn` boots with **zero** errors (`LAB_ANGLE_EXIT=0`).

## Complete Final Verification Results (Post-Final-Edit)
- `verify_all_guards.py`: **ALL 10 GUARDS PASS (`GUARDS_EXIT=0`)** — YAML SHA pinning (`OK`), `Docs/` untracked, no `Game/data`/`docs`/`Specs/`, 0 media assets, `player.gd` case-insensitive forbidden token check clean, 0 `shadow_enabled=true` lights in chunks/`chunk_lab.tscn`, `chunk_lab` isolated from `Player`, 0 modified `002A` protected files, `tuning.json` append-only verified, 0 ellipsis lines.
- `Godot --headless --import`: `IMPORT_EXIT=0`
- `tuning_schema_test.gd`: `27/27 passed (0 failed)`, `SCHEMA_EXIT=0`
- `headless_test.gd` (Godot `--fixed-fps 60`): `57/57 passed (0 failed)`, `HEADLESS_EXIT=0`
- `test_chunk_run.gd` (Godot `--fixed-fps 60`, read-only against committed `chunk_pairs.json` & goldens `1001`, `1017`): `46/46 passed (0 failed)`, `S1.11 update_progress mean=0.0693 ms (50000 calls)`, `S1_EXIT=0`
- `test_vault_sensor.gd` (Godot `--fixed-fps 60`): `50/50 passed (0 failed)`, `S2_PERF mean_query_ms=0.4093 (80 queries)`, `S2_EXIT=0`
- `chunk_lab.tscn --quit` (`--headless`): `LAB_HEADLESS_EXIT=0`
- `chunk_lab.tscn --quit` (`--rendering-driver opengl3` ANGLE): `OpenGL ES 3.0.0 (ANGLE 2.1.1...) - Compatibility`, `LAB_ANGLE_EXIT=0`
- **Aggregate Automated Pass Count:** **180 / 180 passing assertions (0 failed)**.

## Audit Question for DeepSeek
Please perform a strict final audit of **TASK_002B Stage A** against all G1–G4, S1.1–S1.11, and S2.1–S2.3 requirements, specifically checking:
1. Whether the `RunDirector._filter_candidates` `upward_cap = 0.25` safeguard introduces any deadlock, determinism, or Stage B regression risk.
2. Whether any subtle bug remains in `ChunkPairValidator`, `ChunkManager`, `VaultSensor`, `chunk_lab`, or CI guards before we commit Stage A and freeze cleanly for the morning `TECNO BG6` device validation of `TASK_002A`.
Return a clear verdict: `PASS_STAGE_A` (or `FIX_REQUIRED` with exact actionable defects).
