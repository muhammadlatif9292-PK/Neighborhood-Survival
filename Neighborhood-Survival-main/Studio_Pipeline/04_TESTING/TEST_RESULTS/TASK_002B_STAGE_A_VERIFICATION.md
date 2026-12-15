# VERIFICATION REPORT: TASK_002B Stage A (`task/002b-escape-run-chunks`)

- **Date:** `2026-12-08`
- **Branch:** `task/002b-escape-run-chunks` (stacked directly on frozen `milestone-01-002a-e8e9c41`)
- **Stage Scope:** Stage A ONLY (Chunk resources/scenes, `ChunkPairValidator`, `RunDirector`, `ChunkManager`, `VaultSensor` stack, `chunk_lab`, S1 & S2 automated test suites, and CI/repo guards). Stage B (`player.gd` vaulting, `FightGate`, `fight_test_arena.tscn`) remains strictly deferred pending morning `TECNO BG6` device validation of `TASK_002A`.
- **Independent Audit Verdict:** **`PASS_STAGE_A`** (`DeepSeek DeepThink`, see `Studio_Pipeline/02_TASKS/TASK_002B_ESCAPE_RUN_CHUNKS/RESPONSE_04_DEEPSEEK_VERIFICATION.md`)

---

## 1. Automated Test & Build Results (Re-Run Post-Final-Edit)

| Check | Command Scope | Outcome | Key Observed Metrics |
| :--- | :--- | :--- | :--- |
| **Repo & Decoupling Guards** | `verify_all_guards.py` (10 checks) | `GUARDS_EXIT=0` (`10/10 PASS`) | YAML SHAs pinned; `Docs/` untracked; 0 media binaries in `Game/`; `player.gd` clean; 0 `shadow_enabled=true` in chunks/`chunk_lab.tscn`; `chunk_lab` free of `Player`; 0 protected `002A` diffs; `tuning.json` append-only (`175` keys); 0 ellipsis stubs |
| **Godot Headless Import** | `--headless --path Game --import` | `IMPORT_EXIT=0` | Clean resource & class script import |
| **Tuning Schema Suite** | `-s res://tests/tuning_schema_test.gd` | `27/27 passed (0 failed)`, `SCHEMA_EXIT=0` | `TUNING_OK schema=2 keys=175 sha256=1cea49ec5ff3` |
| **002A Controller Suite** | `--fixed-fps 60 -s res://tests/headless_test.gd` | `57/57 passed (0 failed)`, `HEADLESS_EXIT=0` | `SWIPE_TEST_SUMMARY passed=50/50`, `PERF_RELOAD_FINISH delta_orphans=0` |
| **Chunk Run Suite (S1)** | `--fixed-fps 60 -s res://tests/test_chunk_run.gd` | `46/46 passed (0 failed)`, `S1_EXIT=0` | `chunk_pairs.json` `63/64` OK (`chunk_08->chunk_07` rejected `Code.PROFILE_INCOMPAT=12`); all 8 synthetic fixtures rejected with exact codes; 50 seeds (`1001..1050`) + `0.18 m` fine steps; golden seeds `1001` & `1017` match; `0` orphans; `update_progress mean=0.0693 ms` |
| **Vault Sensor Suite (S2)** | `--fixed-fps 60 -s res://tests/test_vault_sensor.gd` | `50/50 passed (0 failed)`, `S2_EXIT=0` | `V01..V20` valid + `<= 2 cm` landing accuracy; `I01..I20` exact rejection codes; 2nd pass bit-identical; `<= 10` casts & `ShapeCast3D.enabled=false`; `0` orphans; `mean_query_ms=0.4093 ms` (80 queries) |
| **ChunkLab Headless Boot** | `--headless --path Game res://scenes/chunk_lab.tscn --quit` | `LAB_HEADLESS_EXIT=0` | Standalone chunk bench initializes without `Player` |
| **ChunkLab ANGLE GL Boot** | `--rendering-driver opengl3 --path Game res://scenes/chunk_lab.tscn --quit` | `LAB_ANGLE_EXIT=0` | `OpenGL ES 3.0.0 (ANGLE 2.1.1...) - Compatibility`; 0 renderer errors |

- **Aggregate Automated Pass Count:** **`180 / 180` passing assertions (`0` failed)**.

---

## 2. G1 Protected `TASK_002A` Integrity Proof

Command run:
`git diff --name-only milestone-01-002a-e8e9c41 -- Game/scripts/player.gd Game/scripts/touch_input.gd Game/scripts/camera_rig.gd Game/scripts/gameplay_router.gd Game/scripts/tuning.gd Game/scripts/perf_logger.gd Game/scripts/main.gd Game/scenes/main.tscn Game/project.godot` -> **EMPTY** (zero modified protected files).

SHA-256 prefixes (first 16 hex chars) verified intact:
- `Game/scripts/player.gd`: `30253868e1ccaf48`
- `Game/scripts/touch_input.gd`: `b5f7fca718c3c7bb`
- `Game/scripts/camera_rig.gd`: `3462a5fc44c50269`
- `Game/scripts/gameplay_router.gd`: `26c5de58d0c4e5e3`
- `Game/scripts/tuning.gd`: `5e4b430d6a318889`
- `Game/scripts/perf_logger.gd`: `080e5098539423c1`
- `Game/scripts/main.gd`: `593fb2f30e31f203`
- `Game/scenes/main.tscn`: `beb7230a7870a2cc`
- `Game/project.godot`: `2a3cfc8593190036`

---

## 3. Notable Engineering Decisions & Observations
1. **`RunDirector` Early Difficulty Overshoot Cap (`upward_cap = 0.25`):** Combinatorial simulation over `7! = 5,040` permutations showed that 7 non-fallback chunks (`0.25..0.65`) paired with `recent_window = 6` and symmetric widening up to `0.60` constrained `late - early` to `0.0768 < 0.10`. Capping upward difficulty overshoot to `0.25` while `_consecutive_fallbacks < 1` routes early distance spikes cleanly to `chunk_01` breathers without stall or >1 consecutive fallback, preserving `recent-6` no-repeat (`0` violations), worst-seed fallback rate `<= 0.17`, and `delta > +0.20`.
2. **`VaultSensor` Default Constant Synchronization:** Aligned standalone fallback defaults (`DEFAULT_REACH_M=1.60`, `DEFAULT_CANDIDATE_TTL_S=0.25`, `DEFAULT_BODY_RADIUS_M=0.35`, tucked arc `DEFAULT_BODY_HEIGHT_M=1.0`, standing landing clearance `DEFAULT_STAND_HEIGHT_M=1.75`) with `tuning.json`.
3. **Headless Dummy Renderer Note:** Only Godot's `--headless` dummy renderer emits `mesh_get_surface_count: Parameter "m" is null` on primitive meshes; real GL Compatibility execution (`--rendering-driver opengl3`) boots `chunk_lab.tscn` cleanly with zero errors.
4. **Physical Phone Gate:** `TECNO BG6` real-device testing of frozen `TASK_002A` (`e8e9c41`) + morning `verify_002a_device.ps1` harness remains required before unlocking `TASK_002B Stage B`.
