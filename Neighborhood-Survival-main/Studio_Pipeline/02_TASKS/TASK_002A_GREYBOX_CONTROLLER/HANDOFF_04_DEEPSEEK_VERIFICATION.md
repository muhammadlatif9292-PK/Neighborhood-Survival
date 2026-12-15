# HANDOFF 04 — DeepSeek Independent Verification Request (`TASK_002A v2`)

**Role:** DeepSeek Reasoner (Independent Auditor & Adversarial Verifier)  
**Target Branch:** `task/002a-greybox-controller`  
**Previous Stage Verdict:** `REVISE_SPEC` -> Reconciled into `TASK_002A_AUDITED_SPEC.md` -> Built via Gemini 4 Neon High Micro-Batches A–G + Local Godot 4.3 Fixes

---

## 1. Delivered Artifact Inventory (`22` Deliverables Verified)

1. `Game/project.godot` (1612x720, `GL Compatibility`, `canvas_items`/`expand`, `physics_ticks_per_second=60`, `Tuning` + `Perf` autoloads)
2. `Game/configuration/tuning.json` (`schema_version=2`, 117 keys with `value/min/max/unit/source/status`)
3. `Game/resources/camera_profile.gd`, `Game/resources/movement_constraint.gd` (`use_lateral_bounds=false` default)
4. `Game/scripts/tuning.gd` (449 lines, schema 2 validator, metadata queries, legacy `camera.*` fallback, `TUNING_OK`)
5. `Game/scripts/player.gd` (600 lines, strictly decoupled: zero `TouchInput|CameraRig|Camera3D|weapon|chunk|hitbox|hurtbox|damage|enemy|zombie|inventory|"combat"` strings)
6. `Game/scripts/camera_rig.gd` (smooth field blending, `FOLLOW/FIXED` yaw, `look_ahead_distance` active in `ESCAPE`, normalized `get_look_ray`)
7. `Game/scripts/touch_input.gd` (two-thumb pointer IDs, DPI-aware floating stick, 4-direction swipe detector + `camera_look` gated behind `touch.look_channel_enabled=false`, safe `NOTIFICATION_APPLICATION_FOCUS_OUT` / `clear_all_touches`)
8. `Game/scripts/gameplay_router.gd` (ONLY mediator; dynamically sets/restores `YawMode` + `MovementConstraint(half_width=7.0)` on `ESCAPE` entry/exit)
9. `Game/scripts/perf_logger.gd` (`Perf` autoload surviving reload, `PERF_USERDIR`, CSV + summary, `-1.0` safe `sys_available_mb` fallback)
10. `Game/scripts/safe_area_layout.gd`, `Game/scripts/build_info.gd`, `Game/scripts/debug_overlay.gd` (native root `CanvasLayer` buttons `>= 96x96 px`, 8dp cutout margin, `[720, 576, 432, 324]` RES cycling without double-scaling, `PRIVATE_DEV` watermark)
11. `Game/scripts/swipe_test.gd`, `Game/scripts/main.gd`, `Game/scenes/player.tscn` (`PlayerVisual` slot), `Game/scenes/main.tscn` (`>= 0.5m` walls + clear `±7m` escape corridor)
12. `Game/tests/tuning_schema_test.gd` (27 assertions), `Game/tests/headless_test.gd` (57 assertions, SceneTree autoload lookups via `root.get_node_or_null`)
13. `Game/export_presets.cfg`, `.github/workflows/build_android_private_dev.yml`, `.gitignore`

---

## 2. Issues Found & Fixed During Local Verification

1. **`SubViewportContainer.stretch` Warning & Size Lock (`main.gd`, `main.tscn`):**
   - Godot 4.3 emitted `Can't change the size of a SubViewport with a SubViewportContainer parent that has stretch enabled`. Changed `stretch=false` and dynamically sized `_vp_container.size = target_size` with `_vp_container.scale = win_size / Vector2(target_size)`. Eliminated the warning in both headless and ANGLE while preserving exact `_subviewport.size` presets (`1290x576`, `1612x720`, `967x432`, `725x324`).
2. **Test Spawn Collision in `headless_test.gd`:**
   - Initial sprint checks (`22_player_state_sprinting_at_full_intent`, `23_player_state_sliding_preempts_sprint`) spawned at `(0, 0.1, 14)` and ran `-Z` straight into `DodgePillar3` at `(0, 1.5, 9)`. Updated those 3 test teleport points to `(0, 0.1, 3)` (clear corridor lane). All 57/57 assertions now pass.
3. **CI Headless Android Hardening (`.github/workflows/build_android_private_dev.yml` & `export_presets.cfg`):**
   - Changed Godot 4.3 env override to `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD`, wrote flush-left `editor_settings-4.3.tres` via `printf` and `build_info.json` via single-line Python, avoided Java keyword `.private` (`com.neighborhood.survival.privatedev`), and targeted sensitive Android permissions rather than failing on AndroidX metadata.

---

## 3. Observed Local Verification Results (Zero Mocked Runs)

- `verify_all_guards.py`: **PASS** (`YAML OK`, all 4 `actions/*@v4` SHAs verified, `git ls-files Docs/` empty, zero forbidden dirs, zero binary media in `Game/`, zero forbidden identifiers in `player.gd`, zero `...` placeholders)
- `Godot_v4.3-stable_win64_console.exe --headless --path Game --import`: **EXIT 0**
- `Godot_v4.3-stable_win64_console.exe --headless --path Game -s res://tests/tuning_schema_test.gd`: **27/27 PASS (0 failed), EXIT 0** (`TUNING_OK schema=2 keys=117 sha256=d8e814274cd3`)
- `Godot_v4.3-stable_win64_console.exe --headless --fixed-fps 60 --path Game -s res://tests/headless_test.gd`: **57/57 PASS (0 failed), EXIT 0** (`SWIPE_TEST_SUMMARY 50/50`, `PERF_RELOAD_FINISH count=1 delta_orphans=0`; note headless dummy renderer emits `mesh_get_surface_count` on unrendered primitives, absent under ANGLE)
- `Godot_v4.3-stable_win64_console.exe --rendering-driver opengl3 --path Game --quit`: **EXIT 0**, zero warnings/errors

**Not yet executed (`PENDING_HUMAN`):** GitHub Actions remote APK build (awaiting repo creation/push permission) & physical USB `TECNO BG6` real-device run.

---

## 4. Verification Questions for DeepSeek

1. Based strictly on the implemented architecture, CI hardening, guards, and exact Godot 4.3 test outputs above, is `TASK_002A v2` **PASS_FOR_CI_AND_DEVICE** or **REJECT** (list exact blocking file/rule if reject)?
2. Are there any subtle failure modes in `.github/workflows/build_android_private_dev.yml`, `export_presets.cfg`, or the `SubViewportContainer.stretch=false` scaling approach when running on Ubuntu 22.04 CI or on a notched 1612x720 Android 13 Go screen (`TECNO BG6`)?
3. Looking ahead cleanly to **Milestone 02 / `TASK_002B`** (`Escape Run wide-steering 40–60m pair-validated chunks + vaulting`), give concise top-3 guardrails so we don't break `player.gd`'s decoupled contract.
