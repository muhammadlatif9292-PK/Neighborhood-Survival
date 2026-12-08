# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

- **Current Project Phase**: Milestone 01 (`TASK_002A`) Frozen for Phone Check + Milestone 02 (`TASK_002B Stage A`) Implemented & Verified Overnight
- **Current Active Task**:
  - `TASK_002A` (`task/002a-greybox-controller` @ `e8e9c41`, tag `milestone-01-002a-e8e9c41`): **FROZEN** (`AWAITING_ACCEPTANCE` / `NEEDS_HUMAN` for GitHub Actions APK export & `TECNO BG6` physical test).
  - `tooling/002a-device-harness` (@ `8aa3f7a`): **COMPLETE** (Morning `TECNO BG6` dry-run ADB harness `verify_002a_device.ps1`, report template, and offline `Asset_Library` Python validator `3/3` unit tests PASS).
  - `TASK_002B Stage A` (`task/002b-escape-run-chunks` stacked on `milestone-01-002a-e8e9c41`): **STAGE A COMPLETE (`180/180` automated tests + `chunk_lab` ANGLE PASS + DeepSeek `PASS_STAGE_A`)**; **Stage B remains LOCKED behind morning `TECNO BG6` gate**.
- **Current Verified Status**:
  - **Git Repository Structure (`E:\NEIGHBORHOOD_SURVIVAL\`)**:
    - `main` (`3256e0e`): clean starter base.
    - `task/002a-greybox-controller` (`e8e9c41`, tag `milestone-01-002a-e8e9c41`): **FROZEN** `TASK_002A v2` baseline (`84/84` tests, ANGLE boot `0`, DeepSeek `PASS_FOR_CI_AND_DEVICE`, ChatGPT `Conditional PASS`).
    - `tooling/002a-device-harness` (`8aa3f7a`): ADB device verification script (`HARNESS_DRYRUN_EXIT=0`), `BUILD_REPORT_002A_TEMPLATE.md`, `validate_assets.py` + `tests/test_validate_assets.py` (`3/3` PASS), Track 2/4 schema contracts outside `Game/`.
    - `task/002b-escape-run-chunks`: **Stage A ONLY** (`ChunkDefinition`, `ChunkLibrary`, `ChunkSocket`, `ChunkPairValidator`, `chunk_01..08`, `chunk_pairs.json` [`63/64 OK`, `chunk_08->chunk_07` rejected `PROFILE_INCOMPAT`], `RunDirector`, `ChunkManager`, `VaultLayers`/`VaultObstacle`/`VaultQuery`/`VaultSensor`, `chunk_lab.tscn`, `tuning.json` append-only `175` keys, CI workflow guards, S1 `46/46` + S2 `50/50` + golden seeds `1001`/`1017`). Protected `002A` files (`player.gd`..`project.godot`) show **0 diffs** vs `milestone-01-002a-e8e9c41`.
  - **All Local Verification & Repo Guards Passing (`2026-12-08`)**: Verified via `Godot_v4.3-stable_win64_console.exe`: `--headless --import` (`EXIT 0`), `tuning_schema_test.gd` (`27/27 PASS`), `headless_test.gd` (`57/57 PASS`), `test_chunk_run.gd` (`46/46 PASS`, `update_progress mean=0.0693 ms`), `test_vault_sensor.gd` (`50/50 PASS`, `mean_query_ms=0.4093 ms`), `chunk_lab.tscn` headless & ANGLE `--rendering-driver opengl3 --quit` (`EXIT 0`), and `verify_all_guards.py` (`10/10 PASS`, `0` protected `002A` changes). Aggregate: **`180/180` assertions PASS**, DeepSeek Stage A verdict **`PASS_STAGE_A`**.
- **Latest Completed Milestone**:
  - `TASK_002A v2` frozen (`e8e9c41`), `tooling/002a-device-harness` (`8aa3f7a`), and `TASK_002B Stage A` fully implemented & verified overnight (`2026-12-08`) per `RESPONSE_00_CHATGPT_OVERNIGHT_PLAN.md`.
- **Latest Tested Commit or Revision**:
  - `task/002a-greybox-controller` @ `e8e9c41` (`84/84` + ANGLE); `tooling/002a-device-harness` @ `8aa3f7a` (`HARNESS_DRYRUN_EXIT=0`, `3/3` asset validator); `task/002b-escape-run-chunks` @ Stage A completion (`180/180` + ANGLE + DeepSeek `PASS_STAGE_A`).
- **Outstanding Blockers (`NEEDS_HUMAN`)**:
  1. **GitHub Remote & CI APK Run (`ACT-009`)**: Authorize creating **private** GitHub repo under `muhammadlatif9292-PK`, pushing branches (`task/002a-greybox-controller`, `tooling/002a-device-harness`, `task/002b-escape-run-chunks`), and running `.github/workflows/build_android_private_dev.yml` against frozen `milestone-01-002a-e8e9c41` (`002A`).
  2. **Physical `TECNO BG6` Acceptance Playtest (`ACT-010`)**: Plug `TECNO BG6` via USB, run `Studio_Pipeline/04_TESTING/verify_002a_device.ps1` after installing `002A PRIVATE_DEV` APK, verify `50`-swipe harness (`>= 47/50`), cutout/safe-area UI, and 10-min `PERF` (`p95 <= 33.3 ms`) to unlock `TASK_002B Stage B`.
  3. **Creative `[OPEN]` & Physical Recordings (`ACT-011`, Non-Blocking for Stage B)**: Owner prayer/wudu posture recordings, parental consents (`K1`), and `[OPEN]` Bible items (`S10–S14`, `G13`, `P8`, `A4`, working title).
- **Next Authorized Action**:
  - Morning Owner check: authorize GitHub push + CI APK export on frozen `milestone-01-002a-e8e9c41`, connect `TECNO BG6` via USB, run `verify_002a_device.ps1`, and approve unlocking `TASK_002B Stage B` (`player.gd` vaulting + `FightGate` + `fight_test_arena.tscn`) once `002A` device checks pass (workable autonomously during school hours once unlocked!).
- **Last Update Date**: 2026-12-08T03:50:00+05:00
