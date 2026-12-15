# TASK_002A v2 — AUDITED & RECONCILED TECHNICAL SPECIFICATION

- **Task ID**: `TASK_002A` — Greybox Third-Person Controller, Camera Rig, Touch Input & Telemetry
- **Status**: `LOCAL_PREFLIGHT` (Reconciled from `RESPONSE_02_CLAUDE_SPECIFICATION.md` + `RESPONSE_03_DEEPSEEK_AUDIT.md`)
- **Authoritative Anchors**: `GAME_BIBLE.md` (`G3`, `G5`, `TECH-1`, `TECH-2`, `BUILD-1`, `BUILD-2`, `NEXT-2`, `T6–T8`), `DEVICE_PROFILE_TECNO_BG6.md`, `CLAUDE_NS002A_HEADLESS_CHECK.md`
- **Baseline Proven Starting Point**: `Studio_Pipeline/06_ARCHIVE/CLAUDE_NS_TASK002A_DRAFT/ns_002a/` (`28/28` checks pass locally in Godot `4.3.stable`)

---

## 1. Coordinator Resolutions (Reconciling Claude v2 Spec & DeepSeek Audit)

1. **Doc Structure (DeepSeek Audit Accepted — `Specs/` Rejected)**: Do NOT create a root `Specs/` folder. Tracked project documentation stays strictly in `Studio_Pipeline/` and `Reports/`. Ensure `Game/data/` and `Game/docs/` do not exist (`Docs/` is ignored root RE library on case-insensitive Windows NTFS).
2. **UI Scaling & `SafeAreaLayout` Math (Hybrid Fix)**: Keep the `ns_002a` architecture where the **3D world renders inside a `SubViewportContainer` / `SubViewport`** scaled to the selected `RES` preset (`[720, 576, 432, 324]`), while **`DebugOverlay` sits on a root `CanvasLayer` at native window resolution** (`1612x720` on `TECNO BG6`) using Godot `Control` anchors inside `DisplayServer.get_display_safe_area()` shrunk by `ui.cutout_margin_dp` (`8 dp`). Manual `viewport_h / window_h` multipliers MUST NOT double-scale `Control` sizes: compute `px_per_dp = max(2.0, DisplayServer.screen_get_dpi() / 160.0)` with desktop fallback `320 dpi` (`2.0x`) -> every touch button enforces `custom_minimum_size >= Vector2(96, 96)` (`>= 48 dp` in native physical screen pixels across ALL `RES` presets!).
3. **`player.gd` Strict Decoupling (DeepSeek #3 Overruled -> ChatGPT/Claude Preserved)**: DeepSeek suggested permitting `@onready var camera = $CameraRig` inside `player.gd`. **Rejected.** `GameplayRouter` (`gameplay_router.gd`) MUST own all wiring between `TouchInput`, `Player`, and `CameraRig`. `player.gd` receives `basis_yaw` + `MovementConstraint` + `set_gameplay_mode()` cleanly via public methods/signals and MUST NOT reference `TouchInput`, `CameraRig`, `Camera3D`, weapons, zombies, or chunk nodes (enforced by CI grep).
4. **Dynamic `MovementConstraint` Bounds (DeepSeek #4 Integrated)**: `MovementConstraint` adds `use_lateral_bounds: bool = false` (`0.0..0.0` unconstrained default for `EXPLORATION`/`COMBAT`/`HORROR`, relying on obstacle walls `>= 0.5 m` thick). In `ESCAPE`, `GameplayRouter` passes `lateral_min` / `lateral_max` from `escape.half_width` (`7.0` in `tuning.json` default; replaceable dynamically by future chunk geometry) and restores prior camera `YawMode` when leaving `ESCAPE`.
5. **Godot `4.3 -s` SceneTree Autoload Safety (Local Fact Enforced)**: Local verification in Godot `4.3.stable` (`CLAUDE_NS002A_HEADLESS_CHECK.md`) already proved scripts extending `SceneTree` invoked with `-s` fail to compile bare autoload globals (`Identifier not found: Tuning`) before autoloads initialize. Therefore:
   - `Tuning` and `Perf` autoloads MUST safely handle `get_tree().current_scene == null` and never touch active scene nodes directly without null-checks.
   - `Game/tests/tuning_schema_test.gd` and `Game/tests/headless_test.gd` (`extends SceneTree`) MUST fetch autoloads dynamically via `root.get_node_or_null("Tuning")` and `root.get_node_or_null("Perf")` (and never reference autoload singletons or `class_name` types at compile time if it triggers autoload lookup).
6. **Android Package ID & Telemetry Verification**: Start with `com.neighborhood.survival.private` (or `.privatedev` immediately if `aapt2` / Godot editor export flags `.private` as a reserved Java keyword). `PerfLogger` handles missing `OS.get_memory_info()` keys cleanly (`-1` sentinel fallback).

---

## 2. File Manifest (Authoritative Implementation Target)

### Under `.github/workflows/`
- `.github/workflows/build_android_private_dev.yml` (`NEW`)

### Under `E:\NEIGHBORHOOD_SURVIVAL\` Root
- `.gitignore` (`MODIFY`: stop ignoring `Game/export_presets.cfg`; explicitly ignore `Game/configuration/build_info.json`, `Game/android/`, `*.apk`, `*.aab`, `*.keystore`, `*.jks`, `Game/.godot/`, `Builds/*`, `Docs/`)

### Under `Game/`
- `Game/project.godot` (`MODIFY`: `1612x720` base size, `landscape` (`0`), stretch `viewport`/`expand` or native UI over scaled `SubViewport`, `GL Compatibility`, physics `60`, autoloads `Tuning="*res://scripts/tuning.gd"` and `Perf="*res://scripts/perf_logger.gd"`)
- `Game/export_presets.cfg` (`NEW`: preset `"PRIVATE_DEV"`, Android runnable, `export_filter="all_resources"`, `include_filter="configuration/*.json,*.json"`, `exclude_filter="tests/*,*.md"`, `custom_features="private_dev"`, `use_gradle_build=false`, `architectures/arm64-v8a=true`, unique name `com.neighborhood.survival.private` or `.privatedev` if rejected, `NS Private Dev`, versionName `002a-v2`, `versionCode` from CI run number, empty debug/release keystore fields supplied via env vars, zero runtime permissions)
- `Game/configuration/tuning.json` (`MOVE/UPGRADE` from `ns_002a/data/tuning.json`: `schema_version: 2`, all profiles/modes/escape/stagger/ui/perf/system keys with source notes & `[min, max]` validation metadata)
- `Game/configuration/build_info.json` (`CI-GENERATED`, gitignored, with local fallback if missing)
- `Game/scenes/main.tscn` & `Game/scenes/player.tscn` (`UPGRADE`: `player.tscn` keeps capsule `CollisionShape3D` + `PlayerVisual` slot; `main.tscn` uses `SubViewportContainer` -> `SubViewport` for 3D + root `CanvasLayer` for `DebugOverlay` & touch bounds)
- `Game/resources/camera_profile.gd` (`NEW`: `class_name CameraProfile`)
- `Game/resources/movement_constraint.gd` (`NEW`: `class_name MovementConstraint`)
- `Game/scripts/tuning.gd` (`MODIFY`: `PATH = "res://configuration/tuning.json"`, `REQUIRED_SCHEMA = 2`, fallback for flat keys, `validate() -> PackedStringArray`, `reload() -> bool`, `reloaded(ok)`, `has_key/get_bool/get_int/get_str/source_of/unit_of/snapshot`, logs `TUNING_OK` + sha256 or `TUNING_INVALID`)
- `Game/scripts/perf_logger.gd` (`MODIFY` -> Autoload `Perf`: survives `RELOAD`, auto-stops at `perf.test_duration_s`, methods `avg_ms()`, `p95_ms()`, `p99_ms()`, `over_budget_fraction()`, `mark(label)`, `verdict()`, `begin_reload_check()`, `finish_reload_check()`, new CSV columns `node_count`, `orphan_nodes`, `sys_available_mb`, `refresh_hz`, `mode`, `profile`, logs `PERF_USERDIR` & `PERF_SUMMARY`)
- `Game/scripts/safe_area_layout.gd` (`NEW`: computes `get_safe_rect()` shrunk by `ui.cutout_margin_dp`, `get_cutout_rects()`, `dp_to_px(dp)` with `320` fallback DPI, emits `layout_changed` on resize/resume/RES change)
- `Game/scripts/build_info.gd` (`NEW`: parses optional `res://configuration/build_info.json`)
- `Game/scripts/player.gd` (`MODIFY`: enums `GameplayMode`, `LocomotionState`, `ActionIntent`; priority resolution `STAGGERED > VAULTING > SLIDING/DODGING > AIRBORNE > SPRINTING > MOVING > IDLE`; reserved `VAULTING`; all specified signals & methods; zero coupled imports/strings)
- `Game/scripts/camera_rig.gd` (`MODIFY`: `ProfileId`, `YawMode`, `CameraProfile` smooth blending across `blend_time`, `set_target_motion`, `look_ahead` in `ESCAPE`, pitch clamping, `get_look_ray(max_distance := 50.0)`, gated `apply_look_delta`, `profile_changed`)
- `Game/scripts/touch_input.gd` (`MODIFY`: preserved `camera_look(delta: Vector2)` gated by `look_channel_enabled=false`, `touches_cleared` signal + `clear_all_touches()` on `NOTIFICATION_APPLICATION_FOCUS_OUT` / `PAUSED` / `WM_WINDOW_FOCUS_OUT` / `Window.size_changed`, `set_ignore_rects(rects: Array[Rect2])`, `clear_ignore_rects()`)
- `Game/scripts/gameplay_router.gd` (`NEW`: ONLY glue mediating `TouchInput` -> `Player` & `CameraRig`, mode cycling + constraint + camera `YawMode` save/restore)
- `Game/scripts/debug_overlay.gd` (`MODIFY`: 2×4 grid of 8 `>= 96x96 px` [`>= 48 dp`] buttons spaced `>= 8 dp` inside `SafeAreaLayout`: `FPS`, `RES`, `CAM`, `MODE` / `HIT`, `SWIPE`, `LOG`, `RELOAD`; signal `action_requested(action: StringName)`; bottom-center non-tappable watermark `"PRIVATE_DEV | sha7 | build date"`; registers buttons/cutouts/watermark with `TouchInput` on `layout_changed`; displays `avg/p95/p99/max ms` red if `p95 > 33.3 ms`)
- `Game/scripts/swipe_test.gd` (`MODIFY`: respects safe area + dynamic button ignore rects)
- `Game/scripts/main.gd` (`MODIFY`: wires `SubViewport` scaling, `GameplayRouter`, `SafeAreaLayout`, `DebugOverlay`, `Perf` reload check, greybox obstacles `>= 0.5 m` thick, and `ESCAPE` clear run corridor)
- `Game/tests/tuning_schema_test.gd` (`NEW`: standalone `-s` validator checking `configuration/tuning.json`)
- `Game/tests/headless_test.gd` (`MODIFY`: keeps original 28 checks + tests all v2 state priorities, mode switching & rejections, stagger preemption, constraint bounds, profile blending, look ray, escape look-ahead, focus-loss touch clear, safe-area & ignore rects, `Perf` reload continuity, and `player.gd` grep guard)

---

## 3. Exact CI Workflow & Export Spec (Pinned Versions)
- **Trigger**: `workflow_dispatch` (optional `ref` input), `ubuntu-22.04`, `permissions: contents: read`, `timeout-minutes: 30`, concurrency group cancelling duplicates.
- **Pinned Actions**: `actions/checkout`, `actions/setup-java`, `actions/cache`, `actions/upload-artifact` pinned to full commit SHAs.
- **Toolchain**: Temurin OpenJDK 17; Android `cmdline-tools`, `platform-tools >= 34.0.0`, `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313` (`r23c`), `cmake;3.10.2.4988404`; `Godot_v4.3-stable_linux.x86_64.zip` + `Godot_v4.3-stable_export_templates.tpz` verified against `SHA512-SUMS.txt`.
- **Guards & Gates**:
  1. Fail if `git ls-files Docs/` is non-empty.
  2. Fail if `Game/` contains external binary assets (`*.fbx`, `*.glb`, `*.gltf`, `*.obj`, `*.png`, `*.jpg`, `*.wav`, `*.ogg`, `*.mp3`).
  3. Fail if `Game/scripts/player.gd` contains `TouchInput`, `CameraRig`, `Camera3D`, combat/chunk/weapon identifiers.
  4. Fail if `Game/data` or `Game/docs` exists.
  5. Run `--headless --import`, `tests/tuning_schema_test.gd`, and `--fixed-fps 60 -s res://tests/headless_test.gd`.
  6. Generate `Game/configuration/build_info.json` + throwaway debug keystore (`GODOT_ANDROID_KEYSTORE_DEBUG_*`) + `--export-debug "PRIVATE_DEV" ns_private_dev_<sha7>.apk`.
  7. Verify APK via `aapt2 dump badging` (package ID, versionCode, `arm64-v8a` only, zero unexpected permissions, debug-signed, warn >150 MB / fail >300 MB); upload 3-day artifact + job summary SHA256.
