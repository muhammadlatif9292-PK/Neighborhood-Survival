# TASK_002B_AUDITED_SPEC — Escape Run Foundation (Stage A Overnight)

- **Branch:** `task/002b-escape-run-chunks` (stacked above frozen tag `milestone-01-002a-e8e9c41` @ `e8e9c41`)
- **Authority Inputs:** Claude `RESPONSE_02_CLAUDE_SPECIFICATION.md` + DeepSeek `RESPONSE_03_DEEPSEEK_AUDIT.md` (all 5 fixes integrated) + ChatGPT `RESPONSE_00_CHATGPT_OVERNIGHT_PLAN.md`

---

## 1. Non-Negotiable Stage A Boundaries
1. **Zero Modifications to Frozen `002A` Core:**
   - Do **NOT** modify `Game/scripts/player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `tuning.gd`, `perf_logger.gd`, `main.gd`, `scenes/main.tscn`, or `project.godot`. Their SHA-256 hashes MUST match `milestone-01-002a-e8e9c41`.
2. **Additive Only Config (`tuning.json`):**
   - Append `escape.chunks.*`, `escape.validator.*`, `escape.director.*`, `escape.fight.*`, and `vault.*` with full `{value, [min, max], unit, source, status: "TEST"}` provenance without reordering or deleting any existing `002A` key.
   - `tuning.gd` ALREADY validates all numeric bounds, strings, bools, and `"status": "TEST"` cleanly without edits.
3. **Primitives & Mali-G57 Budgets:**
   - Strictly `BoxMesh` and `BoxShape3D` (`>= 0.5 m` minimum collider thickness; no external art; `<= 18 MeshInstance3D` and `<= 1000` triangles per chunk; `shadow_enabled = false` / zero shadow lights).
4. **Stage B Strictly Deferred:**
   - Player deterministic `VAULTING` (`move_and_collide(motion, false, 0.01, true, 4)`), `GameplayRouter` vault/Fight wiring, `fight_test_arena.tscn`, and `DebugOverlay` `FIGHT` button stay cleanly in `Stage B` pending morning `TECNO BG6` acceptance.

---

## 2. Stage A Micro-Batch Plan (Gemini `Neon High`)
- **Batch A1 (6 Resource Classes):** `ChunkSocket`, `ChunkDefinition`, `ChunkLibrary`, `VaultObstacleProfile`, `VaultCandidate`, `VaultPlan`.
- **Batch A2 (`tuning.json` + Schema Test):** Additive `escape.*` & `vault.*` entries + `tuning_schema_test.gd` key validation checks.
- **Batch A3 (`ChunkPairValidator`):** Coroutine socket/width/corridor/9x21-floor/seam-clearance/visibility/hazard/budget validator + `PairMatrix` JSON hash guard + `await get_tree().physics_frame` before physics queries.
- **Batch A4a & A4b (`chunk_01..08` + `defs` + `chunk_library.tres`):** 8 authored greybox primitive chunks (`40–56 m`, `<= 18` meshes, `<= 1000` tris, `0.5 m` colliders, `chunk_07` head & `chunk_08` tail hazards yielding `63 OK / 1 rejected PROFILE_INCOMPAT`).
- **Batch A5 (`RunDirector` & `ChunkManager` + `test_chunk_run.gd`):** Deterministic RNG, recent-6 exempt `chunk_01` fallback with `FALLBACK_DOUBLE` safe logging, 4-root window `{k-1, k, k+1, k+2}`, `load_threaded_request()`, deferred `queue_free()` frame flush, golden seed generation (`1001`, `1017`), `50`-seed `2,000 m` automated suite.
- **Batch A6 (`VaultSensor` Stack + `test_vault_sensor.gd`):** `VaultLayers`, `VaultObstacle`, `VaultQuery`, `VaultSensor` (`enabled=false`, single reused `ShapeCast3D`, `<= 10` casts, `await physics_frame`), and all `20` valid + `20` invalid test scenarios.
- **Batch A7 (`chunk_lab.tscn/.gd` + Guard Update):** Visual dummy-mover harness (`no Player`), ANGLE boot check, updated CI/`verify_all_guards.py` grep guards.
