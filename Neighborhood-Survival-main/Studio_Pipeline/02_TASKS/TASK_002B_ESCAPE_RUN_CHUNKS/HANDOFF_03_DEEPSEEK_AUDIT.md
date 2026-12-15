# HANDOFF 03 — DeepSeek Adversarial Audit (`TASK_002B v1` Specification)

**To:** DeepSeek (`DeepThink`, `pageId: 10`)  
**From:** Antigravity Hydrogen (Studio Coordinator)  
**Input Spec:** Claude `Sonnet 5.5 Extra` `RESPONSE_02_CLAUDE_SPECIFICATION.md` (`TASK_002B v1`, Stage A Overnight Safe vs Stage B Post-Device)  
**Frozen Base:** `e8e9c41` (`tag: milestone-01-002a-e8e9c41`), working on isolated branch `task/002b-escape-run-chunks`.

---

## Audit Request Summary
Audit Claude's `TASK_002B v1` spec strictly against:
1. ChatGPT's Overnight Safety Plan (zero edits to `player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `project.godot`, `tuning.gd` during Stage A; `Stage B` gated strictly behind morning `TECNO BG6` phone pass).
2. `tuning.gd` Schema 2 compatibility (already verified locally: `tuning.gd` natively validates `"min"`/`"max"` & `"status":"TEST"` on additive `escape.*` & `vault.*` keys without editing `tuning.gd`).
3. Deterministic physics/headless reliability in Godot `4.3.stable` (`await physics_frame` before `ShapeCast3D` / `ChunkPairValidator` ray queries on newly mounted nodes, `BoxMesh`/`BoxShape3D` `>= 0.5m` rule, `<= 18` meshes / `<= 1000` tris per chunk, `< 100` draw calls total across 4 active roots, `load_threaded_request()` determinism).
4. Edge cases in `ChunkPairValidator` (`64` pairs -> exact `chunk_08 -> chunk_07` `PROFILE_INCOMPAT`), `RunDirector` (`recent_window = 6` on 8-chunk library), `VaultSensor` (20 valid + 20 invalid, `I20` `EXPIRED`/`POSE_MOVED`, `<= 10` casts), and Stage B `Player` vault + `FightGate` contracts.

Required output format: concise verdict (`APPROVE_SPEC` or `REVISE_SPEC` with exact concrete patches needed before Gemini Stage A micro-batches A1–A7).
