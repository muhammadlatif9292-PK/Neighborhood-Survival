# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

## 1. Current Project Phase

- **Active Work Order:** **`TASK_007` (Act 1 Survival Loop) MERGED ON `main`** — built and audited with DeepSeek (`PASS`), stacked cleanly on `TASK_005A` (`2c3af60`), `TASK_006` (`798228d` + `DEC-024`), and companion React app (`src/`).
  - **`TASK_007` (`task/007-act1-survival-loop` @ `e8d7174` / `d5430da`, `DEC-025`):** **`IMPLEMENTED` + `LOCALLY ENGINE-TESTED` (`577/577`)** — Added [Act1SurvivalController](Game/scripts/act1_survival_controller.gd), [Act1SurvivalHud](Game/scripts/act1_survival_hud.gd) (`layer=9`, separate `&"act1_survival_hud_passive"` / `&"act1_survival_hud_shove"` ignore keys), pure-physics `apply_shove()` (`SafetyTargetFilter.filter_melee_targets`, zero HP damage to adults), `EscapeBarricade` breach opening (`AvenueNorthRowWest/East`, bollards `x=20..28`, shifted `AvenueWreckCarB` at `(-22.0, 0.65, -85.2)`), one-shot Escape State Machine (`NONE -> ESCAPE_READY -> ESCAPING -> COMPLETED`), `ChunkManager.start_run()` (`origin.y=0.0`) & `stop_run()` -> `physics_frame` -> barricade restore -> Safe Pocket return with wounded HP (`0` regen), plus `18` `survival.*` `[TEST]` keys and CI test step.
  - **`TASK_007` Anchors & Audit Notes (DeepSeek `PASS`):**
    1. **Live Spawn / Anchor Coordinates:** First adult spawns at `INFECTED_SPAWN = (10.0, 0.06, -87.0)` (on Avenue inside `-34..+34`); death respawns at `RESPAWN_POS = (9.0, 0.06, -74.0)` (`1.5 s` invuln); escape returns to `SAFE_POCKET_POS = (28.0, 0.06, -81.0)`. Legacy `act1_world_layout.json` `(42..49, -55)` coords are superseded by `PrologueBuilder.gd`.
    2. **Shove -> `ESCAPE_READY`:** Landing 1 shove unlocks `ESCAPE_READY` even at full HP (intentional tutorial onboarding).
    3. **Contact Pacing (`[TEST]`):** With `invuln_after_hit_s = 1.0`, `contact_damage = 20.0`, `contact_cooldown_s = 1.5`, sustained contact kills in ~`6.0 s` (`escape_ready` at `3.5 s` chase or `<= 30 HP`). Re-tune after `TECNO BG6` playtest.
    4. **Post-Completion Respawn (`TASK_008` gate):** `_escape_completed_once` makes death unreachable today; when hazards arrive in `TASK_008`, decide respawn anchor `(9, -74)` vs `(28, -81)`.
    5. **Chunk-Run Hazards (`TASK_008` constraint):** No hazards exist in chunks yet; any `TASK_008+` chunk death MUST call `chunk_mgr.stop_run()` before respawn.
    6. **Safe Pocket Spatial Beat:** `(28, -81)` sits `10 m` south of `(24, -91)` barricade; anchor clearly with Breach/Bandage narrative cue in `TASK_008`.
  - **Verification (`task/007` + `main`):** **`577/577` PASS** across 11 Godot suites (`30` schema + `74` headless + `46` chunk + `50` vault_sensor + `21` player_vault + `35` fight_gate + `100` safety_prayer + `42` combat_foundation + `61` combat_loop + `85` act1_world_lab + `33` act1_survival), `6/6` ANGLE boots `EXIT=0`, `ALL_LOCAL_REPO_GUARDS: PASS`; note `verify_act1_world_lab_static.py` `S19` flags `Game/project.godot` diff against pre-`DEC-024` manifest (`S01..S18` and `S20..S22` ALL PASS, `S12` token-clean).
  - **Android CI & Device Status:** GitHub Actions billing/spending limit blocked `TASK_006` Run `49321051606`; `TASK_007` Android APK build + `TECNO BG6` physical playtest remain **PENDING**.

## 2. Truthful Verification Ledger (Strict Status Separation)

| Item / Milestone                                                                           | Approved             | Implemented     | Locally Tested  | CI Verified                                                  | Device Accepted (`TECNO BG6`)         |
|:------------------------------------------------------------------------------------------ |:--------------------:|:---------------:|:---------------:|:------------------------------------------------------------:|:-------------------------------------:|
| **`TASK_002A v3`** (`287a339`, `milestone-01-002a-v3-287a339`)                             | YES (`DEC-015`)      | YES             | YES (`94/94`)   | YES (`47971181628`)                                          | **YES** (`20261208_morning_002a_v3/`) |
| **`TASK_002B Stage B`** (`12e6562` / CI `4fd3b36`, `milestone-02-002b-stageB-12e6562`)     | YES (`DEC-016`)      | YES             | YES (`247/247`) | YES (`47981443204`)                                          | **PENDING_DEVICE_RUN**                |
| **`TASK_003`** (`8eda6be`, `milestone-03-foundation-8eda6be`)                              | YES (`DEC-017`)      | YES             | YES (`389/389`) | YES (`48025580281`)                                          | **PENDING_DEVICE_RUN**                |
| **Isolated Showcase** (`showcase/002b-cc0-mannequin`, `9f4c86f` / `e2625e2`, never merged) | YES (`DEC-016`)      | YES             | YES (`262/262`) | YES (`48029011251`)                                          | **PENDING_DEVICE_RUN**                |
| **`TASK_004`** (`6806f21` / `fea7f17` / `cad4a21`, `milestone-04-combat-loop-cad4a21`)     | YES (`DEC-018`)      | YES             | YES (`450/450`) | YES (`48082561286` base; full `S8` parity via `48337795826`) | **PENDING_DEVICE_RUN**                |
| **`TASK_005A-1..4`** (`2c3af60`, merged into `main`) | YES (`DEC-019..023`) | YES | YES (`459/459`) | **YES** (`48506412268`) | **PENDING_DEVICE_RUN** |
| **`TASK_006` (Act 1 World Lab Repair + `DEC-024`)** (`798228d`, merged into `main`) | YES (`DEC-024` Stage 7) | YES | **YES (`544/544` + `ALL_LOCAL_REPO_GUARDS: PASS`)** | **BLOCKED (GitHub billing limit `49321051606`)** | **PENDING_DEVICE_RUN** |
| **`TASK_007` (Act 1 Survival Loop + `DEC-025`)** (`e8d7174` / `d5430da`, merged into `main`) | YES (`DEC-025` + DeepSeek `PASS`) | YES | **YES (`577/577` + `ALL_LOCAL_REPO_GUARDS: PASS`)** | **PENDING (unblock CI billing / local export)** | **PENDING_DEVICE_RUN** |

## 3. Asset Pipeline Status (`Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv`)

- **`Asset_Library/00_CLEARED_SOURCE/`** (`AST-0007..AST-0011`, **`CC0_VERIFIED`** `12/12 valid`): Quaternius `Mannequin` (`1.83m`, 46 Godot anims `.gltf`), `3DGodotRobot.glb`, PolyHaven CC0 road/barricade props (`concrete_road_barrier`, `covered_car`, `Barrel_01`), and 32 CC0 essential SFX with license proof texts. Kept strictly outside `Game/` on pure-greybox `task/*` branches (`Guard 3`).
- **`Asset_Library/01_PRIVATE_PROTOTYPE/` & local PC `Docs/`**: Strictly `.gitignore`d and excluded from GitHub/AI Studio working copy (`Guard 1`).
- **`Game/scripts/PrologueBuilder.gd` & `act1_survival_*`:** Active default game loop (`run/main_scene = res://scenes/act1_world_lab.tscn`) with `Act1SurvivalController` and `Act1SurvivalHUDLayer`.

## 4. Still Open & Human Gates (`NEEDS_HUMAN`)

1. **`Guard 3` Allowlist Decision for `TASK_008` Audio/Visual Integration:** Approve updating `Guard 3` (`GUARD_3_NO_MEDIA_IN_GAME`) to allow verified `CC0` assets (`Asset_Library/00_CLEARED_SOURCE/` -> SFX/models under `Game/assets/cc0/`) so `TASK_008` can land audio feedback, indoor camera comfort, and the Safe Pocket bandage recovery beat.
2. **Unblock Android CI & Smoke Test Act 1 (`TASK_007`) on `TECNO BG6`:** Resolve GitHub Actions billing/spending limit (or use local/Colab Android export) to build `PRIVATE_DEV` APK from `main` (`run/main_scene = res://scenes/act1_world_lab.tscn`), then verify interactive `SHOVE`, breach -> chunk escape, and `p95_ms <= 33.3 ms` on `TECNO BG6`.
3. **Still Open Creative / Design / Faith Items:** Outbreak/cordon cause (`S11`), exact dream-waking ending (`S13`), world architecture (`S14`), revolver ammo/empty-revolver/hollow-pipe details (`G13`), Owner prayer/wudu reference recordings (`PRAYER-3`) & faith details (`P8`), hero language/music (`A4`), parental consents (`K1`), and companion React dashboard (`src/`) sync.
- **Last Update Date**: `2026-12-15`
