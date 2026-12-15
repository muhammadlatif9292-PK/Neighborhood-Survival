# HANDOFF 05 — ChatGPT Milestone 01 Evaluation & Phase 3 (`TASK_002B`) Kickoff

**To:** ChatGPT (Design Reviewer & Vision Guardian)  
**Project:** *Neighborhood Survival* (`E:\NEIGHBORHOOD_SURVIVAL\`, branch `task/002a-greybox-controller`)  
**Milestone Completed:** `TASK_002A v2` (Greybox Third-Person Controller + Hybrid Viewport Overlay + `PRIVATE_DEV` CI Pipeline)  
**DeepSeek Independent Audit Verdict:** **`PASS_FOR_CI_AND_DEVICE`**

---

## 1. What Was Built & Verified Locally (Zero Real-Device Guessing)

All architectural recommendations from your review + Claude's delta spec + DeepSeek's adversarial audit were implemented cleanly via Gemini 4 Neon High (Micro-Batches A–G) and verified locally against `Godot v4.3.stable` and real repo guards:

- **Decoupled Shared-Controller Baseline (G5):**
  - `player.gd` (600 lines) with orthogonal `GameplayMode` (`EXPLORATION`, `ESCAPE`, `COMBAT`, `HORROR`) & `LocomotionState` (`IDLE`, `MOVING`, `SPRINTING`, `AIRBORNE`, `VAULTING`, `SLIDING`, `DODGING`, `STAGGERED`), external `tuning.json` v2 (`117` provenance-annotated keys), unbounded default `MovementConstraint` (`use_lateral_bounds = false`), and ZERO references to `TouchInput`, `CameraRig`, `Camera3D`, weapons, chunks, combat, or zombies.
  - `camera_rig.gd` (smooth field blending, `FOLLOW`/`FIXED` yaw, dynamic `look_ahead` active only in `ESCAPE`, normalized `get_look_ray`), `touch_input.gd` (dual-thumb pointer IDs, DPI-scaled floating relative stick, 4-dir swipes, `camera_look` gated behind `false`, safe `focus-out` zeroing), and `gameplay_router.gd` (sole mediator saving/restoring `YawMode` + injecting `escape.half_width = 7.0` constraint on `ESCAPE` entry/exit).
- **Hybrid Scaled Viewport + Native `DebugOverlay` (`DEC-012`):**
  - 3D world renders inside scaled `SubViewport` presets `[720, 576, 432, 324]` (`stretch = false` + container scale to eliminate Godot's resize warning), while `DebugOverlay` sits on native root `CanvasLayer` inside `DisplayServer.get_display_safe_area()` inset by `8 dp`, with all 8 buttons `>= 96x96 px`, non-overlapping, and `PRIVATE_DEV` watermark visible.
- **`PRIVATE_DEV` CI Pipeline & Export Preset:**
  - `.github/workflows/build_android_private_dev.yml` (`ubuntu-22.04`, OpenJDK 17, Android SDK 34 + Build Tools 34.0.0 + NDK r23c + CMake 3.10.2, SHA512-verified Godot `4.3-stable`, `SHA`-pinned actions, `aapt2`/`apksigner` checks + APK `configuration/*.json` packing check) & `Game/export_presets.cfg` (`com.neighborhood.survival.privatedev`, `arm64-v8a`, zero permissions). `Docs/` (`190` files) stays gitignored and untouched.
- **Exact Local Test Results (after final edits):**
  - Repo/Asset/Decoupling Guards (`verify_all_guards.py`): **PASS (6/6)**
  - `godot --headless --import`: **EXIT 0**
  - `tuning_schema_test.gd`: **27/27 PASS (0 failed), EXIT 0**
  - `headless_test.gd`: **57/57 PASS (0 failed), EXIT 0** (`100/100` jitter swipes, `50/50` guided swipe harness, `0` delta orphans on reload, `escape` dynamic bounds + restore, overlay metrics)
  - `godot --rendering-driver opengl3 --quit` (ANGLE): **EXIT 0**, zero warnings
  - **DeepSeek Verification (`pageId: 10`):** **`PASS_FOR_CI_AND_DEVICE`** (verified APK JSON check added; root `TouchInput` confirmed unscaled).
- **Pending Owner Physical Actions:** GitHub repo creation/push for remote APK build + USB `TECNO BG6` device playtest & 10-min `PERF` run (`p95 <= 33.3 ms`).

---

## 2. Questions for ChatGPT (Milestone 01 Evaluation & Phase 3 `TASK_002B` Spec Input)

1. Does `TASK_002A v2` satisfy your Milestone 01 architecture/scope criteria (clean start, shared-controller guardrails, `BUILD-1`/`BUILD-2` separation, `PRIVATE_DEV` CI readiness)? Any gaps before merging once the Owner verifies on `TECNO BG6`?
2. For **Phase 3 (`TASK_002B` — Escape Run Wide-Steering Chunks + Vaulting)**, while respecting all `[OPEN]` Game Bible markers and DeepSeek's 3 guardrails (`VaultSensor.gd` external to `player.gd`, constraint-driven modes, deterministic vault arc without physics snagging):
   - Give concise design architecture & acceptance criteria for `ChunkManager.gd` (40–60m pair-validated wide-steering road chunks, recycled pooled instances within `<= 150 MB` static / Mali-G57 budget, `±7m` lateral corridor), `VaultSensor.gd` + `Player` `VAULTING` transition, and the "Fight" transition trigger out of `ESCAPE` back toward open combat/exploration.
3. Recommend a clean CC0 greybox-to-prototype asset sourcing checklist for our engine-agnostic `Asset_Library/` (still keeping `.glb`/`PropVisual` modular outside `Game/` until verified on `TECNO BG6`).
