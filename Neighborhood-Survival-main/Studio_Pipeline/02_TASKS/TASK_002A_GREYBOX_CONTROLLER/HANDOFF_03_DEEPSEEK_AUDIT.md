# HANDOFF 03 — DEEPSEEK INDEPENDENT AUDIT (TASK_002A v2)

You are performing the **Independent Quality & Architecture Audit** in our Multi-AI Studio Pipeline for **Neighborhood Survival** (`TASK_002A` — Milestone 01 Greybox Controller).

## Verified Context (Do Not Re-Invent Paths or Hardware)
- **Git Root**: `E:\NEIGHBORHOOD_SURVIVAL\` (`main` branch).
- **Existing Tracked Structure**: `Game/` (Godot 4.3 `GL Compatibility`, GDScript), `Studio_Pipeline/` (already tracks `GAME_BIBLE.md`, `PROJECT_STATE.md`, `DECISION_LOG.md`, tasks, test results), `Reports/`, `Builds/` (`.gitignore` excludes `Docs/`, `Game/.godot/`, `Builds/*`, APKs).
- **Verified Baseline**: Claude's `ns_task002a_greybox.zip` ran in local Godot `4.3.stable` headless and passed **28/28** checks (`Tuning` autoload loads JSON, two-thumb input, 100 jittered swipes, 50-swipe harness).
- **Verified Phone (`adb` on `TECNO BG6` / Spark Go 2024)**: Android 13 Go (`ro.config.low_ram=true`), Unisoc T606 (`arm64-v8a`), Mali-G57 (`OpenGL ES 3.2`), `1612x720` landscape @ `320` dpi (`2.0x`, `48 dp = 96 px`), `60/90 Hz`, `80 px` (`40 dp`) punch-hole cutout, `3.68 GiB` RAM (`1.32 GiB` idle available).

## Authoritative Bible Constraints Relevant to TASK_002A
- **Vision/Scope (`G3`, `G5`, `NEXT-2`)**: 15+ survival horror; single shared third-person controller across `EXPLORATION`, `ESCAPE`, `COMBAT`, `HORROR`; `TASK_002A` stays **primitives-only** (`PlayerVisual` capsule slot, no combat/zombies/chunks yet, `TouchInput` must preserve an unclaimed camera-look channel).
- **Build & Portability (`BUILD-1`, `BUILD-2`, `T6–T8`)**: Strict `PRIVATE_DEV` vs `SHARE` separation, all gameplay constants in `tuning.json`, debug watermark (`BUILD-1`), target `30 fps` (`33.3 ms`) with `60 fps` & resolution toggles, real-device `50`-swipe (`>= 47/50` test bar) & `10`-min + reload perf tests.
- **ChatGPT CI Decision**: GitHub Actions Linux primary (`workflow_dispatch`, Godot 4.3 + templates, OpenJDK 17, SDK 34, Build Tools `34.0.0`, NDK `r23c`, CMake `3.10.2.4988404`, debug-signed, no release keystore).

## Claude's Delta Specification (`TASK_002A v2`) to Audit
### 1. File Manifest Highlights
- Move `data/tuning.json` -> `Game/configuration/tuning.json` (`schema_version: 2`); delete `Game/data/` & `Game/docs/` (NTFS case-collision risk with ignored `Docs/`).
- Claude also proposed adding a new root folder `Specs/` (`DECISION_SHEET.md`, `TASK_002A_v2.md`, `reports/BUILD_REPORT_002A.md`). *(Note: `Studio_Pipeline/` and `Reports/` already exist and are tracked in `main`.)*
- New scripts: `gameplay_router.gd`, `safe_area_layout.gd`, `build_info.gd`, `resources/camera_profile.gd`, `resources/movement_constraint.gd`, `tests/tuning_schema_test.gd`; autoload both `Tuning` (`tuning.gd`) and `Perf` (`perf_logger.gd`, survives scene reload).
- New CI/export: `Game/export_presets.cfg` (`PRIVATE_DEV`), `.github/workflows/build_android_private_dev.yml`, CI-generated gitignored `Game/configuration/build_info.json`.

### 2. Core API & Design Delta
- **Player (`class_name Player`)**: Separate `GameplayMode {EXPLORATION, ESCAPE, COMBAT, HORROR}` vs `LocomotionState {IDLE, MOVING, SPRINTING, AIRBORNE, VAULTING, SLIDING, DODGING, STAGGERED}` (priority: `STAGGERED > VAULTING > SLIDING/DODGING > AIRBORNE > SPRINTING > MOVING > IDLE`, `VAULTING` reserved false until `002b`) + `ActionIntent {JUMP, SLIDE, DODGE_LEFT, DODGE_RIGHT}` + `MovementConstraint` (`lock_heading`, `forward_axis`, `forward_speed`, `lateral_axis`, `lateral_speed`, `lateral_min`, `lateral_max`, `path_origin`). Remove `touch`/`camera_rig`/`bind_input()` + CI grep forbids `TouchInput`/`CameraRig`/`Camera3D`/combat/chunk/weapon strings in `player.gd`.
- **CameraRig**: `ProfileId {EXPLORATION, ESCAPE, COMBAT, HORROR}`, `YawMode {FOLLOW, FIXED}`, `CameraProfile` fields (`distance`, `height`, `shoulder_offset` [stored only], `pitch_deg`, `pitch_min_deg -60..-30`, `pitch_max_deg +15..+5`, `fov`, `follow_rate`, `yaw_rate`, `yaw_mode`, `look_ahead_distance` [4.0 only in `ESCAPE`], `look_ahead_speed_ref` 6, `look_ahead_rate` 4, `blend_time`), `get_look_ray(max_distance := 50.0)` (no physics query), `apply_look_delta` gated by `camera.debug_look_enabled`.
- **TouchInput**: Preserves `camera_look(delta: Vector2)` (`touch.look_channel_enabled=false` default, fires only on slow right-half drag when enabled), clears touches + emits `touches_cleared` on `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, and `Window.size_changed`; `set_ignore_rects(rects: Array[Rect2])` ignores touches starting inside buttons/cutouts/watermark.
- **SafeAreaLayout & DebugOverlay**: `dp_to_viewport(dp) = dp * dpi/160 * viewport_h/window_h`; RES presets `[720, 576, 432, 324]`; 2 rows × 4 buttons = 8 buttons (`FPS, RES, CAM, MODE / HIT, SWIPE, LOG, RELOAD`), each `>= 48 dp (96 px)` in both dimensions at every RES preset, `8 dp` spacing inside `DisplayServer.get_display_safe_area()` shrunk by `ui.cutout_margin_dp` (8); watermark `PRIVATE_DEV | sha7 | build date` bottom-center safe rect; `perf.test_duration_s=600`, `avg/p95/p99/max ms` vs `33.3 ms`, `PERF_USERDIR`/`PERF_SUMMARY` logcat, `sys_available_mb` via `OS.get_memory_info()`.
- **CI & Export**: `workflow_dispatch`, `ubuntu-22.04`, SHA-pinned actions, Temurin JDK 17, Android SDK `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313`, `cmake;3.10.2.4988404`, Godot 4.3 Linux + `.tpz` verified via `SHA512-SUMS.txt`, throwaway debug keystore env vars, `use_gradle_build=false`, `arm64-v8a` only, `include_filter: *.json`, `exclude_filter: tests/*, *.md`, package `com.neighborhood.survival.private` (fallback `.privatedev` if rejected), `aapt2 dump badging` verification, artifact retention 3 days.

## Audit Tasks (Inspect Specifically)
1. **Bible & Anti-Paranoia Check**: Any contradictions with `GAME_BIBLE.md` (`G5`, `BUILD-1`, `BUILD-2`), missing future hooks, or unnecessary over-restriction?
2. **Concrete Technical Bugs & Math Traps**: Check especially:
   - Duplicate docs folder (`Specs/` vs existing tracked `Studio_Pipeline/` + `Reports/`).
   - `SafeAreaLayout` / `RES` preset math (`viewport_h / window_h` scaling vs 8 buttons `>= 96 px` across `324..720` height without crowding left/right touch zones on `1612x720`).
   - `SceneTree` (`-s`) test autoload safety (`Tuning` AND new `Perf` autoload accessed via `root.get_node()` rather than bare global identifiers).
   - `ESCAPE` mode geometry/bounds safety (`±7.0 m` corridor vs arena walls `>= 0.5 m` thick, `YawMode.FIXED` restore on mode exit).
   - Android export edge cases (`.private` Java keyword risk, `OS.get_memory_info()` keys on Godot 4.3 Android Go, `Perf.reload()` / `RELOAD` scene reload interaction, SHA512/action SHA pinning).
3. **Output Format (Strict, <= 550 words, zero code blocks)**:
   - `(1) Audit Verdict`: `APPROVED_FOR_PREFLIGHT` | `REVISE_SPEC` | `ESCALATE_TO_HUMAN`
   - `(2) Omissions, Math Bugs & Contradictions`: Numbered list with exact concrete fixes.
   - `(3) Local Preflight / Verification Items`: Concrete checks Antigravity must confirm before or during implementation.
   - `(4) Targeted Guardrails for Implementation`: Concise non-negotiable rules for coder.
