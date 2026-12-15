# TASK CARD: TASK_002A — Greybox Third-Person Controller & Touch Input

- **Task ID**: `TASK_002A`
- **Current State**: `AWAITING_ACCEPTANCE` / `NEEDS_HUMAN` (All `22` deliverables implemented via Gemini 4 Neon High Micro-Batches A–G, verified `84/84` locally in Godot `4.3.stable`, passed `DeepSeek PASS_FOR_CI_AND_DEVICE` & `ChatGPT Conditional PASS`; **frozen** awaiting remote GitHub Actions APK + physical `TECNO BG6` validation)
- **Priority / Phase**: Milestone 01 / Phase 2 (`NEXT-2`)
- **Source Revision / Commit**: Branch `task/002a-greybox-controller` branched from `main` @ `3256e0e`
- **Created Date**: `2026-12-06`
- **Last Updated**: `2026-12-08`
- **Owner Approval Required**: `YES` (Remote GitHub repo push + CI APK export + physical `TECNO BG6` USB test before merge to `main`)

---

## 1. Objective
Establish the clean Godot 4.3 (`gl_compatibility`, GDScript) starter project in `E:\NEIGHBORHOOD_SURVIVAL\Game\` and prove an extensible shared third-person character controller (`Player.gd` + `CameraRig.gd` + `TouchInput.gd`), primitive obstacle course, telemetry overlay, and remote `PRIVATE_DEV` APK build pipeline on the target Android phone.

## 2. Scope & Files Affected
- **In Scope**:
  - **Already Completed (`2026-12-06`)**: Git repository (`E:\NEIGHBORHOOD_SURVIVAL\.git`, `main`), `.gitignore` (excluding `Docs/`, `Game/.godot/`, `Builds/*`, APKs, keystores), clean Godot 4.3 `GL Compatibility` starter project in `E:\NEIGHBORHOOD_SURVIVAL\Game\` (`project.godot`, `icon.svg`, `scenes/main.tscn`, `scripts/`, `resources/`, `configuration/`, `tests/`, plus `Reports/` and `Builds/`).
  - **To Specify & Implement in Task 002a**:
    - Central `Tuning` autoload + `Game/configuration/tuning.json` (`BUILD-2` rule 6).
    - `Player.gd` / `player.tscn`: `CharacterBody3D`, primitive capsule collider, `PlayerVisual` slot (`BUILD-2` rule 1) with primitive capsule + nose marker, role-named animation interface (`Run`, `Vault`, `Slide`, `HitReact`, `Knockdown`), separate **Gameplay Mode** (`Exploration`, `Escape`, `Combat`, `Horror`) vs **Locomotion State** (`Idle`, `Moving`, `Sprinting`, `Airborne`, `Vaulting`, `Sliding`, `Dodging`, `Staggered`), decoupled from touch UI, camera positioning, weapons, zombies, or chunks.
    - `CameraRig.gd`: independent follow/smooth rig with profile hooks (`Exploration`, `Escape`, `Combat`, `Horror`), camera-relative basis, pitch limits, collision avoidance; Task 002a implements follow + escape look-ahead baseline.
    - `TouchInput.gd`: semantic gesture adapter (left-half relative drag, right-half 4-dir swipes, explicit action button hook, touch ID tracking for two thumbs, 1 gesture = 1 action, UI rect exclusion, focus-loss reset, keyboard fallback, **preserved camera-look intent channel**).
    - Primitive greybox level (`>= 0.5 m` thick walls to prevent tunneling at `11 m/s`).
    - Debug overlay (`>= 48 dp` = `>= 96 px` controls; respect `80 px` landscape cutout safe area) + `perf.csv` / `perf_summary.txt` logging (`30 fps` / `33.3 ms` budget, avg, p95, worst 1%/max frame time, static memory, draw calls) + `30/60 fps` toggle + base-res option + `50`-swipe harness.
    - Remote Android debug APK build workflow (**GitHub Actions primary**, pinned to Godot `4.3` stable, matching 4.3 templates, OpenJDK 17, Android SDK 34, Build Tools `34.0.0`, NDK `r23c`, CMake `3.10.2.4988404`; Colab verified fallback; no release keystore yet).
- **Out of Scope (Strictly Forbidden)**:
  - Complex general-purpose action frameworks, zombies, combat systems, weapons, chunk generation, final art/animations, `E:\UPLOAD_TO_DRIVE\` commercial packs, or plugins.
  - **Existing `E:\NEIGHBORHOOD_SURVIVAL\Docs\` must remain untouched and excluded from Git.**

## 3. Dependencies
- Godot `4.3.stable.official.77dcf97d8` (`E:\REVERSE ENGINEERING\04_TOOLS_ENGINE\Godot_v4.3-stable_win64_console.exe`) — **VERIFIED PRESENT**.
- GitHub Actions private repo setup (manual `workflow_dispatch` / controlled triggers) — **To specify in Claude `SPECIFICATION`**.
- **Tecno BG6 Phone (`109973341V002618`) Verified via ADB (`ACT-002B`)** — **VERIFIED PRESENT**: `TECNO BG6` (Spark Go 2024), Android 13 Go (`low_ram=true`), Unisoc T606 (8-core, `arm64-v8a`), Mali-G57 GLES 3.2 (ASTC), `720x1612` (`1612x720` landscape) @ `320` dpi (`2.0x`), `80 px` cutout, `3.68 GiB` total RAM (`1.32 GiB` idle available), `60/90 Hz`.
- Claude Free Tier reset (`>= 22:50` 2026-12-06) — **PENDING** (`RISK-005`).

## 4. Relevant Game Bible Anchors
- `G3`, `G5`, `TECH-1`, `TECH-2`, `BUILD-1`, `BUILD-2`, `NEXT-2`, `T6`, `T7`, `T8`.

## 5. Functional & Visual Acceptance Criteria (Updated With ChatGPT Design Review)
- [x] Fresh repository checkout imports (`--headless --import`) and passes `tuning_schema_test.gd` (`27/27`) + `headless_test.gd` (`57/57`) with zero missing autoloads (`Tuning` & `Perf` verified), zero parse errors, and zero failed assertions (plus `ANGLE` boot `EXIT 0`).
- [ ] GitHub Actions workflow builds a debug-signed `PRIVATE_DEV` APK from a clean remote checkout (`PENDING_CI_RUN` — workflow verified & SHA-pinned locally, awaiting private GitHub repo push auth).
- [ ] APK installs and launches cleanly on real `TECNO BG6` phone using Compatibility renderer; exact device model & RAM telemetry verified in live logcat (`PENDING_DEVICE_RUN`).
- [ ] Mandatory `50`-swipe test on physical `TECNO BG6` (balanced across 4 directions while left thumb continuously steers): physical recognition rate `>= 47/50`, zero stuck movement on release/focus-loss, zero false gestures on `>= 48 dp` (`>= 96 px`) UI controls (`50/50` simulated headless verified; physical touchscreen pending).
- [ ] Camera checks on physical phone: no jitter during steering, no wall penetration, proper framing, escape look-ahead visibility, stability across rapid dodge/slide/vault (`headless verified`; physical feel pending).
- [ ] Real-device `10`-minute continuous gameplay session (`30 fps` / `33.3 ms` target): average FPS, avg/p95/worst frame time, peak static memory, draw calls, thermal throttling check, background/resume input reset check, scene-reload stall check (`PENDING_DEVICE_RUN`).
- [x] Partial `BUILD_REPORT_002A.md` & `TASK_002A_V2_VERIFICATION.md` saved under `Reports/` / `04_TESTING/TEST_RESULTS/` (desktop/headless metrics populated; device & CI APK fields explicitly marked `PENDING`).

## 6. Performance Requirements (`[TEST]` Targets on Phone)
- Target `30 fps` (`33.3 ms` frame-time reference), `60 fps` toggle functional, base-resolution option functional.
- Low draw calls and stable memory across `10`-minute continuous phone test.

## 7. Required Assets & Resources
- `AST-0001`: Built-in Godot 4.3 primitive `CapsuleMesh` and `BoxMesh` (`CLEARED`, MIT) + clean starter `icon.svg`. Zero external packs.

## 8. Risks & Unresolved Questions
1. GitHub Actions APK pipeline & exact pinned Godot 4.3 template/NDK `r23c` workflow needs formal spec & end-to-end test (`RISK-002`).
2. Claude Free Tier paused until `22:50` (`RISK-005`).
3. Preserved camera-look input channel gesture mapping deferred to later task; must remain clean/unclaimed in `TouchInput.gd`.
4. Android Go (`low_ram=true`) leaves `~1.32 GiB` idle available RAM and has an `80 px` (`40 dp`) punch-hole cutout—keep Task 002a PSS memory lean and UI inside safe insets.

## 9. Verification Procedure
1. Local Godot 4.3 headless `--import` and `-s res://tests/headless_test.gd`.
2. Local ANGLE desktop sanity check (`--rendering-driver opengl3`).
3. GitHub Actions headless import + smoke test + `PRIVATE_DEV` APK export.
4. `adb install -r` + live Tecno Spark 50-swipe + 10-min perf CSV pull.

## 10. Handoff & Revision Ledger
| Rev | Date | Agent | Artifact File | Status / Verdict |
| :--- | :--- | :--- | :--- | :--- |
| `00` | `2026-12-06` | Claude (Pre-Studio) | `CLAUDE_PARTIAL_DRAFT_OBSERVATIONS.md` | `INCOMPLETE / FAILED_COMPILE` (Remote container only; no local files; superseded) |
| `01` | `2026-12-06` | ChatGPT | `HANDOFF_01_CHATGPT_DESIGN_REVIEW.md` -> `RESPONSE_01_CHATGPT_DESIGN_REVIEW.md` | `REVIEW_COMPLETE` (Clean `Game/` start & Git repo approved/executed; CI + controller architecture passed to Claude Spec) |
| `02` | `2026-12-06` -> `2026-12-07` | Claude (`Sonnet 5.5 Extra`) | `HANDOFF_02_CLAUDE_SPECIFICATION.md` + `HANDOFF_02_CLAUDE_SPEC_ALIGNMENT.md` -> `RESPONSE_02_CLAUDE_SPECIFICATION.md` | `SPECIFICATION_COMPLETE` (`ns_task002a_greybox.zip` verified `28/28` headless + Delta Spec `v2` captured) |
| `03` | `2026-12-07` | DeepSeek (`DeepThink`) + Antigravity Coordinator | `HANDOFF_03_DEEPSEEK_AUDIT.md` -> `RESPONSE_03_DEEPSEEK_AUDIT.md` | `REVISE_SPEC -> RECONCILED` (Rejected `Specs/` & UI double-scaling; preserved `player.gd` router decoupling & Godot `-s` `root.get_node()` pattern -> `TASK_002A_AUDITED_SPEC.md`) |
| `04` | `2026-12-08` | Gemini 4 Neon (High, Pro Web) + Antigravity | `MICRO_BATCHES/MICRO_BATCH_A..G.md` -> `RESPONSE_04_GEMINI_BATCH_A..G.md` | `IMPLEMENTED_VERIFIED_LOCAL` (`22` deliverables integrated; fixed `SubViewportContainer.stretch=false` scaling & test spawn `z=3`; `84/84` Godot 4.3 tests + ANGLE + guards passed) |
| `05` | `2026-12-08` | DeepSeek (`DeepThink`) + Antigravity | `HANDOFF_04_DEEPSEEK_VERIFICATION.md` -> `RESPONSE_04_DEEPSEEK_VERIFICATION.md` | **`PASS_FOR_CI_AND_DEVICE`** (Added APK `configuration/*.json` `unzip` verification in CI YAML; confirmed root `TouchInput` unscaled) |
| `06` | `2026-12-08` | ChatGPT (`Think`) | `HANDOFF_05_CHATGPT_EVALUATION.md` -> `RESPONSE_05_CHATGPT_EVALUATION.md` | **`002A: Conditional PASS`** (Frozen pending CI + `TECNO BG6` real-device gate; **`002B` Architecture Approved -> staged in `02_TASKS/TASK_002B_ESCAPE_RUN_CHUNKS/`**) |
