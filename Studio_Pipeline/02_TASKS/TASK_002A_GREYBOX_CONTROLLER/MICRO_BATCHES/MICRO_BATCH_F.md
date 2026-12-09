# MICRO-BATCH F (2 FILES) — STANDALONE `-s` HEADLESS TESTS

Matching Batches A–E, output ONLY the **2 COMPLETE GDScript 2.0 files** below (`zero ... placeholders`):

**CRITICAL GODOT 4.3 `-s` RULE**: Both scripts extend `SceneTree` and run directly via `godot --headless --path E:\NEIGHBORHOOD_SURVIVAL\Game -s res://tests/<file>.gd`. They MUST NOT reference bare `Tuning`, `Perf`, `Player`, `CameraRig`, or autoload globals at compile time if those fail autoload preloading — ALWAYS resolve autoloads dynamically via `root.get_node_or_null("Tuning")` and `root.get_node_or_null("Perf")` (and `preload("res://scripts/...")` for scripts/scenes cleanly!). Every test prints `PASS` / `FAIL` lines + summary and exits strictly with `quit(0)` if ALL assertions pass or `quit(1)` if ANY assertion fails.

1. `### Game/tests/tuning_schema_test.gd` (`extends SceneTree`):
   - Verifies `/root/Tuning` is loaded (`tuning.loaded == true`, NOT `DEFAULTS` fallback!), `tuning.schema_version == 2`, `tuning.validate().is_empty()`, every required section (`player.*`, `touch.*`, `camera.profiles.{exploration,escape,combat,horror}.*`, `modes.*`, `escape.*`, `ui.*`, `perf.*`, `system.*`) exists with valid provenance (`source_of` non-empty) and min/max bounds!

2. `### Game/tests/headless_test.gd` (`extends SceneTree`):
   - **Clean Comprehensive Suite (`40+` deterministic checks = all `28` original `ns_002a` checks + ALL `v2` checks)**:
     1. Tuning autoload loaded (`loaded == true`), Perf autoload present (`Perf != null`).
     2. Instantiates `res://scenes/main.tscn` cleanly into `root` and pumps physics ticks (`await physics_frame` / step `process()`).
     3. TouchInput two-thumb isolation: left-half relative drag steers while right-half swipe succeeds (`100/100` simulated swipes across 4 directions with `±20°` jitter; slow drags, diagonal drags, and touches starting inside `ignore_rects` & cutout rects rejected!).
     4. TouchInput `camera_look` signal stays suppressed when `look_channel_enabled == false`, emits `camera_look(delta)` ONLY on slow right-half drag when `look_channel_enabled == true`.
     5. TouchInput `clear_all_touches()` + `NOTIFICATION_APPLICATION_FOCUS_OUT` resets stick intent to `Vector2.ZERO`, fires `touches_cleared` once, ignores stale release events for cleared pointer IDs.
     6. Player `LocomotionState` priority (`STAGGERED > VAULTING > SLIDING/DODGING > AIRBORNE > SPRINTING > MOVING > IDLE`), `VAULTING` (`try_vault()` returns `false`), stagger preemption & recovery (`is_staggered()`), mode switching (`EXPLORATION`, `ESCAPE`, `COMBAT`, `HORROR`) & `action_rejected` when mode disables an action (`HORROR` sprint disabled!).
     7. Dynamic `MovementConstraint`: unconstrained by default; when `GameplayRouter` switches to `ESCAPE`, forward auto-run drives forward, lateral motion clamps strictly to `[ -escape.half_width, +escape.half_width ]`, `CameraRig` switches to `YawMode.FIXED` + active `look_ahead_offset` approaches `look_ahead_distance` (`4.0`), and leaving `ESCAPE` clears constraint & restores prior `YawMode`!
     8. `CameraRig` smooth numeric blending over `blend_time` (FOV/distance change gradually, not snapping in 1 tick), `get_look_ray(50.0)` returns valid normalized `Dictionary`, `apply_look_delta` ignored when `camera.debug_look_enabled == false`.
     9. `SafeAreaLayout` & `DebugOverlay`: all 8 buttons present (`FPS, RES, CAM, MODE, HIT, SWIPE, LOG, RELOAD`), each button rect `>= 96x96 px`, non-overlapping inside safe rect, `ignore_rects` populated, `RES` cycling updates `SubViewport` height across `[720, 576, 432, 324]` without shrinking root overlay buttons!
     10. `Perf` & `SwipeTest`: `Perf` `avg_ms()/p95_ms()/over_budget_fraction()/verdict()` work, `begin_reload_check()` -> `reload_current_scene()` -> `finish_reload_check()` preserves `Perf` instance continuity, `50`-swipe harness passes `>= 47/50`.
     11. Source grep verification inside test: reads `res://scripts/player.gd` via `FileAccess` and asserts **ZERO** forbidden substrings (`TouchInput`, `CameraRig`, `Camera3D`, `weapon`, `chunk`, `hitbox`, `hurtbox`, `damage`, `enemy`, `zombie`, `inventory`).

Output ONLY these 2 complete test files now, then stop for Micro-Batch G.
