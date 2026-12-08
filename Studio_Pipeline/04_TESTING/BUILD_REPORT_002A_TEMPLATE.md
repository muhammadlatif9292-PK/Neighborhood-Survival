# BUILD_REPORT_002A_TEMPLATE — Physical Device Acceptance (`TECNO BG6`)

> Generated cleanly for automated or manual collection by `verify_002a_device.ps1`. Missing or unverified metrics MUST remain `NOT_COLLECTED` (never inferred or marked `PASS`).

- **Run Timestamp (UTC):** `{{RUN_TIMESTAMP_UTC}}`
- **Git Baseline:** `{{GIT_COMMIT_AND_TAG}}` (`task/002a-greybox-controller`)
- **Mode Executed:** `{{EXECUTION_MODE}}`
- **Raw Evidence Directory:** `{{RAW_EVIDENCE_DIR}}`

---

## 1. Device & APK Preflight Telemetry

| Field | Expected (`TECNO BG6` Baseline) | Observed Output |
|---|---|---|
| ADB Device Serial | `109973341V002618` (or active `TECNO BG6`) | `{{DEVICE_SERIAL}}` |
| Device Model / Hardware | `TECNO BG6` (`Unisoc T606`, `arm64-v8a`) | `{{DEVICE_MODEL}}` |
| Android OS / SDK | Android `13` (Go, `low_ram=true`) | `{{ANDROID_VERSION}}` |
| Display Size & Density | `1612x720` (`720x1612`) @ `320 dpi` | `{{DISPLAY_INFO}}` |
| Target Package ID | `com.neighborhood.survival.privatedev` | `{{PACKAGE_ID}}` |
| Installed Package Version | `versionName=002a-v2` | `{{INSTALLED_VERSION}}` |
| APK Size / SHA-256 | `< 150 MB` debug arm64-v8a | `{{APK_INFO}}` |

---

## 2. Pulled Telemetry & Automated Logcat Inspection

| Metric / Artifact | Target | Collected Value |
|---|---|---|
| `user://perf.csv` Retrieved | File present with 1 Hz rows (`>= 600` for 10 min) | `{{PERF_CSV_STATUS}}` |
| `user://perf_summary.txt` Retrieved | `PERF_SUMMARY verdict=PASS` | `{{PERF_SUMMARY_TEXT}}` |
| Observed `avg_ms` / `p95_ms` / `max_ms` | `p95 <= 33.3 ms`, `over_budget <= 1%` | `{{PERF_TIMINGS}}` |
| Static Memory / Available Sys RAM | Lean PSS, no leak across session | `{{MEM_STATS}}` |
| `user://swipe_test.csv` Retrieved | `>= 47 / 50` accuracy while left thumb steers | `{{SWIPE_CSV_STATUS}}` |
| `logcat` Boot / `TUNING_OK` Marker | `TUNING_OK schema=2 keys=117` | `{{LOGCAT_TUNING_MARKER}}` |

---

## 3. Manual Owner Verification Checklist (Physical Touchscreen Mandatory)

*(Automated ADB cannot simulate simultaneous two-thumb touchscreen ergonomics; complete these checks interactively on `TECNO BG6` before merging `002A`.)*

- [ ] **Simultaneous Two-Thumb 50-Swipe Test:** Left thumb continuously steers while right thumb performs `SWIPE` harness -> `{{PHYSICAL_SWIPE_SCORE}}` (`target >= 47/50`).
- [ ] **Safe Area & `80 px` Cutout Clearance:** Top `4x2` `DebugOverlay` buttons (`>= 96x96 px`) avoid notch/cutout completely and `RES` presets `[720, 576, 432, 324]` preserve overlay size cleanly.
- [ ] **Focus-Loss & Background Resume:** Press Android Recents/Home mid-steer and return -> zero stuck movement; stale release ignored cleanly.
- [ ] **Scene Reload Leak & Hitch Check:** Tap `RELOAD` 3x cleanly -> `delta_orphans == 0`, no permanent crash/freeze.
- [ ] **10-Minute Sustained Playtest (`576p` @ `30 FPS`):** Smooth camera framing in Exploration/Escape, acceptable thermal comfort, `LOG` session completed cleanly.
