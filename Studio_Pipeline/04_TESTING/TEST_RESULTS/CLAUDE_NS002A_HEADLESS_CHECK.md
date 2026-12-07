# TEST RECORD — CLAUDE `ns_task002a_greybox.zip` LOCAL VERIFICATION

- **Date**: `2026-12-07T13:59:49+05:00`
- **Archive Source**: `C:\Users\USER\Downloads\ns_task002a_greybox.zip` (extracted to `Studio_Pipeline/06_ARCHIVE/CLAUDE_NS_TASK002A_DRAFT/ns_002a/`)
- **Godot Version**: `Godot Engine v4.3.stable.official.77dcf97d8` (`Godot_v4.3-stable_win64_console.exe`)
- **Commands Run**:
  1. `Godot_v4.3-stable_win64_console.exe --headless --path "...\ns_002a" --import` -> `IMPORT_EXIT:0`
  2. `Godot_v4.3-stable_win64_console.exe --headless --path "...\ns_002a" --fixed-fps 60 -s res://tests/headless_test.gd` -> `TEST_EXIT:0`
- **Result**: **`RESULT: 28 checks, 0 failed`** (`100 / 100` jittered swipes classified, `50 / 50` interactive swipe test harness, `Tuning` autoload loaded from `data/tuning.json`, `perf.csv` & `perf_summary.txt` generated, FPS/CAM/RES buttons toggled cleanly).
- **Note on Console Output**: Headless dummy renderer emitted `ERROR: Parameter "m" is null. at: mesh_get_surface_count (servers/rendering/dummy/storage/mesh_storage.h:120)` for runtime-generated primitive meshes under `--headless` dummy renderer; `TEST_EXIT` remained `0`.
- **Audit Gaps Identified (Do Not Integrate As-Is Into `Game/` Until Upgraded)**:
  1. `Player.gd` uses single `enum State { MOVE, SLIDE, DODGE }` instead of separated `GameplayMode` (`Exploration/Escape/Combat/Horror`) + `LocomotionState` (`Idle/Moving/Sprinting/Airborne/Vaulting/Sliding/Dodging/Staggered`) with external hooks (`G5` / ChatGPT review).
  2. `CameraRig.gd` lacks `CameraProfile` modes, pitch limits, look-ray hook, and escape look-ahead.
  3. `TouchInput.gd` lacks preserved `camera_look` intent channel and focus-loss touch reset (`NOTIFICATION_APPLICATION_FOCUS_OUT` / `PAUSED`).
  4. Layout/Cutout mismatch with verified `TECNO BG6` (`1612x720`, `320 dpi` = `2.0x`, `80 px` notch cutout, `ro.config.low_ram=true`): `ns_002a` hardcodes `1280x576` and places buttons at top-right edge (`y=0`, `h=64`) without `DisplayServer.get_display_safe_area()` inset or `PRIVATE` watermark (`BUILD-1`).
  5. Missing `export_presets.cfg` (`PRIVATE_DEV` vs `SHARE`) and GitHub Actions workflow (`Godot 4.3` + SDK `34` + NDK `r23c`).
  6. Folder paths use `data/tuning.json` instead of initialized `E:\NEIGHBORHOOD_SURVIVAL\Game\configuration\tuning.json`.
