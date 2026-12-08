# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

- **Current Project Phase**: Phase 2 / Milestone 01 Implemented & Locally Verified -> Pending CI APK & Physical Device Acceptance (`TASK_002A` frozen)
- **Current Active Task**: `TASK_002A` — Greybox Third-Person Controller, Camera Rig, Touch Input & Telemetry (`AWAITING_ACCEPTANCE` / `NEEDS_HUMAN` for GitHub Actions APK export & `TECNO BG6` real-device test); `TASK_002B` (`Escape Run Chunks, Vaulting & Fight Trigger`) staged in `PLANNING`.
- **Current Verified Status**:
  - **Git Repository Initialized (`Action 1`)**: Git repository initialized at `E:\NEIGHBORHOOD_SURVIVAL\` (`main` @ `3256e0e`; active feature branch `task/002a-greybox-controller`) with `.gitignore` excluding `Docs/` (190 local RE files preserved untouched locally), `Game/.godot/`, `Builds/*`, `Game/configuration/build_info.json`, APKs/keystores, and keeping `Game/export_presets.cfg`.
  - **Clean Godot 4.3 `TASK_002A v2` Implementation Complete (`REV-04`, `2026-12-08`)**: Delivered all `7` Gemini 4 Neon High Micro-Batches (`A–G`, `22` files across `Game/` + `.github/workflows/build_android_private_dev.yml` + `.gitignore`) plus 3 coordinator verification hardening fixes (`SubViewportContainer.stretch=false` scaling fix in `main.gd`/`main.tscn`, clear `z=3` sprint spawn in `headless_test.gd`, and CI keystore/package/APK-JSON checks).
  - **All Local Verification & Repo Guards Passing (`2026-12-08`)**: Verified via `Godot_v4.3-stable_win64_console.exe`: `--headless --import` (`EXIT 0`), `-s res://tests/tuning_schema_test.gd` (`27/27 PASS, EXIT 0`, `TUNING_OK schema=2 keys=117`), `-s res://tests/headless_test.gd` (`57/57 PASS, EXIT 0`, `SWIPE_TEST_SUMMARY 50/50`, `PERF_RELOAD_FINISH delta_orphans=0`), ANGLE `--rendering-driver opengl3 --quit` (`EXIT 0`, zero warnings), and `verify_all_guards.py` (`PASS`, zero forbidden identifiers in `player.gd`, zero binaries in `Game/`, `Docs/` untracked). Results saved in `04_TESTING/TEST_RESULTS/TASK_002A_V2_VERIFICATION.md` and `Reports/BUILD_REPORT_002A.md`.
  - **Independent Verification & Design Gate Complete (`REV-05`, `2026-12-08`)**: DeepSeek (`DeepThink`) returned **`PASS_FOR_CI_AND_DEVICE`** (`RESPONSE_04_DEEPSEEK_VERIFICATION.md`); ChatGPT (`Think`) returned **`002A: Conditional PASS — ready for device validation`** & **`002B: Architecture approved in principle — specification needed`** (`RESPONSE_05_CHATGPT_EVALUATION.md`), holding merge of `task/002a-greybox-controller` strictly until CI APK + `TECNO BG6` real-device checks pass.
  - **Phase 3 (`TASK_002B`) & CC0 Library Checklist Staged (`2026-12-08`)**: Prepared `02_TASKS/TASK_002B_ESCAPE_RUN_CHUNKS/{TASK_CARD.md, HANDOFF_01_CLAUDE_SPEC.md}` and `03_ASSETS/ASSET_RESEARCH/CC0_SOURCING_AND_VALIDATION_CHECKLIST.md` (`Asset_Library/` untouched for Godot/Unity/Unreal portability).
- **Latest Completed Milestone**:
  - Gate 0 hardware/engine feasibility confirmed.
  - `Game Decision Sheet v0.2` approved by Owner (`2026-12-06`).
  - `Studio_Pipeline/`, Git repo, and clean `Game/` starter initialized (`2026-12-06`).
  - `TASK_002A v2` specification, independent audit, full Gemini 4 Neon High Micro-Batch implementation (`22` deliverables), `84/84` local automated Godot `4.3` checks, DeepSeek verification (`PASS_FOR_CI_AND_DEVICE`), and ChatGPT Milestone 01 review completed (`2026-12-08`).
- **Latest Tested Commit or Revision**:
  - Active implementation on branch `task/002a-greybox-controller` (`84/84` local Godot `4.3.stable` tests + ANGLE boot + CI YAML/repo guards verified `2026-12-08`).
- **Outstanding Blockers (`NEEDS_HUMAN`)**:
  1. **GitHub Remote & CI APK Run (`ACT-009`)**: No GitHub remote repo exists yet under `muhammadlatif9292-PK`; Owner must authorize creating a **private** GitHub repo, pushing `main` + `task/002a-greybox-controller`, and triggering `.github/workflows/build_android_private_dev.yml` to build & verify the `PRIVATE_DEV` APK.
  2. **Physical `TECNO BG6` Acceptance Playtest (`ACT-010`)**: Phone (`109973341V002618`) is not currently plugged in via USB; Owner must install the `PRIVATE_DEV` APK via `adb install -r` and run the tactile 50-swipe harness, safe-area/cutout visual check, focus-out/reload checks, and 10-minute `PERF` session (`p95 <= 33.3 ms`).
  3. **Creative `[OPEN]` & Physical Recordings (`ACT-011`, Non-Blocking for 002B)**: Owner prayer/wudu posture recordings, parental consents (`K1`), and `[OPEN]` Bible items (`S10–S14`, `G13`, `P8`, `A4`, working title).
- **Next Authorized Action**:
  - Owner reviews morning `BUILD_REPORT_002A.md` + `TASK_002A_V2_VERIFICATION.md`, authorizes creating a **private** GitHub repository + pushing `task/002a-greybox-controller`, downloads & installs the CI `PRIVATE_DEV` APK on `TECNO BG6`, and pulls `perf.csv` / `swipe_test.csv` so `TASK_002A` can merge and `TASK_002B` (`HANDOFF_01_CLAUDE_SPEC.md`) launches.
- **Last Update Date**: 2026-12-08T02:50:00+05:00
