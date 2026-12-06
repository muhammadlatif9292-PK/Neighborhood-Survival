# NEIGHBORHOOD SURVIVAL — PROJECT STATE DASHBOARD

> **Authority Rule**: This file is a concise operational dashboard only. Never use it as a replacement for `DECISION_LOG.md`, `GAME_BIBLE.md`, or task folders under `02_TASKS/`.

- **Current Project Phase**: Phase 1 / Milestone 01 Setup — Repository & Clean Godot 4.3 Starter Project Initialized (`TASK_002A`)
- **Current Active Task**: `TASK_002A` — Greybox Third-Person Controller, Camera Rig, Touch Input & Telemetry (`SPECIFICATION`)
- **Current Verified Status**:
  - **Git Repository Initialized (`Action 1`)**: New Git repository initialized at `E:\NEIGHBORHOOD_SURVIVAL\` (`main` branch) with `.gitignore` ignoring `Game/.godot/`, `Builds/*`, APKs/keystores, and `Docs/` (all 190 existing reference files in `Docs/` remain preserved untouched locally).
  - **Clean Godot 4.3 Project Initialized & Verified (`Action 2`)**: Created clean `GL Compatibility` starter project inside `E:\NEIGHBORHOOD_SURVIVAL\Game\` (`project.godot`, `icon.svg`, minimal `scenes/main.tscn`, plus `scripts/`, `resources/`, `configuration/`, `tests/`, and top-level `Reports/` and `Builds/`). Verified locally with `Godot_v4.3-stable_win64_console.exe`: `--headless --import` (`EXIT:0`), `--headless --quit` (`EXIT:0`), and `--rendering-driver opengl3 --quit` via ANGLE D3D11 (`EXIT:0`).
  - **ChatGPT Design Review Recorded (`REV-01`)**: Saved verbatim to `02_TASKS/TASK_002A_GREYBOX_CONTROLLER/RESPONSE_01_CHATGPT_DESIGN_REVIEW.md`. Confirmed clean `Game/` start, GitHub Actions primary APK build route (Colab fallback), separated `Player.gd` / `CameraRig.gd` / `TouchInput.gd` responsibilities, and 50-swipe + 10-minute/p95 real-device tests.
  - **Tecno Spark 2024 Phone Verified via ADB (`ACT-002B`)**: Measured live on `109973341V002618` — **`TECNO BG6`** (Spark Go 2024), Android `13` (SDK `33`, `ro.config.low_ram=true`), `Unisoc T606` (8-core, `arm64-v8a`), `ARM Mali-G57` (`OpenGL ES 3.2` + hardware ASTC/ETC2), `720x1612` (`1612x720` landscape) @ `320` dpi (`2.0x` scale, `80 px` top cutout), `60/90 Hz`, `3.68 GiB` RAM (`1.32 GiB` idle avail), `11 GB` free storage. Saved at `04_TESTING/PERFORMANCE_REPORTS/DEVICE_PROFILE_TECNO_BG6.md`.
- **Claude Specification Handoff Prepared (`REV-02`)**: Updated with verified `TECNO BG6` device specs at `02_TASKS/TASK_002A_GREYBOX_CONTROLLER/HANDOFF_02_CLAUDE_SPECIFICATION.md`.
- **Engine-Agnostic Asset Library Created (`Asset_Library/`)**: Built `Asset_Library/` outside `Game/` with `00_CLEARED_SOURCE/` (`Characters`, `Animations`, `Environment`, `Textures_Materials`, `Audio`, `UI_Icons`), `01_PRIVATE_PROTOTYPE/`, `02_QUARANTINE_RAW/`, and `99_CONVERSION_PIPELINES/ENGINE_PORTABILITY_SPEC.md` (Godot 4 ↔ Unity ↔ Unreal conventions); updated `.gitignore` so heavy/private assets stay local/Drive-only.
- **Gemini Web Chat Verified**: Dedicated new chat open at `https://gemini.google.com/app` with **`Neon High`** selected.
- **Latest Completed Milestone**:
  - Gate 0 hardware/engine feasibility confirmed.
  - `Game Decision Sheet v0.2` approved by Owner (2026-12-06).
  - `Studio_Pipeline/` initialized, Git repository initialized, and clean Godot 4.3 `GL Compatibility` starter project verified in `Game/` (2026-12-06).
- **Latest Tested Commit or Revision**:
  - Git initialized on `main` at `E:\NEIGHBORHOOD_SURVIVAL\`; Godot 4.3 starter project verified (`--headless --import`, `--headless --quit`, and `--rendering-driver opengl3 --quit` all exited `0` on 2026-12-06).
- **Outstanding Blockers**:
  1. Claude Free Tier currently rate-limited until `2026-12-06 22:50` (10:50 PM PKT), delaying `SPECIFICATION` handoff unless upgraded or queued after reset.
  2. GitHub Actions APK export pipeline (pinned Godot 4.3 + Android SDK 34 + NDK `r23c` + templates) must be specified by Claude and tested end-to-end (`RISK-002`).
- **Next Authorized Action**:
  - Hand the recorded ChatGPT Design Review + verified `TECNO BG6` specs (`HANDOFF_02_CLAUDE_SPECIFICATION.md`) to **Claude** once Claude's quota resets (`22:50` PKT) to draft the `TASK_002A` Technical Specification.
- **Last Update Date**: 2026-12-06T20:28:30+05:00
