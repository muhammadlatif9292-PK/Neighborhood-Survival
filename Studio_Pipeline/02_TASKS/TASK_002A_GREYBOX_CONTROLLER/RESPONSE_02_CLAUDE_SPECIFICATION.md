# RESPONSE 02 — CLAUDE DELTA SPECIFICATION (TASK_002A v2)

- **Source**: Claude Web (`https://claude.ai/chat/8b8ccf89-990d-493d-bc78-b3472166ef6b`), Message 30 (`Sonnet 5.5 Extra`)
- **Date Captured**: `2026-12-07`
- **Input Basis**: `HANDOFF_02_CLAUDE_SPEC_ALIGNMENT.md` (`ns_task002a_greybox.zip` verified 28/28 headless + ChatGPT Design Review + ADB `TECNO BG6` telemetry)
- **Local Verification Note**: Captured verbatim from Chrome DevTools DOM for DeepSeek `INDEPENDENT_AUDIT` (`Specs/` references should align to existing tracked `Studio_Pipeline/` and `Reports/` directories).

---

TASK_002A v2: Delta Specification

Baseline: `ns_task002a_greybox.zip` (28/28 headless). Scope: primitives only. No new gameplay systems. Player, CameraRig and TouchInput become mutually decoupled, and a router wires them.

# 1. File manifest

| Path | Action | Delta |
| :--- | :--- | :--- |
| Game/project.godot | MODIFY | Base size 1612×720; stretch viewport/expand; orientation landscape (0); autoloads Tuning and Perf (scripts/perf_logger.gd); GL Compatibility; physics 60 |
| Game/export_presets.cfg | NEW (committed) | PRIVATE_DEV preset (section 3) |
| Game/configuration/tuning.json | MOVE from data/ | schema_version 2 |
| Game/configuration/build_info.json | CI-generated, gitignored | profile, sha, run id, time |
| Game/scenes/main.tscn, player.tscn | KEEP | player.tscn keeps CollisionShape3D and the PlayerVisual slot |
| Game/scripts/player.gd | MODIFY | Section 2 |
| Game/scripts/camera_rig.gd | MODIFY | Section 2 |
| Game/scripts/touch_input.gd | MODIFY | Section 2 |
| Game/scripts/tuning.gd | MODIFY | Section 2 |
| Game/scripts/debug_overlay.gd | MODIFY | Section 2 |
| Game/scripts/perf_logger.gd | MODIFY | Becomes autoload Perf, so it survives scene reload |
| Game/scripts/main.gd | MODIFY | Builds router and safe-area layout; no cross-wiring left |
| Game/scripts/swipe_test.gd | MODIFY | Minor: respects layout and ignore rects |
| Game/scripts/gameplay_router.gd | NEW | Only glue between TouchInput, Player and CameraRig |
| Game/scripts/safe_area_layout.gd | NEW | Cutout and dp conversion |
| Game/scripts/build_info.gd | NEW | Reads build_info.json |
| Game/resources/camera_profile.gd | NEW | Class CameraProfile, built from Tuning; no numbers in .tres |
| Game/resources/movement_constraint.gd | NEW | Class MovementConstraint |
| Game/tests/headless_test.gd | MODIFY | Adds the new checks |
| Game/tests/tuning_schema_test.gd | NEW | Validates the JSON; CI runs it first |
| .github/workflows/build_android_private_dev.yml | NEW | Section 3 |
| Root .gitignore | MODIFY | Docs/, Game/.godot/, *.apk, *.aab, *.keystore, *.jks, build_info.json, Game/android/; stop ignoring export_presets.cfg |
| Specs/ (root, tracked) | NEW | DECISION_SHEET.md, TASK_002A_v2.md, reports/BUILD_REPORT_002A.md |

Delete `Game/data/` and `Game/docs/`.

**Docs/ trap:** NTFS is case-insensitive, so a tracked `docs/` and the ignored `Docs/` can collide. Keep tracked documents in `Specs/` only.

# 2. API, signal and enum additions

**Player** (`class_name Player`)

- **Enums:**

- `GameplayMode {EXPLORATION, ESCAPE, COMBAT, HORROR}`

- `LocomotionState {IDLE, MOVING, SPRINTING, AIRBORNE, VAULTING, SLIDING, DODGING, STAGGERED}`

- `ActionIntent {JUMP, SLIDE, DODGE_LEFT, DODGE_RIGHT}`

- **Signals:**

- `gameplay_mode_changed(old_mode, new_mode)`

- `locomotion_state_changed(old_state, new_state)`

- `jumped`

- `landed(impact_speed: float)`

- `slide_started`

- `slide_ended`

- `dodge_started(direction: int)`

- `dodge_ended`

- `staggered(duration: float)`

- `stagger_ended`

- `action_rejected(action, reason: StringName)`

- **Methods:**

- `set_gameplay_mode(mode) -> bool`

- `get_gameplay_mode()`

- `set_move_intent(intent: Vector2, basis_yaw := 0.0)`

- `get_move_intent()`

- `request_action(action) -> bool`

- `set_movement_constraint(c: MovementConstraint)`

- `clear_movement_constraint()`

- `apply_stagger(duration := -1.0, impulse := Vector3.ZERO) -> bool`

- `is_staggered()`

- `set_input_enabled(bool)`

- `get_locomotion_state()`

- `get_horizontal_velocity()`

- `get_speed_xz()`

- `is_grounded()`

- `teleport(position, yaw := 0.0)`

- **State priority:**

- Highest to lowest: STAGGERED, VAULTING, SLIDING/DODGING, AIRBORNE, SPRINTING, MOVING, IDLE.

- State is evaluated once per physics tick and signals fire at tick end.

- IDLE is grounded with speed under 0.3 m/s.

- SPRINTING needs intent ≥ 0.85 (exit at 0.75) and speed ≥ 0.9 × run speed.

- AIRBORNE starts after coyote time expires.

- VAULTING is reserved: it exists in the enum, and `request` and `try` calls return false until 002b.

- **MovementConstraint** has these fields: `lock_heading`, `forward_axis`, `forward_speed`, `lateral_axis`, `lateral_speed`, `lateral_min`, `lateral_max`, `path_origin`. In ESCAPE the router supplies it; forward motion is automatic and stick x steers laterally within the bounds.

- **Mode parameters** (Tuning): `speed_mult`, `sprint_enabled`, and jump, slide and dodge enabled flags. Disabled actions emit `action_rejected`.

- **Removed:** `touch`, `camera_rig`, `bind_input()`, `State`, `move_input`, `state_name()`.

- **CI grep:** `player.gd` must not contain the strings `TouchInput`, `CameraRig`, `Camera3D`, or any combat, chunk or weapon identifier.

**CameraRig**

- **Enum:** `ProfileId {EXPLORATION, ESCAPE, COMBAT, HORROR}`; `YawMode {FOLLOW, FIXED}` is kept.

- **CameraProfile fields:** `profile_name`, `distance`, `height`, `shoulder_offset`, `pitch_deg`, `pitch_min_deg`, `pitch_max_deg`, `fov`, `follow_rate`, `yaw_rate`, `yaw_mode`, `look_ahead_distance`, `look_ahead_speed_ref`, `look_ahead_rate`, `blend_time`.

- **Signal:** `profile_changed(old_id, new_id)`.

- **Methods:**

- `set_target(Node3D)`

- `set_target_motion(velocity: Vector3, intent: Vector2)` (router calls it every physics tick)

- `set_profile(id, blend_time := -1.0)`

- `get_profile_id()`

- `get_yaw()`

- `get_pitch_deg()`

- `set_pitch_deg(v)`, clamped to the profile limits

- `apply_look_delta(delta_deg: Vector2)`, ignored unless `camera.debug_look_enabled`

- `get_look_ray(max_distance := 50.0) -> Dictionary` with keys origin, direction and end (no physics query)

- `get_look_ahead_offset() -> Vector3`

- `toggle_yaw_mode()`

- `yaw_mode_name()`

- **Look-ahead:**

- focus = target + height + heading × `look_ahead_distance` × clamp(speed ÷ `look_ahead_speed_ref`, 0, 1).

- Heading is the velocity direction, held when speed is under 0.5.

- The offset is smoothed at `look_ahead_rate`.

- Only ESCAPE has a non-zero distance in 002a.

- **Blending:** every numeric field blends over `blend_time`, including fov, and never snaps.

- **Stored but not applied:** `shoulder_offset`. Also not built: aim, collision tricks and horror sway.

**TouchInput**

- **Signals:** `camera_look(delta: Vector2)` and `touches_cleared`.

- **Property:** `look_channel_enabled`, default false (Tuning `touch.look_channel_enabled`).

- **Methods:** `clear_all_touches()`, `set_ignore_rects(rects: Array[Rect2])` (avoids the typed-array assignment failure we hit in tests), and `clear_ignore_rects()`.

- **Reserved look channel:** a right-half drag rejected as a slow swipe emits `camera_look(delta)` only when the channel is enabled. Otherwise it is consumed as today. No gesture mapping is decided.

- **Clear on:** `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, and `Window.size_changed`.

- **Clear behavior:** the stick resets to zero, nothing is emitted, `touches_cleared` fires once, and stale release indexes are ignored.

- **Ignore rects:** a touch that starts inside any ignore rect (buttons, cutouts, watermark) is ignored. A touch that starts outside and drags in is unaffected.

**Tuning**

- **Path and schema:** `PATH = res://configuration/tuning.json`; `REQUIRED_SCHEMA = 2`; property `schema_version`.

- **Signal and methods:**

- `reloaded(ok: bool)`

- `reload() -> bool`

- `has_key`

- `get_bool`

- `get_int`

- `get_str`

- `source_of(key)`

- `unit_of(key)`

- `validate() -> PackedStringArray` (empty means valid; entries may carry `min` and `max`)

- `snapshot() -> Dictionary`

- **Logging:** startup logs `TUNING_OK schema keys sha256` or `TUNING_INVALID` with each issue. Invalid sets `loaded` to false, and the overlay shows DEFAULTS.

- **Flat keys:** flat `camera.*` keys move under `camera.profiles.exploration`. The old keys are read as a fallback with a warning.

- **New key groups (TEST values):**

- `camera.profiles.<id>.*`, one entry per profile with these starting values:

| Profile | distance | height | pitch | fov | look-ahead | blend |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| EXPLORATION | 5.0 | 1.5 | −14 | 70 | 0 | 0.35 |
| ESCAPE | 6.0 | 1.8 | −10 | 75 | 4.0 (speed_ref 6, rate 4, yaw FIXED) | 0.35 |
| COMBAT | 3.8 | 1.6 | −8 | 62 | 0 | 0.25 |
| HORROR | 3.2 | 1.4 | −6 | 58 | 0 | 0.5 |

Pitch limits for all profiles are −60 and +15 in this first pass, except ESCAPE at −30 and +5.

- `modes.<mode>.*`, with COMBAT speed ×0.85, HORROR speed ×0.6 and no sprint.

- `escape.forward_speed` 6.0, `escape.lateral_speed` 5.0, `escape.half_width` 7.0.

- `player.stagger_default` 0.5.

- `ui.min_touch_dp` 48, `ui.cutout_margin_dp` 8, `ui.fallback_dpi` 320, `ui.watermark_alpha` 0.55.

- `perf.frame_budget_ms` 33.3, `perf.test_duration_s` 600, `perf.hitch_ms` 50.

- `system.default_res_height` 576.

- `touch.look_channel_enabled`, `camera.debug_look_enabled` (both false).

**SafeAreaLayout** (new)

- **Signal:** `layout_changed`.

- **Methods:**

- `get_safe_rect()`, from `DisplayServer.get_display_safe_area()` shrunk by the cutout margin

- `get_cutout_rects()`, from `DisplayServer.get_display_cutouts()`

- `dp_to_viewport(dp) = dp × dpi/160 × viewport_h/window_h`

- `get_dpi()`, with the fallback above

- `get_scale()`

- **Recompute on:** `Window.size_changed`, `NOTIFICATION_APPLICATION_RESUMED`, and every RES change.

- **Desktop fallback:** the full viewport.

- **Orientation:** keep orientation locked to landscape in 002a. Sensor-landscape would flip the cutout side and is deferred.

**DebugOverlay**

- **Buttons:** two rows, eight buttons: FPS, RES, CAM, MODE / HIT, SWIPE, LOG, RELOAD. Each is at least 48 dp (96 px) in both dimensions at every RES preset, spaced at least 8 dp apart, and inside the safe rect.

- **RES presets:** [720, 576, 432, 324].

- **Signal:** `action_requested(action: StringName)` for cam, mode, hit, swipe, log and reload. The overlay itself owns fps and res.

- **Ignore rects:** buttons, cutouts and watermark are registered with TouchInput on `layout_changed`, with no polling.

- **Watermark:** “PRIVATE_DEV | sha7 | build date”, bottom-centre in the safe rect, mouse-ignored, shown when the feature tag `private_dev` or `build_info.profile` is PRIVATE_DEV, and always in the editor.

- **Stats lines:** avg, p95, p99 and max ms against the 33.3 ms budget, shown red when p95 exceeds the budget. Also dpi and scale, safe rect, mode, locomotion state, camera profile and look-ahead offset.

**Perf** (autoload, `class_name PerfLogger`)

- **Duration:** auto-stops at `perf.test_duration_s` with a verdict line.

- **Methods:** `avg_ms()`, `p95_ms()`, `p99_ms()`, `over_budget_fraction()`, `mark(label)`, `verdict()`, `begin_reload_check()` and `finish_reload_check()`.

- **New CSV columns:**

- `node_count`

- `orphan_nodes`

- `sys_available_mb`, from `OS.get_memory_info()` (−1 if the key is missing)

- `refresh_hz`, from `DisplayServer.screen_get_refresh_rate()`

- `mode`

- `profile`

- **Logging:** on start it logs `PERF_USERDIR` to logcat.

# 3. CI and export spec

**Workflow `build_android_private_dev.yml`**

- **Trigger and runner:**

- `workflow_dispatch` only, with optional input `ref`.

- Runner `ubuntu-22.04`.

- `permissions: contents: read`, `timeout-minutes: 30`, and a concurrency group that cancels duplicates.

- **Pinned third-party actions:** checkout, setup-java, cache and upload-artifact, each pinned to a full commit SHA that Gemini fills in.

- **Toolchain:**

- Temurin OpenJDK 17.

- Android SDK with cmdline-tools, platform-tools ≥34.0.0, `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313` (r23c) and `cmake;3.10.2.4988404`.

- NDK and CMake satisfy editor validation. They aren’t used to compile when `use_gradle_build=false`. Verify on the first run.

- **Godot install:**

- Download `Godot_v4.3-stable_linux.x86_64.zip` and `Godot_v4.3-stable_export_templates.tpz` from the godotengine/godot 4.3-stable release.

- Verify both against `SHA512-SUMS.txt` before use.

- Install the templates to `~/.local/share/godot/export_templates/4.3.stable/`.

- Write `~/.config/godot/editor_settings-4.3.tres` with the Android SDK and JDK paths.

- **Debug keystore:**

- Generate a throwaway debug keystore with keytool (alias `androiddebugkey`, password `android`).

- Pass it through the env vars `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER` and `GODOT_ANDROID_KEYSTORE_DEBUG_PASS`.

- No secrets and no release keystore.

- **Step order:**

1. Repo guards. Fail if `git ls-files Docs/` is non-empty. Fail if `Game/` contains any `*.fbx`, `*.glb`, `*.gltf`, `*.obj`, `*.png`, `*.jpg`, `*.wav`, `*.ogg` or `*.mp3`. Fail if the `player.gd` grep trips.

2. `--headless --import`.

3. Run `tuning_schema_test.gd`, then `headless_test.gd` (fixed 60 fps). A non-zero exit fails the job.

4. Write `build_info.json`.

5. `--export-debug "PRIVATE_DEV"` to `ns_private_dev_<sha7>.apk`.

6. Inspect the APK. Using build-tools 34 `aapt2 dump badging`, assert the package id, versionCode, `arm64-v8a` only, no unexpected permissions, and debug-signed. Warn above 150 MB and fail above 300 MB.

7. Upload the artifact with 3-day retention and write the APK size and sha256 to the job summary.

- **Cache:** cache the SDK and Godot downloads, keyed by version, to protect the 2,000 free minutes.

**`Game/export_presets.cfg`, preset “PRIVATE_DEV”**

- **Core settings:**

- Platform Android, runnable.

- `export_filter` all resources, `include_filter` `*.json` (or the narrower `configuration/*.json`).

- `exclude_filter` `tests/*, *.md`.

- `custom_features` `private_dev`.

- **Build mode:**

- Gradle off.

- Architectures `arm64-v8a` only.

- **Package:**

- Unique name `com.neighborhood.survival.private`, signed.

- App name “NS Private Dev”.

- versionName “002a-v2” and versionCode from the CI run number.

- **Keystore:** `keystore/debug*` empty (env vars supply it) and `keystore/release` empty.

- **Permissions:** all permissions false.

- **Package-id risk:** `private` is a Java keyword, and some Android tool chains reject keyword segments. If Godot or aapt rejects the id, use `.privatedev` and amend BUILD-1.

# 4. Updated acceptance checklist

**Repo and CI**

1. `git status` shows `Docs/` untracked and unmodified. The `.gitignore` update is in. Tracked docs live in `Specs/`.

2. No binary assets in `Game/`, which is primitives only.

3. `tuning_schema_test.gd` and `headless_test.gd` pass locally and in CI. The suite has the original 28 plus new checks for:

- state transitions and priority

- mode switching and action rejection

- stagger preemption and recovery

- constraint bounds

- profile blend and the look ray

- escape look-ahead

- clear-on-focus-loss

- ignore rects including cutout rects

- safe-area math

- tuning validation

- the grep guard

4. The workflow runs from `workflow_dispatch` and produces an APK. `aapt2` confirms the package id, `arm64-v8a` only, debug-signed and no extra permissions. The size is reported and the artifact expires in 3 days.

5. The overlay shows `tuning file`, so `configuration/tuning.json` shipped inside the APK.

**On device (TECNO BG6, adb, build from CI)**

1. It installs and launches. A 10-minute continuous run has no crash. Home, background and resume leave no stuck stick and no stuck movement.

2. Safe area: no button or watermark inside the 80 px cutout. Measured buttons are at least 96×96 px at RES 720 and 576. The PRIVATE_DEV watermark is always visible and not tappable.

3. Controls: the 50-swipe test scores at least 47/50 (TEST). The 4 modes cycle cleanly, with the camera blend finishing within `blend_time`.

4. ESCAPE: forward-locked and lateral-bounded at ±`half_width`. The look-ahead offset is visible and approaches `look_ahead_distance` at `speed_ref`. STAGGER ignores input for its duration and returns to IDLE or MOVING.

5. Performance at FPS 30, run once at RES 576 and once at RES 720 (TEST thresholds):

- avg_ms ≤ 34.0

- p95_ms ≤ 34.5

- p99_ms ≤ 50

- fewer than 0.5% of frames over 50 ms

- no frame over 100 ms after warm-up

- max_ms recorded

- the one uncapped 60 fps run’s avg fps recorded

- battery temperature at the start and end of each run recorded

6. Memory: static growth over the last 5 minutes ≤ 5 MB. `dumpsys meminfo` PSS recorded. Minimum `sys_available_mb` recorded, with no low-memory kill.

7. Reload check at minute 10 (RELOAD button): static memory within +5% of baseline after 30 s, orphan nodes not growing, tuning reloaded with its hash logged, and controls responsive.

8. BUILD_REPORT_002A is filled with real numbers, pulled via `adb run-as` or the `PERF_SUMMARY` logcat line. No self-approval.
