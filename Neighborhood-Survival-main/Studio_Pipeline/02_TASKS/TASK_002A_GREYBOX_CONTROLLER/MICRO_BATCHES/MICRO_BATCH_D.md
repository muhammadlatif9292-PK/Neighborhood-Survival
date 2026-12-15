# MICRO-BATCH D (4 FILES) — PERF AUTOLOAD, SAFE AREA LAYOUT, BUILD INFO & DEBUG OVERLAY

Matching Batches A–C, output ONLY the **4 COMPLETE GDScript 2.0 files** below (`zero ... placeholders`):

1. `### Game/scripts/perf_logger.gd` (`class_name PerfLogger extends Node`, registered autoload `Perf`):
   - Survives `get_tree().reload_current_scene()` (`RELOAD` check!). Never accesses `current_scene` without null checks!
   - Reads `/root/Tuning` (`perf.frame_budget_ms = 33.3`, `perf.test_duration_s = 600`, `perf.hitch_ms = 50.0`).
   - Methods: `start_session()`, `stop_session()`, `is_logging() -> bool`, `avg_ms() -> float`, `p95_ms() -> float`, `p99_ms() -> float`, `max_ms() -> float`, `over_budget_fraction() -> float`, `mark(label: String)`, `verdict() -> String`, `begin_reload_check()`, `finish_reload_check()`, `set_context(mode_name: String, profile_name: String)`.
   - Logs `PERF_USERDIR=<OS.get_user_data_dir()>` on start. Auto-stops cleanly when session elapsed `>= test_duration_s`, writing `user://perf_summary.txt` + printing `PERF_SUMMARY ...` to stdout/logcat.
   - Writes `user://perf.csv` once per second with columns including `elapsed_s, fps, frame_ms, avg_ms, p95_ms, p99_ms, max_ms, static_mem_mb, draw_calls, node_count, orphan_nodes, sys_available_mb, refresh_hz, mode, profile`. Uses `OS.get_memory_info()` safely (`available / 1048576.0` if `"available"` key present and numeric `>= 0`, else `-1.0`) and `DisplayServer.screen_get_refresh_rate()`. Tracks baseline static memory across `begin_reload_check()` / `finish_reload_check()`.

2. `### Game/scripts/safe_area_layout.gd` (`class_name SafeAreaLayout extends Node`):
   - Signal `layout_changed`.
   - Methods: `recompute()`, `get_safe_rect() -> Rect2`, `get_cutout_rects() -> Array[Rect2]`, `get_dpi() -> float`, `get_scale() -> float`, `dp_to_px(dp: float) -> float`.
   - Reads `DisplayServer.get_display_safe_area()` and `DisplayServer.get_display_cutouts()`, using `max(float(DisplayServer.screen_get_dpi()), fallback_dpi)` (`fallback_dpi = 320` on desktop/headless) -> `px_per_dp = max(2.0, dpi / 160.0)` with zero double-scaling viewport multiplications. Shrinks safe rect cleanly by `dp_to_px(cutout_margin_dp)` (`8 dp`) inside current window/root canvas size (`Vector2(1612, 720)` fallback in headless). Emits `layout_changed` on `Window.size_changed`, `NOTIFICATION_APPLICATION_RESUMED`, and RES updates.

3. `### Game/scripts/build_info.gd` (`class_name BuildInfo extends RefCounted`):
   - Parses optional `res://configuration/build_info.json` returning Dictionary with keys `profile` (default `"PRIVATE_DEV"` if editor/`private_dev` tag else `"LOCAL_DEV"`), `sha7` (`"local"`), `run_id` (`"0"`), `build_date` (`Time.get_date_string_from_system()`), `should_show_watermark() -> bool`, `watermark_text() -> String` (`"PRIVATE_DEV | <sha7> | <build_date>"`).

4. `### Game/scripts/debug_overlay.gd` (`class_name DebugOverlay extends CanvasLayer`):
   - Sits on **root native-resolution `CanvasLayer`** (NEVER scaled down by the 3D `SubViewport`!), anchoring UI strictly inside `SafeAreaLayout.get_safe_rect()`.
   - Signals: `action_requested(action: StringName)`, `res_preset_changed(height: int)`, `fps_cap_changed(target_fps: int)`.
   - Top-safe-area 2 rows × 4 columns = 8 buttons:
     - Row 1: `FPS`, `RES`, `CAM`, `MODE`
     - Row 2: `HIT`, `SWIPE`, `LOG`, `RELOAD`
   - Every button uses `Control` layout + `custom_minimum_size >= Vector2(btn_px, btn_px)` where `btn_px >= max(96.0, safe_layout.dp_to_px(48.0))` (`>= 96x96 px` physical at `320 dpi`!) and `>= 8 dp` (`>= 16 px`) grid spacing, keeping the center/bottom left & right touch regions clear!
   - Cycles `RES` presets `[720, 576, 432, 324]` (emitting `res_preset_changed`, default `576`) and `FPS` (`30` <-> `60`, calling `Engine.set_max_fps()`). Emits `action_requested` for `"cam"`, `"mode"`, `"hit"`, `"swipe"`, `"log"`, `"reload"`.
   - Bottom-center watermark `Label` inside safe rect (`mouse_filter = Control.MOUSE_FILTER_IGNORE`, modulated with `ui.watermark_alpha = 0.55`, visible when `BuildInfo` `should_show_watermark()` is true).
   - Registers all button `Rect2`s + cutout `Rect2`s + watermark `Rect2` with `TouchInput.set_ignore_rects()` strictly via `SafeAreaLayout.layout_changed` signal (plus deferred initial setup, zero polling!).
   - Displays compact telemetry stats: `fps`, `avg_ms`, `p95_ms` (colored RED if `p95_ms > 33.3` else normal), `p99_ms`, `max_ms`, tuning indicator (`tuning file` vs `DEFAULTS`), active `GameplayMode`, `LocomotionState`, `CameraProfile`, `look_ahead_offset`, DPI/scale, safe rect.

Output ONLY these 4 complete files now, then stop for Micro-Batch E.
