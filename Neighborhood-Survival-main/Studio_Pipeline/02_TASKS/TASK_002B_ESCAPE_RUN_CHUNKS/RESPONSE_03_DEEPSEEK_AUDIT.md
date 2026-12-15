# RESPONSE 03 — DeepSeek Adversarial Audit (`TASK_002B v1`)

**Reviewer:** DeepSeek (`DeepThink`, `pageId: 10`)  
**Verdict:** **`REVISE_SPEC`** (Cleanly resolvable via 5 targeted fixes prior to Gemini Micro-Batches)

---

## Mandatory Fixes Injected Before Implementation

1. **Fix 1 — Godot 4.3 Headless Physics Server Sync (Stage A):**
   - Instantiating `StaticBody3D` / `CollisionShape3D` and immediately calling `RayCast3D` / `ShapeCast3D` / `intersect_ray()` on the same frame returns empty hits in `--headless` because `PhysicsServer3D` registers shapes on the physics step.
   - *Resolution:* Require `await get_tree().physics_frame` after `add_child()` and BEFORE any `force_shapecast_update()` or ray query inside `ChunkPairValidator` and `test_vault_sensor.gd`.
2. **Fix 2 — Deterministic Vault Micro-Seam Edge Handling (Stage B):**
   - `move_and_collide()` over 36 parabolic ticks can catch on micro-seams unless recovery margin & parameters are explicit.
   - *Resolution (Logged for Stage B):* Specify `move_and_collide(motion, false, 0.01, true, 4)` and clamp `speed_out_mps` to `MovementConstraint.forward_speed` on completion to prevent camera/velocity snaps.
3. **Fix 3 — `RunDirector` 8-Chunk / Recent-6 Fallback Edge Case (Stage A):**
   - With `8` chunks (`1` fallback `chunk_01`, `7` non-fallback) and `recent_window = 6`, only `1` non-fallback candidate remains unpicked; if `previous == chunk_08` and the remaining unpicked chunk is `chunk_07`, `PairMatrix` rejects `chunk_08 -> chunk_07`, forcing fallback to `chunk_01`.
   - *Resolution:* `chunk_01` is exempt from `recent_window = 6`, explicitly handle consecutive fallback safely (`if fallback == previous_chunk`, log `FALLBACK_DOUBLE` rather than stalling), and assert fallback rate `<= 0.25` across seeds `1001..1050`.
4. **Fix 4 — `player.gd` Grep Guard Scope (Stage A + B):**
   - Stage A preserves `player.gd` untouched (byte-identical to `e8e9c41`). Stage A/B CI grep guard extends banned tokens to include `VaultSensor`, `ChunkManager`, `RunDirector`, `ShapeCast3D`, `RayCast3D` (allowing `VaultPlan` only in Stage B).
5. **Fix 5 — 4-Root Deferred `queue_free()` Memory Cleanup (Stage A):**
   - `queue_free()` is deferred; looping `2,000 m` across `50` seeds (`100 km` simulated) without yielding leaks deferred nodes until process exit.
   - *Resolution:* Yield `await get_tree().process_frame` per step and flush 2 frames after `remove_child()` / `queue_free()` in `ChunkManager` cleanup so orphan nodes remain strictly `0`.
