# HANDOFF 04 — GEMINI 4 NEON (`Extra High`) IMPLEMENTATION BRIEF (TASK_002A v2)

You are acting as **Lead GDScript 2.0 & CI Implementation Engineer (`Gemini 4 Neon`, Thinking: `Extra High`)** in the Neighborhood Survival Multi-AI Studio Pipeline.

Generate **complete, drop-in, production-quality files** (NO `... rest of code` stubs, NO partial diffs) implementing our reconciled **`TASK_002A v2` Technical Specification** (ChatGPT Design Review -> Claude Delta Spec -> DeepSeek Independent Audit -> Antigravity Coordinator Preflight).

---

## 1. Environment & Authoritative Constraints
- **Target Engine**: **Godot `4.3.stable`**, **`gl_compatibility`** renderer, **typed GDScript 2.0**, `physics_ticks_per_second = 60`, `1612x720` landscape viewport (`orientation = 0`, `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`).
- **Verified Target Phone (`adb` on `TECNO BG6` / Spark Go 2024)**: Android 13 Go (`ro.config.low_ram=true`), Unisoc T606 (`arm64-v8a`), ARM Mali-G57 (`OpenGL ES 3.2`), `1612x720` landscape @ `320 dpi` (`2.0x`, `48 dp = 96 px`), active `60 Hz` (`90 Hz` supported), **`80 px` (`40 dp`) punch-hole cutout**, `3.68 GiB` RAM (`1.32 GiB` idle available). Default runtime budget: **`30 fps` (`33.3 ms`)**.
- **Repo Root**: `E:\NEIGHBORHOOD_SURVIVAL\` (`main` branch). Game root is `Game/`.
  - **Scope Rule (`NEXT-2`)**: **Primitives ONLY** (`AST-0001`: built-in `CapsuleMesh` / `BoxMesh`, keep `PlayerVisual` slot in `player.tscn`). NO zombies, weapons, combat hitboxes, chunk streaming, or binary `.glb/.fbx/.png/.jpg/.wav/.ogg/.mp3` assets inside `Game/`.
  - **No `Docs/` / No `Specs/`**: Never touch `Docs/` (190 ignored RE files). Do NOT create a root `Specs/` folder or `Game/data/` or `Game/docs/` (Windows NTFS case-collision risk). Tracked docs live solely in `Studio_Pipeline/` and `Reports/`.
- **Starter `Game/project.godot` Currently on Disk**:
  - `config_version=5`, `config/name="Neighborhood Survival"`, `run/main_scene="res://scenes/main.tscn"`, `config/features=PackedStringArray("4.3", "GL Compatibility")`, `config/icon="res://icon.svg"`, `pointing/emulate_touch_from_mouse=true`, `pointing/android/enable_pan_and_scale_gestures=false`, `import_etc2_astc=true`, `msaa_3d=0`. Upgrade it cleanly with `1612x720`, physics `60`, and autoloads `Tuning="*res://scripts/tuning.gd"` and `Perf="*res://scripts/perf_logger.gd"`.

---

## 2. Reconciled Architecture & Exact Contracts (Audit Fixes Baked In)

### A. `Game/configuration/tuning.json` (`schema_version: 2`) & `Game/scripts/tuning.gd` (`Tuning` autoload)
- `Tuning.PATH = "res://configuration/tuning.json"`, `REQUIRED_SCHEMA = 2`, property `schema_version`, `loaded: bool`.
- Signals/Methods: `reloaded(ok: bool)`, `reload() -> bool`, `has_key(key: String) -> bool`, `get_float(key: String, default_val: float = 0.0)`, `get_bool(key: String, default_val: bool = false)`, `get_int(key: String, default_val: int = 0)`, `get_str(key: String, default_val: String = "")`, `source_of(key: String) -> String`, `unit_of(key: String) -> String`, `validate() -> PackedStringArray` (empty = valid; support `min`/`max` metadata), `snapshot() -> Dictionary`.
- Startup logs `TUNING_OK schema=<n> keys=<k> sha256=<h>` or `TUNING_INVALID <issues>` (`loaded = false` -> fallback in-code defaults, overlay shows `DEFAULTS`). Support legacy flat `camera.*` fallback warning.
- Required JSON entries (every entry annotated with `"value"`, `"unit"`, `"source"`, `"status": "TEST"`, optional `"min"` / `"max"`):
  - `player.*`: run speed (`5.5`), sprint/escape speeds, jump height/velocity, gravity, coyote time, dodge distance/duration/cooldown, slide speed/duration/cooldown, `player.stagger_default` (`0.5` s).
  - `touch.*`: left-half relative drag (`deadzone_px`, `max_radius_px`), right-half 4-dir swipe (`min_distance_px`, `max_duration_s`, `max_angle_deviation_deg`, `cooldown_s`), `touch.look_channel_enabled` (`false`).
  - `camera.debug_look_enabled` (`false`), `camera.profiles.<id>.*` for `exploration`, `escape`, `combat`, `horror`:
    - `EXPLORATION`: `distance=5.0, height=1.5, shoulder_offset=0.0, pitch_deg=-14.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=70.0, follow_rate=8.0, yaw_rate=5.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.35`
    - `ESCAPE`: `distance=6.0, height=1.8, shoulder_offset=0.0, pitch_deg=-10.0, pitch_min_deg=-30.0, pitch_max_deg=5.0, fov=75.0, follow_rate=10.0, yaw_rate=6.0, yaw_mode="FIXED", look_ahead_distance=4.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.35`
    - `COMBAT`: `distance=3.8, height=1.6, shoulder_offset=0.0, pitch_deg=-8.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=62.0, follow_rate=10.0, yaw_rate=8.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.25`
    - `HORROR`: `distance=3.2, height=1.4, shoulder_offset=0.0, pitch_deg=-6.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=58.0, follow_rate=6.0, yaw_rate=4.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.50`
  - `modes.<mode>.*` (`exploration`, `escape`, `combat`, `horror`): `speed_mult` (`1.0`, `1.2`, `0.85`, `0.60`), `sprint_enabled` (`true`, `true`, `true`, `false`), `jump_enabled`, `slide_enabled`, `dodge_enabled` (all `true` except tuneable cleanly; disabled actions emit `action_rejected`).
  - `escape.forward_speed` (`6.0`), `escape.lateral_speed` (`5.0`), `escape.half_width` (`7.0`).
  - `ui.min_touch_dp` (`48`), `ui.cutout_margin_dp` (`8`), `ui.fallback_dpi` (`320`), `ui.watermark_alpha` (`0.55`).
  - `perf.frame_budget_ms` (`33.3`), `perf.test_duration_s` (`600`), `perf.hitch_ms` (`50.0`).
  - `system.default_res_height` (`576`).

### B. `Game/resources/movement_constraint.gd` (`class_name MovementConstraint`) & `Game/resources/camera_profile.gd` (`class_name CameraProfile`)
- `MovementConstraint extends Resource`: `lock_heading: bool`, `use_lateral_bounds: bool = false`, `forward_axis: Vector3`, `forward_speed: float`, `lateral_axis: Vector3`, `lateral_speed: float`, `lateral_min: float = 0.0`, `lateral_max: float = 0.0`, `path_origin: Vector3`. Unbounded when `use_lateral_bounds == false`; `GameplayRouter` supplies dynamic bounds (`±escape.half_width` in `ESCAPE`) rather than hardcoding `7.0` inside `player.gd`.
- `CameraProfile extends Resource`: stores all 15 profile fields matching `camera.profiles.<id>.*` (`profile_name` .. `blend_time`) with `static func from_dict(...)`.

### C. `Game/scripts/player.gd` (`class_name Player extends CharacterBody3D`)
- **Strict Isolation**: `player.gd` MUST NOT contain `TouchInput`, `CameraRig`, `Camera3D`, or any combat/weapon/zombie/chunk identifier (verified by CI grep!). Remove `touch`, `camera_rig`, `bind_input()`, legacy `State`, `move_input`, `state_name()`.
- **Enums**:
  - `enum GameplayMode { EXPLORATION, ESCAPE, COMBAT, HORROR }`
  - `enum LocomotionState { IDLE, MOVING, SPRINTING, AIRBORNE, VAULTING, SLIDING, DODGING, STAGGERED }`
  - `enum ActionIntent { JUMP, SLIDE, DODGE_LEFT, DODGE_RIGHT }`
- **Signals**: `gameplay_mode_changed(old_mode, new_mode)`, `locomotion_state_changed(old_state, new_state)`, `jumped`, `landed(impact_speed: float)`, `slide_started`, `slide_ended`, `dodge_started(direction: int)`, `dodge_ended`, `staggered(duration: float)`, `stagger_ended`, `action_rejected(action, reason: StringName)`.
- **Methods**: `set_gameplay_mode(mode) -> bool`, `get_gameplay_mode()`, `set_move_intent(intent: Vector2, basis_yaw: float = 0.0)`, `get_move_intent() -> Vector2`, `request_action(action) -> bool`, `try_vault() -> bool` (`false` in 002a), `set_movement_constraint(c: MovementConstraint)`, `clear_movement_constraint()`, `apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool`, `is_staggered() -> bool`, `set_input_enabled(enabled: bool)`, `get_locomotion_state()`, `get_horizontal_velocity() -> Vector3`, `get_speed_xz() -> float`, `is_grounded() -> bool`, `teleport(pos: Vector3, yaw: float = 0.0)`.
- **Physics Rules**: Priority `STAGGERED > VAULTING > SLIDING/DODGING > AIRBORNE > SPRINTING > MOVING > IDLE`, evaluated once per physics tick and emitting transition signals at tick end. `IDLE` = grounded & speed `< 0.3 m/s`; `SPRINTING` = `intent.length() >= 0.85` (exit hysteresis `< 0.75`) and `speed_xz >= 0.9 * run_speed`; `AIRBORNE` after coyote time expires; `VAULTING` reserved (`request` / `try` return `false`); camera-relative movement uses passed `basis_yaw` when unconstrained, or `MovementConstraint` forward auto-run + clamped lateral steer when active.

### D. `Game/scripts/camera_rig.gd` (`class_name CameraRig extends Node3D`)
- Enums: `enum ProfileId { EXPLORATION, ESCAPE, COMBAT, HORROR }`, `enum YawMode { FOLLOW, FIXED }`.
- Signal: `profile_changed(old_id, new_id)`.
- Methods: `set_target(target: Node3D)`, `set_target_motion(velocity: Vector3, intent: Vector2)` (called by `GameplayRouter` every physics tick), `set_profile(id: int, blend_time: float = -1.0)`, `get_profile_id() -> int`, `get_yaw() -> float`, `get_pitch_deg() -> float`, `set_pitch_deg(v: float)` (clamped `[pitch_min_deg, pitch_max_deg]`), `apply_look_delta(delta_deg: Vector2)` (ignored unless `camera.debug_look_enabled`), `get_look_ray(max_distance: float = 50.0) -> Dictionary` (`origin`, `direction`, `end`, zero physics query), `get_look_ahead_offset() -> Vector3`, `toggle_yaw_mode() -> int`, `set_yaw_mode(mode: int)`, `yaw_mode_name() -> String`.
- Behavior: Smooth blend of every numeric profile field over `blend_time` (never snap). In `FOLLOW`, camera turns smoothly ONLY when stick has a forward component (`forward-plus-sideways arcs`, pure sideways strafes smoothly). In `ESCAPE`, compute `focus = target_pos + Vector3.UP * height + heading * look_ahead_distance * clamp(speed / look_ahead_speed_ref, 0.0, 1.0)` smoothed at `look_ahead_rate` (preserve last heading when speed `< 0.5`). `shoulder_offset` stored only in 002a.

### E. `Game/scripts/touch_input.gd` (`class_name TouchInput extends Node`)
- Signals: `move_changed(intent: Vector2)` (or property/getter `get_move_intent()`), `swipe(direction: Vector2i)`, `action_intent(action: int)`, `camera_look(delta: Vector2)` (emitted ONLY if right-half drag fails swipe speed/distance AND `look_channel_enabled == true`), `touches_cleared`.
- Properties/Methods: `look_channel_enabled: bool = false`, `clear_all_touches()`, `set_ignore_rects(rects: Array[Rect2])`, `clear_ignore_rects()`.
- Rules: Track touch IDs accurately for two simultaneous thumbs (left-half relative floating-origin stick, right-half 4-dir crisp swipe + jitter/diagonal rejection, 1 gesture = 1 action). Desktop keyboard fallback (`WASD`/arrows + `Space`/jump, `C`/slide, `Q`/`E`/dodge). Ignore touches starting inside any `ignore_rects`. Clear all active touches -> reset intent to `Vector2.ZERO` -> emit `touches_cleared` once on `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, and `Window.size_changed`, ignoring subsequent stale release indices.

### F. `Game/scripts/gameplay_router.gd` (`class_name GameplayRouter extends Node`)
- ONLY glue connecting `TouchInput`, `Player`, and `CameraRig`.
- Maps `TouchInput` steering & action intents -> `Player.set_move_intent(intent, camera_rig.get_yaw())` & `Player.request_action(...)`.
- Handles `DebugOverlay.action_requested(action)` (`cam`, `mode`, `hit`, `swipe`, `log`, `reload`):
  - Cycling `mode` (`EXPLORATION -> ESCAPE -> COMBAT -> HORROR`): updates `Player.set_gameplay_mode()`, blends `CameraRig.set_profile()`, saves prior `YawMode` before `ESCAPE` (`YawMode.FIXED` + `MovementConstraint` with `escape.half_width`), and restores prior `YawMode` + `clear_movement_constraint()` on exiting `ESCAPE`.

### G. `Game/scripts/safe_area_layout.gd`, `debug_overlay.gd`, `build_info.gd`, `perf_logger.gd` (`Perf` autoload), `swipe_test.gd`, `main.gd`
- **No Double-Scaling UI Bug**: Render the 3D scene (`WorldEnvironment`, `DirectionalLight3D`, `Player`, `CameraRig`, obstacle course with `>= 0.5 m` thick walls & open escape lane) inside a **`SubViewportContainer` / `SubViewport`** resized cleanly to `RES` preset `[720, 576, 432, 324]` (keeping 16:9 / 1612:720 aspect cleanly), while **`DebugOverlay` stays in a root `CanvasLayer` at native window resolution** (`1612x720` on `TECNO BG6`) using `Control` anchors!
- **`SafeAreaLayout`**: `dp_to_px(dp) = roundi(dp * (dpi / 160.0))` with `dpi = max(DisplayServer.screen_get_dpi(), fallback_dpi)` (`fallback_dpi = 320` on desktop -> `>= 2.0x`), reads `DisplayServer.get_display_safe_area()` + `DisplayServer.get_display_cutouts()`, shrinks safe rect by `ui.cutout_margin_dp` (`8 dp`), emits `layout_changed` on resize/resume/`RES`.
- **`DebugOverlay`**:
  - Two rows × 4 buttons = 8 buttons: Row 1 `FPS`, `RES`, `CAM`, `MODE`; Row 2 `HIT`, `SWIPE`, `LOG`, `RELOAD`. Every button has `custom_minimum_size >= Vector2(96, 96)` (`>= 48 dp`) and `>= 8 dp` (`16 px`) separation, anchored inside `SafeAreaLayout.get_safe_rect()` (avoiding the `80 px` top punch-hole cutout & leaving center/bottom left & right touch halves clear!).
  - Registers all buttons + cutout rects + bottom-center non-tappable watermark (`"PRIVATE_DEV | <sha7> | <build_date>"`, visible under `private_dev` feature tag / editor / `build_info.profile == "PRIVATE_DEV"`) via `TouchInput.set_ignore_rects()` ONLY on `layout_changed` (no polling!).
  - Surfaces live telemetry: FPS, `avg_ms`, `p95_ms`, `p99_ms`, `max_ms` (colored red when `p95_ms > 33.3`), tuning source (`tuning file` vs `DEFAULTS`), active `GameplayMode`, `LocomotionState`, `CameraProfile`, look-ahead offset, DPI & safe rect.
- **`PerfLogger` (`Perf` autoload)**: Survives `RELOAD`! Safely checks `get_tree().current_scene != null`. Auto-stops logging at `perf.test_duration_s` (`600` s) with `PERF_SUMMARY` line to `user://` + `print()`/`logcat` + `PERF_USERDIR`. Includes `avg_ms()`, `p95_ms()`, `p99_ms()`, `over_budget_fraction()`, `mark(label)`, `verdict()`, `begin_reload_check()`, `finish_reload_check()`. CSV adds columns: `node_count`, `orphan_nodes`, `sys_available_mb` (`OS.get_memory_info().get("available", -1)` divided to MB if >= 0 else `-1`), `refresh_hz`, `mode`, `profile`.

### H. `Game/tests/tuning_schema_test.gd` & `Game/tests/headless_test.gd`
- **CRITICAL GODOT `4.3 -s` RULE**: Both scripts `extends SceneTree`! NEVER reference bare `Tuning` or `Perf` autoload identifiers at compile time! Always fetch dynamically at runtime via `root.get_node_or_null("Tuning")` and `root.get_node_or_null("Perf")` (and verify `Tuning.loaded == true`, never falling back silently!).
- Include `tuning_schema_test.gd` validating `res://configuration/tuning.json` (`schema_version == 2`, all keys + min/max bounds).
- `headless_test.gd` MUST instantiate the real scenes/scripts, inject simulated `InputEventScreenTouch` / `InputEventScreenDrag` into viewport, verify all original 28 checks (two-thumb steering+swipe, 100 jittered swipes `±20°`, slow drag & button-rect rejection, 50-swipe harness, FPS/RES/CAM/MODE/HIT/LOG/RELOAD), PLUS new v2 checks:
  1. `LocomotionState` priority (`STAGGERED > VAULTING > SLIDING/DODGING > AIRBORNE > SPRINTING > MOVING > IDLE`) & `VAULTING` reserved false.
  2. Mode switching (`EXPLORATION/ESCAPE/COMBAT/HORROR`) + `action_rejected` when mode disables an action.
  3. Stagger preemption & recovery.
  4. Dynamic `MovementConstraint` forward auto-run + lateral clamping & release on mode exit.
  5. `CameraProfile` smooth blending + `get_look_ray` dictionary + `ESCAPE` `look_ahead_offset` + `YawMode` save/restore.
  6. `TouchInput` `camera_look` channel (`false` vs `true`) + focus-loss/size-changed `clear_all_touches()` + `ignore_rects` including cutout rects.
  7. `SafeAreaLayout` DPI/margin math (`>= 96x96 px`) & `Perf` reload continuity.
  8. Automated `player.gd` source check confirming zero references to `TouchInput`, `CameraRig`, `Camera3D`, or combat/chunk/weapon identifiers.
- Exit cleanly with `quit(0)` if all checks pass, `quit(1)` on any failure!

### I. CI & Android Export Files
- `.github/workflows/build_android_private_dev.yml`:
  - `workflow_dispatch` with optional `ref` input; `ubuntu-22.04`; `permissions: contents: read`; `timeout-minutes: 30`; concurrency cancel-in-progress.
  - Use official GitHub Actions (`actions/checkout@v4`, `actions/setup-java@v4`, `actions/cache@v4`, `actions/upload-artifact@v4`) with SHA pinning or explicit `# PIN_COMMIT_SHA` marker verified cleanly.
  - Setup Temurin OpenJDK 17, Android SDK (`cmdline-tools`, `platform-tools >= 34.0.0`, `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313`, `cmake;3.10.2.4988404`), cache SDK + `Godot_v4.3-stable_linux.x86_64.zip` + `Godot_v4.3-stable_export_templates.tpz` verified against `SHA512-SUMS.txt`.
  - Generate `~/.config/godot/editor_settings-4.3.tres` (Android SDK/JDK paths) and throwaway debug keystore via `keytool` passed via `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, `GODOT_ANDROID_KEYSTORE_DEBUG_PASS`.
  - Repo & grep guards (fail on tracked `Docs/`, fail on `Game/data` or `Game/docs`, fail on external binary asset extensions in `Game/`, fail on forbidden imports in `player.gd`), run `--headless --import`, `tuning_schema_test.gd`, `headless_test.gd --fixed-fps 60`, generate `Game/configuration/build_info.json`, run `--export-debug "PRIVATE_DEV" Builds/ns_private_dev_<sha7>.apk`, verify with `aapt2 dump badging` (package ID, versionCode, `arm64-v8a` only, debug-signed, no extra permissions, warn >150 MB, fail >300 MB), upload 3-day artifact + write SHA256/size to `$GITHUB_STEP_SUMMARY`.
- `Game/export_presets.cfg`: Exact Godot 4.3 format preset `"PRIVATE_DEV"` (`platform="Android"`, `runnable=true`, `custom_features="private_dev"`, `export_filter="all_resources"`, `include_filter="configuration/*.json,*.json"`, `exclude_filter="tests/*,*.md"`, `gradle_build/use_gradle_build=false`, `architectures/arm64-v8a=true`, others `false`, `package/unique_name="com.neighborhood.survival.private"` with documented `.privatedev` fallback note, `package/name="NS Private Dev"`, `package/signed=true`, zero permissions enabled, empty debug/release keystore paths).
- Root `.gitignore` delta snippet (stop ignoring `Game/export_presets.cfg`, add `Game/configuration/build_info.json`, `Game/android/`, `*.jks`).

---

## 3. Required Output Format (Part 8 Complete Drop-In)
1. **Assumptions & Godot 4.3 / CI Notes** (concise bullet list).
2. **Complete File Contents** for EVERY new or modified file above, grouped under exact file path headers (`### Game/...`, `### .github/workflows/...`, `### .gitignore`).
3. **Exact Local Integration & Verification Commands** for Antigravity Hydrogen (`--headless --import`, `tuning_schema_test.gd`, `headless_test.gd`, `--rendering-driver opengl3 --quit`). Do NOT mark any check as passed.
