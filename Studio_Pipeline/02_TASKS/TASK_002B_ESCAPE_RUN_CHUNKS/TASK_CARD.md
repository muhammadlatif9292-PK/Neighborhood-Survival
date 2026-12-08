# TASK CARD: TASK_002B — Escape Run Chunks, Vaulting & Gated Fight Trigger

- **Task ID**: `TASK_002B`
- **Current State**: `PLANNING` (`HANDOFF_01_CLAUDE_SPEC.md` prepared; **strictly gated behind Owner push/CI APK + `TECNO BG6` physical acceptance of `TASK_002A`**)
- **Priority / Phase**: Milestone 02 / Phase 3 (`NEXT-3`)
- **Depends On**: Accepted `task/002a-greybox-controller` merged after CI + `TECNO BG6` real-device sign-off (`BUILD_REPORT_002A.md`)
- **Created Date**: `2026-12-08`
- **Owner Approval Required**: `YES` (after `TASK_002A` real-device acceptance)

---

## 1. Objective
Extend the verified `TASK_002A` shared controller baseline (`Player`, `CameraRig`, `TouchInput`, `GameplayRouter`) into a functioning **primitive greybox Escape Run prototype** (`G3`, `G5`, `G7`) proving:
1. Authoring & deterministic streaming/recycling of `40–60 m` **pair-validated wide-steering road chunks** (`RunDirector` + `ChunkManager` + automated `PairValidator`, starting with `8` initial biome segments using `4` active roots: current + 2 ahead + 1 behind, recent-6 no-repeat).
2. Decoupled obstacle vaulting via external `VaultSensor.gd` (`VAULTABLE` collision layer + `ShapeCast3D` sweep) feeding deterministic `Player` `VAULTING` traversal (`0.60 s` `[TEST]` arc, `velocity` / physics-safe collision handling without physics tunneling or root-motion authority).
3. Gated **Fight** transition trigger via `GameplayRouter` (`weapon && ammo && pursuit_gap >= 15m && arena_available && not vaulting/staggered`, using test-state injection only — zero combat/weapon/horde systems yet) launching a greybox Fight test arena once cleanly.

---

## 2. Architecture Boundaries (ChatGPT + DeepSeek Guardrails)
- **Preserve Unchanged from `TASK_002A`:**
  - `Player` remains completely decoupled from `TouchInput`, `CameraRig`, `Camera3D`, `ChunkManager`, `RunDirector`, and combat/weapon/zombie classes (`verify_all_guards.py` must continue to pass!).
  - `GameplayRouter` stays the sole mediator injecting `MovementConstraint` (dynamic `road_half_width` per active chunk, restored cleanly on exit) and routing `ActionIntent` + `VaultCandidate` requests.
- **No Spatial Queries inside `player.gd`:**
  - Do NOT add `RayCast3D` or `ShapeCast3D` inside `player.gd`. `VaultSensor.gd` detects `VAULTABLE` obstacles, validates clearance/landing space, produces a time-limited `VaultCandidate`, and `GameplayRouter` passes it to `Player` ONLY when the user swipes up (`1 gesture = 1 action`, never auto-vaulting without gesture intent).
- **Primitives First (`BUILD-2`):**
  - Prove all `TASK_002B` budgets on `TECNO BG6` (`<= 33.3 ms` p95, `< 100` draw calls, `0` real-time shadow lights on Low, `100k–150k` triangles ceiling) with primitives BEFORE swapping any CC0 meshes from `Asset_Library/`.
- **Strict Exclusions (No Scope Creep):**
  - No zombie horde AI, melee/firearms systems, inventory/looting, story cutscenes, or `[OPEN]` Bible inventions (`S10–S14`, `G13`, `P8`, `A4`, title).

---

## 3. Starting Hardware Budgets (`[TEST]` Pending `TECNO BG6` Measurement)
- Frame budget: `30 fps` (`33.3 ms`), visible draw calls `< 100`, triangles `100k–150k` start budget, `0` real-time shadow lights in Low preset.
- Active chunk roots: `4` (`current + 2 ahead + 1 behind`), pool of `8` initial biome segments, preloaded next chunk `1` (`ResourceLoader.load_threaded_request()`), no-repeat history `6`.
- Actionable obstacle warning distance: `>= 15 m` (`>= 25 m` visibility); vault duration `[TEST]` `0.60 s`; pursuit-gap Fight threshold `[TEST]` `15 m`.

---

## 4. Planned Automated Acceptance Suites (For Claude Spec + Gemini Implementation)
1. **`ChunkManager` & `RunDirector`:** `50` fixed-seed deterministic route runs covering `>= 2 km` simulated run distance, validating every adjacent pair against `PairValidator`, guaranteeing non-empty candidate pools, and `0` orphan nodes after recycling.
2. **`VaultSensor`:** `20` valid + `20` invalid scenarios (too high, too wide, blocked landing, unmarked obstacle, wrong approach angle, expired candidate, no auto-vault without input).
3. **`Player` Vaulting:** `50` repeated vaults landing within `5 cm` of computed target cleanly within tolerance, zero obstacle/ceiling penetration, reliable rollback/recovery if invalidated mid-approach.
4. **Fight Transition Gate:** Separate negative assertions for all 6 blocking conditions (`!weapon`, `!ammo`, `gap < threshold`, `!arena_slot`, `vaulting`, `staggered`) + single-shot valid transition check (double-tap cannot trigger twice).

---

## 5. Handoff Status
- Ready to send `HANDOFF_01_CLAUDE_SPEC.md` to Claude immediately after `TASK_002A` passes GitHub Actions APK export + Owner's physical `TECNO BG6` test.
