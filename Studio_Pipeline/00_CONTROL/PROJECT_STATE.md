# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

## 1. Current Project Phase

- **Active Work Order:** **`TASK_006` (Act 1 World Lab Repair & Default Launch Switch) MERGED ON `main`** — synced with `TASK_005A` (`2c3af60`), `TASK_006` (`798228d`), and companion React app (`src/`).
  - **`TASK_005A` (`2c3af60`):** Mode-switch touch clearing, multi-owner HUD ignore-rect registry (`GUARD_7B`), CI parity (`459` assertions, CI run `48506412268` green), `DEC-019..023` doc reconciliation.
  - **`TASK_006` (`798228d`):** **`IMPLEMENTED` + `LOCALLY ENGINE-TESTED` (`544/544`)** — Repaired Act 1 playable world lab ([act1_world_lab.tscn](Game/scenes/act1_world_lab.tscn) + [PrologueBuilder.gd](Game/scripts/PrologueBuilder.gd)): deferred world build, single real `Player`/`CameraRig`/`TouchInput`/`GameplayRouter`, sealed bedroom/wudu/living/kitchen/foyer/porch, `16.5 m` court, 4-bend concealed connector, Layer-8/`HOSTILE` infected pursuit + first-contact stagger; `85/85` Act 1 engine checks + `459/459` existing = **`544/544` PASS** (`22/22` static pre-switch; `ALL_LOCAL_REPO_GUARDS: PASS` incl. `GUARD_7B` + `GUARD_7C_PROJECT_MAIN_SCENE_ONLY` after `DEC-024` launch switch).
  - **Android CI & Device Status:** GitHub Actions Run `49321051606` on `task/006-act1-world-lab-repair` did not start due to GitHub billing/spending limit (`main` Android APK CI + `TECNO BG6` device smoke are **PENDING**). Story beats after first-contact stagger (`unarmed brawl`, `Escape Run` handoff, `bandage`, `mildly infected child`, `jammed revolver`, `hollow steel pipe`, indoor camera profile, `BUILD-2` visual/audio slots) remain `OPEN`/next milestone (`TASK_007`).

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

## 3. Asset Pipeline Status (`Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv`)

- **`Asset_Library/00_CLEARED_SOURCE/`** (`AST-0007..AST-0011`, **`CC0_VERIFIED`** `12/12 valid`): Quaternius `Mannequin` (`1.83m`, 46 Godot anims `.gltf`), `3DGodotRobot.glb`, PolyHaven CC0 road/barricade props (`concrete_road_barrier`, `covered_car`, `Barrel_01`), and 32 CC0 essential SFX with license proof texts. Kept strictly outside `Game/` on pure-greybox `task/*` branches (`Guard 3`).
- **`Asset_Library/01_PRIVATE_PROTOTYPE/` & local PC `Docs/`**: Strictly `.gitignore`d and excluded from GitHub/AI Studio working copy (`Guard 1`).
- **`Game/scripts/PrologueBuilder.gd`**: Preserved unintegrated as creative reference only (not wired into `main.tscn` or tests).

## 4. Still Open & Human Gates (`NEEDS_HUMAN`)

1. **Unblock Android CI & Smoke Test Act 1 on `TECNO BG6`:** Resolve GitHub Actions billing/spending limit (or use local/Colab Android export) to build `PRIVATE_DEV` APK from `main` (`run/main_scene = res://scenes/act1_world_lab.tscn`), then profile `p95_ms <= 33.3 ms`, thermals, and touch controls on `TECNO BG6`.
2. **Still Open Creative / Design / Faith & Integration Items:** Outbreak/cordon cause (`S11`), exact dream-waking ending (`S13`), world architecture (`S14`), revolver ammo/empty-revolver/hollow-pipe details (`G13`), Owner prayer/wudu reference recordings (`PRAYER-3`) & faith details (`P8`), hero language/music (`A4`), parental consents (`K1`), `INDOOR` `CameraProfile` tuning, `CombatRouter` + `CombatDebugPanel.bind_touch_input()` + `ChunkManager` live Act 1 integration (`TASK_007`), `BUILD-2` visual/audio slots, and companion React dashboard (`src/`) sync.
- **Last Update Date**: `2026-12-15`
