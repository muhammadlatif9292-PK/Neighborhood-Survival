# HANDOFF 04 (BATCH 2 OF 2) — UI, PERF TELEMETRY, SCENES, TESTS & CI/EXPORT

Great — now implement **Batch 2 (remaining files)** matching the exact Batch 1 APIs, signals, enums, and `tuning.json` keys you just created, completing `TASK_002A v2`.

## Batch 2 Files to Output in FULL (Zero `...` Placeholders)
1. `Game/scripts/safe_area_layout.gd` (`class_name SafeAreaLayout extends Node`):
   - Reads `DisplayServer.get_display_safe_area()`, `DisplayServer.get_display_cutouts()`, and `DisplayServer.screen_get_dpi()` (fallback `ui.fallback_dpi = 320` on desktop). Computes `px_per_dp = max(2.0, dpi / 160.0)`.
   - `get_safe_rect()` returns window/viewport safe rect shrunk by `ui.cutout_margin_dp` (`8 dp`); `get_cutout_rects()`; `dp_to_px(dp)`.
   - Recomputes and emits `layout_changed` on `Window.size_changed`, `NOTIFICATION_APPLICATION_RESUMED`, and RES updates.
2. `Game/scripts/build_info.gd` (`class_name BuildInfo`): Static/helper parsing optional `res://configuration/build_info.json` (`profile`, `sha7`, `run_id`, `build_date`), falling back safely (`LOCAL_DEV`, `dev`, local date) if missing.
3. `Game/scripts/perf_logger.gd` (`Perf` autoload, `class_name PerfLogger extends Node`):
   - Survives `RELOAD` (`get_tree().reload_current_scene()`). Safely guards `get_tree().current_scene == null`.
   - Auto-stops at `perf.test_duration_s` (`600` s) writing `PERF_SUMMARY` (`avg_ms`, `p95_ms`, `p99_ms`, `max_ms`, `over_budget_fraction`, static mem delta, `verdict()`) to `user://perf_summary.txt` and `print()` / logcat (`PERF_USERDIR`).
   - Methods: `avg_ms()`, `p95_ms()`, `p99_ms()`, `over_budget_fraction()`, `mark(label: String)`, `verdict() -> String`, `begin_reload_check()`, `finish_reload_check()`.
   - `perf.csv` adds columns: `node_count`, `orphan_nodes`, `sys_available_mb` (`OS.get_memory_info().get("available", -1)` divided by `1048576` if `>= 0` else `-1`), `refresh_hz` (`DisplayServer.screen_get_refresh_rate()`), `mode`, `profile`.
4. `Game/scripts/debug_overlay.gd` (`DebugOverlay extends CanvasLayer`):
   - Sits on **native root `CanvasLayer`** (NOT scaled by 3D `SubViewport`, preventing double-scaling!). Uses `Control` anchors inside `SafeAreaLayout.get_safe_rect()`.
   - Two rows × 4 buttons = 8 buttons (`FPS`, `RES`, `CAM`, `MODE` / `HIT`, `SWIPE`, `LOG`, `RELOAD`). Every button enforces `custom_minimum_size >= Vector2(96, 96)` (`>= 48 dp`) and `>= 8 dp` (`16 px`) separation, positioned cleanly without blocking center/bottom left & right touch halves or the `80 px` punch-hole cutout.
   - `RES` presets `[720, 576, 432, 324]` emit resize request for the 3D `SubViewport` ONLY.
   - Emits `action_requested(action: StringName)` for `cam`, `mode`, `hit`, `swipe`, `log`, `reload` (overlay handles `fps` / `res`).
   - Registers buttons + cutouts + bottom-center non-tappable watermark (`"PRIVATE_DEV | <sha7> | <build_date>"`, visible when feature tag `private_dev`, `build_info.profile == "PRIVATE_DEV"`, or `OS.has_feature("editor")`) with `TouchInput.set_ignore_rects()` strictly on `layout_changed`.
   - Stats display: FPS, `avg_ms`, `p95_ms`, `p99_ms`, `max_ms` (colored red when `p95_ms > 33.3`), tuning source (`tuning file` vs `DEFAULTS`), active `GameplayMode`, `LocomotionState`, `CameraProfile`, `look_ahead_offset`, DPI, safe rect.
5. `Game/scripts/swipe_test.gd` (`SwipeTest`): 50-swipe guided harness (`>= 47/50` pass target) respecting `SafeAreaLayout` & `TouchInput` ignore rects and writing `user://swipe_test.csv`.
6. `Game/scenes/player.tscn`, `Game/scenes/main.tscn`, & `Game/scripts/main.gd`:
   - `player.tscn`: `CharacterBody3D` (`player.gd`), primitive `CollisionShape3D` capsule, `PlayerVisual` slot (`BUILD-2`) with primitive `CapsuleMesh` + nose cone/box marker.
   - `main.tscn` & `main.gd`: `SubViewportContainer` -> `SubViewport` (resized per `RES` preset `[720, 576, 432, 324]`) holding `WorldEnvironment`, `DirectionalLight3D`, `Player`, `CameraRig`, primitive greybox arena + obstacles (walls `>= 0.5 m` thick, clear `±7 m` escape corridor aligned with `Tuning` `escape.half_width`), plus root `TouchInput`, `GameplayRouter`, `SafeAreaLayout`, `DebugOverlay`.
7. `Game/tests/tuning_schema_test.gd` (`extends SceneTree`) & `Game/tests/headless_test.gd` (`extends SceneTree`):
   - **CRITICAL `-s` RULE**: Access autoloads ONLY via `root.get_node_or_null("Tuning")` and `root.get_node_or_null("Perf")` (NEVER bare `Tuning.`/`Perf.` globals!). Quit `0` on full pass, `1` on failure.
   - `tuning_schema_test.gd`: validates `res://configuration/tuning.json` (`schema_version == 2`, all keys + bounds) and exits non-zero if invalid or fallback used.
   - `headless_test.gd`: instantiates real scene & injects `InputEventScreenTouch`/`Drag` into viewport, runs ALL 28 baseline checks + v2 tests (state priority, `VAULTING` false, mode switch & `action_rejected`, stagger preemption/recovery, dynamic `MovementConstraint` bounds & release, profile blend + `get_look_ray` + escape look-ahead + `YawMode` save/restore, `camera_look` false vs true, focus-loss/size-changed `clear_all_touches`, cutout/button `ignore_rects`, `SafeAreaLayout` `>= 96x96`, `Perf` reload continuity, and automated `player.gd` forbidden-string source check for `TouchInput`, `CameraRig`, `Camera3D`, weapon/zombie/chunk terms).
8. `Game/export_presets.cfg`, `.github/workflows/build_android_private_dev.yml`, and Root `.gitignore` delta:
   - `Game/export_presets.cfg`: Godot 4.3 format preset `PRIVATE_DEV`, Android runnable, `custom_features="private_dev"`, `export_filter="all_resources"`, `include_filter="configuration/*.json,*.json"`, `exclude_filter="tests/*,*.md"`, `gradle_build/use_gradle_build=false`, `architectures/arm64-v8a=true`, others `false`, `package/unique_name="com.neighborhood.survival.private"` (include `.privatedev` fallback note), `package/name="NS Private Dev"`, `package/signed=true`, empty debug/release keystore fields, zero permissions enabled.
   - `.github/workflows/build_android_private_dev.yml`: `workflow_dispatch` (optional `ref`), `ubuntu-22.04`, `permissions: { contents: read }`, `timeout-minutes: 30`, concurrency group. Use THESE exact verified commit SHAs:
     - `actions/checkout@11d5960a326750d5838078e36cf38b85af677262`
     - `actions/setup-java@cf277c60eb25467037889841efdb72551f06f6c3`
     - `actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830`
     - `actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02`
     Toolchain: Temurin OpenJDK 17, Android SDK (`cmdline-tools`, `platform-tools`, `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313`, `cmake;3.10.2.4988404`), Godot `4.3-stable` Linux + `.tpz` verified against `SHA512-SUMS.txt` (`~/.local/share/godot/export_templates/4.3.stable/`), `~/.config/godot/editor_settings-4.3.tres`, throwaway debug keystore via `keytool` (`GODOT_ANDROID_KEYSTORE_DEBUG_*`), guards (`Docs/` untracked, no `Game/data` or `Game/docs`, no binaries in `Game/`, `player.gd` grep), `--headless --import`, `tuning_schema_test.gd`, `headless_test.gd --fixed-fps 60`, write `Game/configuration/build_info.json`, `--export-debug "PRIVATE_DEV" Builds/ns_private_dev_<sha7>.apk`, `aapt2 dump badging` verification (warn >150MB / fail >300MB, `arm64-v8a` only, debug-signed, no extra permissions), 3-day artifact + job summary SHA256.
   - Root `.gitignore` updates (`!Game/export_presets.cfg` / stop ignoring `export_presets.cfg`, add `Game/configuration/build_info.json`, `Game/android/`, `*.jks`).

Output ONLY the complete Batch 2 files + exact Antigravity verification commands, zero placeholders.
