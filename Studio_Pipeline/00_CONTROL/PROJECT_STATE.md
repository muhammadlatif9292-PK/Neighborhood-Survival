# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

## 1. Current Project Phase

- **Active Work Order:** **`TASK_005A` (Project Hardening)** on isolated branch `task/005a-project-hardening` (branched from `milestone-04-combat-loop-cad4a21`).
  - **Batch `005A-1` (CI Parity):** **`CI VERIFIED`** — Commit `2225c60`, GitHub Actions Run `#14` ([`48337795826`](https://github.com/muhammadlatif9292-PK/Neighborhood-Survival/actions/runs/48337795826), `Success`, `3m 23s`, `1` APK artifact). Added `fetch-depth: 0` + `fetch-tags: true`, Guard 5 `combat_loop_test.tscn` coverage, `test_combat_loop.gd` (`S8`), and `combat_loop_test.tscn` smoke boot.
  - **Batch `005A-2` (Mode-Switch Touch Clearing):** **`IMPLEMENTED` + `LOCALLY TESTED`** — `GameplayRouter.set_mode()` atomically clears active touches & movement intent on genuine mode changes + regression tests `66–69` in `headless_test.gd` (`74/74` headless suite passed, exit `0`; repository guards PASS). **Ubuntu CI: PENDING. Android device acceptance: PENDING.**
  - **Batch `005A-3` (Multi-Owner HUD Ignore-Rect Registry):** **`IMPLEMENTED` + `LOCALLY TESTED`** — Keyed registry in `TouchInput` (legacy `clear_ignore_rects()` removes only the default owner), migrated `DebugOverlay` and `CombatDebugPanel`, regression tests `70–74` in `headless_test.gd`, and narrow `GUARD_7` exception + `GUARD_7B` replacement contract guard in `verify_all_guards.py` (`74/74` headless suite passed, exit `0`; repository guards incl. `GUARD_7B` and expanded Guard 5 PASS). **`S8` `test_combat_loop.gd`: PENDING. Ubuntu CI: PENDING. Android device acceptance: PENDING.**
  - **Batch `005A-4` (Documentation Reconciliation):** **`IMPLEMENTED` + `LOCALLY REVIEWED`** — Appended `DEC-019..023` (`DEC-001..018` verified unchanged), reconciled `GAME_BIBLE.md` (`S10`, `S12`, `G3`, `G4B`) and `PROJECT_STATE.md`. Repository guards PASS. **Ubuntu CI: PENDING.** Companion React dashboard (`src/`) intentionally untouched (scheduled as separate task after `TASK_005A` CI passes).
  - **Local run caveats (not a clean performance pass):** the `74/74` headless run (exit `0`) also printed `PERF_SUMMARY verdict=WARN` (test `52` itself passed) and repeated headless dummy-renderer messages (`Parameter "m" is null` at `mesh_get_surface_count`) around the performance reload checkpoint and after the test summary. Neither changed an assertion result or the exit code; the messages are neither suppressed nor yet investigated. `TASK_005A` is **not** complete.

## 2. Truthful Verification Ledger (Strict Status Separation)

| Item / Milestone                                                                           | Approved             | Implemented     | Locally Tested  | CI Verified                                                  | Device Accepted (`TECNO BG6`)         |
|:------------------------------------------------------------------------------------------ |:--------------------:|:---------------:|:---------------:|:------------------------------------------------------------:|:-------------------------------------:|
| **`TASK_002A v3`** (`287a339`, `milestone-01-002a-v3-287a339`)                             | YES (`DEC-015`)      | YES             | YES (`94/94`)   | YES (`47971181628`)                                          | **YES** (`20261208_morning_002a_v3/`) |
| **`TASK_002B Stage B`** (`12e6562` / CI `4fd3b36`, `milestone-02-002b-stageB-12e6562`)     | YES (`DEC-016`)      | YES             | YES (`247/247`) | YES (`47981443204`)                                          | **PENDING_DEVICE_RUN**                |
| **`TASK_003`** (`8eda6be`, `milestone-03-foundation-8eda6be`)                              | YES (`DEC-017`)      | YES             | YES (`389/389`) | YES (`48025580281`)                                          | **PENDING_DEVICE_RUN**                |
| **Isolated Showcase** (`showcase/002b-cc0-mannequin`, `9f4c86f` / `e2625e2`, never merged) | YES (`DEC-016`)      | YES             | YES (`262/262`) | YES (`48029011251`)                                          | **PENDING_DEVICE_RUN**                |
| **`TASK_004`** (`6806f21` / `fea7f17` / `cad4a21`, `milestone-04-combat-loop-cad4a21`)     | YES (`DEC-018`)      | YES             | YES (`450/450`) | YES (`48082561286` base; full `S8` parity via `48337795826`) | **PENDING_DEVICE_RUN**                |
| **`TASK_005A-1` (CI Parity)** (`task/005a-project-hardening` @ `2225c60`)                  | YES (`DEC-023`)      | YES             | PC Guards       | **YES** (`48337795826`)                                      | **PENDING_DEVICE_RUN**                |
| **`TASK_005A-2` (Mode-Switch Touch Clear)**                                                | YES (`DEC-021`)      | YES (AI Studio) | YES (`74/74`)   | **PENDING**                                                  | **PENDING_DEVICE_RUN**                |
| **`TASK_005A-3` (Multi-Owner HUD Registry + `GUARD_7B`)**                                  | YES (`DEC-021`)      | YES (AI Studio) | YES (`74/74`)   | **PENDING**                                                  | **PENDING_DEVICE_RUN**                |
| **`TASK_005A-4` (Doc Reconciliation `DEC-019..023`)**                                      | YES (`DEC-019..023`) | YES (AI Studio) | Reviewed (Docs) | **PENDING**                                                  | N/A                                   |

## 3. Asset Pipeline Status (`Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv`)

- **`Asset_Library/00_CLEARED_SOURCE/`** (`AST-0007..AST-0011`, **`CC0_VERIFIED`** `12/12 valid`): Quaternius `Mannequin` (`1.83m`, 46 Godot anims `.gltf`), `3DGodotRobot.glb`, PolyHaven CC0 road/barricade props (`concrete_road_barrier`, `covered_car`, `Barrel_01`), and 32 CC0 essential SFX with license proof texts. Kept strictly outside `Game/` on pure-greybox `task/*` branches (`Guard 3`).
- **`Asset_Library/01_PRIVATE_PROTOTYPE/` & local PC `Docs/`**: Strictly `.gitignore`d and excluded from GitHub/AI Studio working copy (`Guard 1`).
- **`Game/scripts/PrologueBuilder.gd`**: Preserved unintegrated as creative reference only (not wired into `main.tscn` or tests).

## 4. Still Open & Human Gates (`NEEDS_HUMAN`)

1. **Commit, `S8` & Ubuntu CI Verification for Batches `005A-2..005A-4`:** `verify_all_guards.py` and the headless suite (`74/74`) have passed locally. Next: owner commits the approved nine-file batch after review, then runs `S8` (`test_combat_loop.gd`; its working-tree precondition on frozen-baseline files, including `touch_input.gd`, `gameplay_router.gd` and `debug_overlay.gd`, needs the intentional modifications committed; the milestone-03 ancestry check already exits `0`), then pushes and verifies green Ubuntu CI before declaring `TASK_005A` complete. The full-suite total (previously projected as `459/459`) is not established until `S8` also runs.

2. **Physical `TECNO BG6` Playtest Gate:** Smoke-test `TASK_004` / `TASK_005A` `PRIVATE_DEV` APK + isolated Showcase APK on `TECNO BG6` (`<= 33.3 ms` p95, cutout safety, Free vs Escape touch feel).

3. **Still Open Creative / Design / Faith Items:** Outbreak/cordon cause (`S11`), exact dream-waking final scene (`S13`), world architecture tie-breaker (`S14`), exact revolver ammo count (`3` is `[TEST]` prototype candidate only), empty-revolver behavior & hollow steel pipe mechanics/stats/discovery (`G13`), Owner prayer/wudu reference recordings (`PRAYER-3`) & unresolved religious details (`P8`), hero spoken language/music (`A4`), written parental consents (`K1`), and separate companion React dashboard (`src/`) sync after `TASK_005A` CI passes.
4. **Separately Scoped Future Integration Item (not part of `TASK_005A`):** `CombatDebugPanel.bind_touch_input()` has an explicit call in `headless_test.gd` but not in the production main-scene binding path. `CombatLoopHost` retrieves the panel and passes it to `CombatRouter.bind_debug_ui()`, which connects only `action_requested` and does not bind `TouchInput`; `main.gd` does not instantiate `CombatLoopHost` or `CombatDebugPanel`; `combat_loop_test.tscn` is an isolated combat test fixture. The headless test and the isolated fixture are therefore **not** proof of live main-scene binding. Wiring the panel's ignore-rect registration into the live scene needs its own scoped task.

- **Last Update Date**: `2026-12-10`
