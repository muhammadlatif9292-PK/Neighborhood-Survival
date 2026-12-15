# BUILD_REPORT_002A — Greybox Controller v2 (`PRIVATE_DEV`)

- **Task ID:** `TASK_002A`
- **Branch:** `task/002a-greybox-controller`
- **Build Profile:** `PRIVATE_DEV` (primitive greybox only — no `SHARE` assets, `Docs/` gitignored)
- **Engine:** Godot `4.3.stable` (`gl_compatibility`, `arm64-v8a` Android export preset configured)
- **Target Baseline Device:** `TECNO BG6` (Spark Go 2024, Android 13 Go, Unisoc T606, Mali-G57, 1612x720 @ 320 dpi, 80 px top cutout, 3.68 GiB RAM)

---

## 1. Local & Automated Verification Status (Verified 2026-12-08)

| Check | Status | Metric / Evidence |
|---|---|---|
| Repo & Decoupling Guards (`verify_all_guards.py`) | **PASS** | `GUARDS_EXIT=0` (YAML valid, pinned SHAs, `Docs/` untracked, zero media binaries in `Game/`, zero forbidden tokens in `player.gd`, zero ellipses) |
| Godot 4.3 Headless Import (`--headless --import`) | **PASS** | `IMPORT_EXIT=0` |
| Tuning Schema v2 Suite (`tuning_schema_test.gd`) | **PASS** | `27/27 passed (0 failed)`, `TUNING_OK schema=2 keys=117 sha256=d8e814274cd3`, `SCHEMA_EXIT=0` |
| Controller & Overlay Suite (`headless_test.gd`) | **PASS** | `57/57 passed (0 failed)`, `SWIPE_TEST_SUMMARY passed=50/50`, `PERF_RELOAD_FINISH count=1 delta_orphans=0`, `HEADLESS_EXIT=0` |
| Desktop ANGLE OpenGL ES 3.0 Boot (`--rendering-driver opengl3 --quit`) | **PASS** | `ANGLE_EXIT=0`, zero shader or SubViewport warnings |

*(Note: Under `--headless` dummy renderer only, Godot 4.3 prints `mesh_get_surface_count` dummy notices for unrendered primitive meshes; zero errors appear under ANGLE OpenGL ES 3.0.)*

---

## 2. GitHub Actions CI (`PRIVATE_DEV` APK) — `PENDING_CI_RUN`

- **Workflow File:** `.github/workflows/build_android_private_dev.yml` (`workflow_dispatch`, `ubuntu-22.04`, OpenJDK 17 Temurin, Android SDK 34 + Build Tools 34.0.0 + NDK `23.2.8568313` + CMake `3.10.2.4988404`, Godot `4.3-stable` SHA512-verified)
- **Export Preset:** `Game/export_presets.cfg` (`com.neighborhood.survival.privatedev`, `arm64-v8a` only, `use_gradle_build=false`, debug signed)
- **APK File:** `PENDING_CI_RUN` (awaiting Owner GitHub repo creation & push authorization)
- **APK Size / SHA-256:** `PENDING_CI_RUN`
- **`aapt2` Badging / `apksigner verify`:** `PENDING_CI_RUN`

---

## 3. Physical Hardware Run (`TECNO BG6`) — `PENDING_DEVICE_RUN`

| Hardware Metric | Target (`PERFORMANCE_TARGETS.md`) | Observed (`TECNO BG6`) |
|---|---|---|
| Target Device Serial / OS | `TECNO BG6` Android 13 Go | `PENDING_DEVICE_RUN` |
| Default Render Preset | `576p` (`1290x576`), fallback `[720, 432, 324]` | `PENDING_DEVICE_RUN` |
| 10-Min Session `avg_ms` / `p95_ms` / `p99_ms` | `<= 33.3 ms` (30 fps) | `PENDING_DEVICE_RUN` |
| Over-Budget Frame Fraction | `<= 1%` | `PENDING_DEVICE_RUN` |
| Guided Swipe Test Accuracy | `>= 47/50` while left thumb steers | `PENDING_DEVICE_RUN` *(50/50 simulated headless pass)* |
| Watermark & `96x96 px` Overlay Safe Area | Visible `PRIVATE_DEV`, clear of 80 px cutout | `PENDING_DEVICE_RUN` *(verified in headless overlay suite)* |
| Scene Reload Leak Check (`RELOAD`) | `delta_orphans == 0` | `PENDING_DEVICE_RUN` *(0 delta orphans in headless reload)* |
| Human Feel Verdict | Owner playtest sign-off | `PENDING_DEVICE_RUN` |
