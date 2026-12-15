# HANDOFF 01 — Claude Specification Request (`TASK_002B`: Escape Run Chunks, Vaulting & Fight Trigger)

> **Gate Notice:** Send to **Claude** ONLY after Owner confirms `TASK_002A` remote CI APK + `TECNO BG6` acceptance tests pass cleanly and `task/002a-greybox-controller` is merged to `main`.

**Role:** Claude (Exact Godot 4.3 Technical Specification & Test Contract Author)  
**Approved Design Inputs:**
- `TASK_002A v2` Merged Baseline (`22` files, `84/84` local automated assertions passed, `PASS_FOR_CI_AND_DEVICE`)
- ChatGPT Milestone 01 & `002B` Architecture Guidance (`TASK_002A/RESPONSE_05_CHATGPT_EVALUATION.md`)
- DeepSeek Guardrails (`TASK_002A/RESPONSE_04_DEEPSEEK_VERIFICATION.md`)

---

## 1. Requested Specification Boundary

Author exact file contracts, Godot 4.3 data structures, `tuning.json` Schema v2 additions (`[TEST]` provenance), and deterministic headless test suites for **Phase 3 (`TASK_002B`)** covering strictly these 4 connected components:

1. **`ChunkDefinition` (`Resource`) + `ChunkManager` + `RunDirector` + Automated `PairValidator`:**
   - `40–60 m` wide-steering greybox segments (`>= 0.5 m` thick walls/obstacles, NOT 3 rigid lanes; initially `8` authored segments in 1 biome with default `road_half_width` compatible with `escape.half_width = 7.0`).
   - Socket alignment (`entry_socket` / `exit_socket`, `entry_profile` / `exit_profile`), `4`-slot active lifecycle (`current + 2 ahead + 1 behind`), history of `6` no-repeat, seeded `RunDirector`, and preloaded threaded loading (`ResourceLoader.load_threaded_request()`).
   - Mandatory automated **Pair Validator** checking geometry continuity, seam hazard clearance (`>= 15 m` actionable warning `[TEST]`), continuation clearance, and compatible action tags across every valid pair.
2. **External `VaultSensor` + `VaultCandidate` (`Resource`):**
   - Strictly external to `player.gd` (ZERO raycasts/shapecasts inside `player.gd`!).
   - Dedicated `VAULTABLE` physics layer + authored obstacle profile metadata + targeted `ShapeCast3D` sweep when approaching candidate (takeoff, landing clearance, ceiling check, expiration timestamp, revalidation before start).
3. **`Player` Deterministic `VAULTING` Locomotion Extension:**
   - Triggered ONLY via `GameplayRouter` when user sends explicit jump/vault intent (`try_vault()` -> `start_vault(candidate)`), never automatic.
   - Deterministic start -> arc apex -> landing over `0.60 s` `[TEST]` at `60 Hz` using physics-safe collision handling (`CharacterBody3D`), suspending steering/incompatible actions during commit and restoring `GameplayRouter`'s `MovementConstraint` cleanly on exit or cancellation.
4. **Gated Fight Transition Trigger + Minimal Greybox Fight Arena:**
   - Test-state-injected eligibility (`weapon_ready`, `ammo_ready`, `pursuit_gap >= 15.0 m`, `arena_available`, `not vaulting/staggered`, `mode_permits_fight`).
   - Single-shot Fight UI prompt inside `SafeAreaLayout` (`>= 96x96 px`), transition request signal, clean handoff into a primitive Fight test arena scene (and return hook interface), without implementing combat AI, inventory, damage, or weapons.

---

## 2. Non-Negotiable Constraints Claude Must Preserve
- Keep `player.gd` strictly decoupled (`verify_all_guards.py` passes with zero forbidden identifiers).
- Keep SceneTree `-s` headless test autoload discipline (`root.get_node_or_null("Tuning" | "Perf")`).
- Specify exact Mali-G57 `[TEST]` instrumentation hooks (`draw_calls < 100`, `0` real-time shadow lights in Low, streaming hitch check in `perf.csv`).
- Require all 4 automated test groups defined by ChatGPT (`50` fixed-seed 2 km route tests; `20` valid + `20` invalid `VaultSensor` scenarios; `50` repeated `<= 5 cm` accuracy `Player` vaults; `7` distinct Fight eligibility gate tests + double-tap guard).
- Do NOT invent `[OPEN]` Game Bible entries (`S10–S14`, `G13`, `P8`, `A4`, title) and do NOT add external CC0 `.glb` packs until `002B` primitives baseline is measured on `TECNO BG6`.
