# TASK_004 Audited Specification: Greybox Playable Encounter Loop (`v2 — DeepSeek Pre-Audit Reconciled`)

- **Branch:** `task/004-greybox-combat-loop`, branched cleanly from `task/003-combat-foundation` (`milestone-03-foundation-8eda6be` + report `8fb43d3`). All project-relative paths are under `Game/`. Numeric values are `[TEST]`.
- **Base Spec:** Claude `TASK_004 v1` (`RESPONSE_01_CLAUDE_SPEC.md`) reconciled against DeepSeek Adversarial Spec Audit (`RESPONSE_02_DEEPSEEK_AUDIT.md`, fixing `A3`, `A4`, `A5`, `A7`, `B-1..B-7`, `C`, `D`).

---

## 0. Hard Locks (`STOP-01 .. STOP-10`)
1. **STOP-01:** `G13`, `S10–S14`, `P8`, `A4`, `K1` and the working title remain `[OPEN]`.
2. **STOP-02 (`FightEligibilityAdapter` Sole Whitelist & Scoped Scan):** `TestStrike` is a dev-only test action. ZERO weapon names/classes/inventories/balancing/ammo mechanics, and ZERO forbidden tokens (`rifle`, `pistol`, `shotgun`, `ammo`, `weapon`, `zombie`, `blood`, `gore`, `dismember`, `takbir`, `ruku`, `sajd`, `qiyam`, `salam`, `qunoot`) in any **new or modified `TASK_004` file** (`task/004-greybox-combat-loop` diff vs `milestone-03-foundation-8eda6be`; frozen `002A/002B/TASK_003` baseline files including `fight_gate.gd` are explicitly grandfathered and untouched). The ONLY whitelist inside `TASK_004` is `Game/scripts/combat/fight_eligibility_adapter.gd` when constructing frozen `FightEligibility` (`fight_gate.gd` stays frozen).
3. **STOP-03 (Zero Frozen Edits & Zero Bare `Tuning.`):** `player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `main.gd`, `debug_overlay.gd`, `tuning.gd`, `perf_logger.gd`, `main.tscn`, `project.godot`, `fight_gate.gd`, `arena_transition.gd`, `vault/*`, `chunks/*`, `fight_test_arena.tscn`, `combat_foundation_test.tscn`, all `prayer*` files, AND all verified `TASK_003` combat modules (`attack_token_pool.gd`, `combat_target.gd`, `safety_target_filter.gd`, `encounter_controller.gd`, etc.) remain **100% UNTOUCHED** (`B-1` verified every required member already present!). Zero bare `Tuning.` anywhere; resolve via `Engine.get_main_loop().root.get_node_or_null("Tuning")`.
4. **STOP-04:** Zero binary media inside `Game/`. Primitives only (`<= 12` scene meshes in `combat_loop_test.tscn`, `<= 45` runtime meshes during `ACTIVE`, `0` shadow-casting lights, every collider dimension `>= 0.5 m`).
5. **STOP-05..10:** Safety mandatory across all 5 vectors; NO invented mechanics (combos/stamina/types/armor/archetypes/scaling/progression) or showcase leakage.

---

## 1. Verified `A1–A7` Codebase Contracts (`B-1` Resolved Against `milestone-03-foundation-8eda6be`)
Every interface assumed by `TASK_004` was directly verified in source (`0` edits needed to `TASK_003` or `002A/002B` code):

| Contract | Verified Source Location & Exact Signatures / Corrections |
|---|---|
| **A1 `FightGate`** | `Game/scripts/fight/fight_gate.gd`: `request_fight(e: FightEligibility, now_s: float = -1.0) -> bool`, `evaluate(...)`, `notify_returned(outcome: StringName, now_s: float = -1.0) -> void`, signals `fight_requested(arena_id: StringName)`, `fight_rejected(reasons: PackedStringArray)`. |
| **A2 `FightEligibility`** | `Game/scripts/fight/fight_gate.gd`: `has_weapon: bool`, `ammo: int`, `pursuit_gap_m: float`, `arena_available: bool`, `is_vaulting: bool`, `is_staggered: bool`, `mode: StringName`. |
| **A3 `ArenaTransition`** | `Game/scripts/fight/arena_transition.gd`: **`signal entered_arena(arena_id: StringName)`** (line 4, NOT `arena_entered`), `signal returned_to_run(outcome: StringName)` (line 5), **`func get_active_arena() -> Node3D`** (line 46, NOT `get_arena_root()`), `func enter(snapshot_override: Dictionary = {}) -> bool` (line 54), `func return_to_run(outcome: StringName = &"ABORT", now_s: float = -1.0) -> bool` (line 112). |
| **A4 `EncounterController` (`B2` Idempotency)** | `Game/scripts/combat/encounter_controller.gd`: `configure(spawn_factory, filter, pool)` (line 26), `attach(gate, transition)` (line 32), `begin(arena_root: Node3D) -> bool` (line 44 — spawns via `_spawn_factory.call(index, marker)`), `request_attack_token(attacker: Variant) -> bool` (line 103), `release_attack_token(attacker: Variant)` (line 113), `request_retreat() -> bool` (line 118), `abort(reason: StringName = &"ABORT") -> bool` (line 122), `is_running() -> bool` (line 126), `signal ended(outcome)`. Internally `_end_encounter` calls `_transition.return_to_run(outcome)` once, which calls `_fight_gate.notify_returned(outcome)` internally (only calling `_gate.notify_returned` directly if `_transition == null` or `not did_ret and _transition.get("_fight_gate") != _gate`). |
| **A5 `AttackTokenPool`** | `Game/scripts/combat/attack_token_pool.gd`: `setup`, `request_token`, **`refresh_token(attacker: Variant) -> bool`** (ALREADY PRESENT at line 63 — **0 edits needed**), `has_token`, `release_token`, `tick`, `get_active_count`, `clear`. |
| **A6 `Player` & `CameraRig`** | `player.gd:251`: `apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool`, `get_gameplay_mode()`, `get_locomotion_state()`, `is_staggered()`. `camera_rig.gd:203`: `get_look_ray(max_distance: float = 50.0) -> Dictionary` (`origin`, `direction`, `end`). |
| **A7 `SafetyTargetFilter` & `CombatTarget`** | `combat_target.gd:5-7,35,43`: `max_hp`, `hp`, `is_alive()`, `reset()`, `apply_damage(packet, filter)`, `signal stagger_requested(stagger_s: float, impulse: Vector3)`, `signal died(entity_id: StringName)`. `safety_target_filter.gd`: **`tick_reticle(verdict, delta) -> bool` returns `_reticle_is_lowered` (`true` = SUPPRESSED; fire allowed = `not _reticle_is_lowered` / `not filter.is_reticle_lowered()`!!)**. `MeleeResult` has **`blocked_entity_ids`**, `suppressed`. `AoeResult` has **`blocked_entity_ids`**, `protected_nearby`. |

---

## 2. File Manifest (`0` Edits to Existing Code Scripts)

**New files (13):**
1. `Game/scripts/combat/combat_tuning.gd` (`CombatTuning`)
2. `Game/scripts/combat/fight_eligibility_adapter.gd` (`FightEligibilityAdapter` — sole `STOP-02` `.has_weapon` / `.ammo` file)
3. `Game/scripts/combat/combat_strike_request.gd` (`CombatStrikeRequest` — reuses `SafetyTypes.Vec` directly per `B-7`)
4. `Game/scripts/combat/combat_hit_check.gd` (`CombatHitCheck` — sole `apply_damage(` caller in `TASK_004` code)
5. `Game/scripts/combat/dummy_threat_agent.gd` (`DummyThreatAgent`)
6. `Game/scripts/combat/combat_dummy.gd` (`CombatDummy`) & `Game/scenes/combat_dummy.tscn`
7. `Game/scripts/combat/combat_router.gd` (`CombatRouter`)
8. `Game/scripts/combat/combat_debug_panel.gd` (`CombatDebugPanel` — uses `SafeAreaLayout`, `>= 96 px`, shown only in `PRIVATE_DEV` / editor)
9. `Game/scenes/combat_loop_test.tscn` & `Game/scripts/combat_loop_host.gd` (`CombatLoopHost` — `<= 12` scene meshes, `0` shadow lights, `>= 0.5 m` colliders)
10. `Game/tests/test_combat_loop.gd` (Suite `S8`: `S8.0–S8.7`)
11. `Game/tests/golden/agent_fsm_trace.json` (deterministic 60 Hz golden trace frozen after first green `D1` run)

**Allowed existing edits (3 ONLY):**
- `Game/configuration/tuning.json` (append-only `combat_loop.*`, `28` `[TEST]` keys, `0` deletions)
- `Game/tests/tuning_schema_test.gd` (assert new `combat_loop.*` keys)
- `.github/workflows/build_android_private_dev.yml` (add `res://tests/test_combat_loop.gd` + `combat_loop_test.tscn` boot check; edited cleanly via GitHub Web UI per workflow rule)

---

## 3. Reconciled Contract Fixes (`A3..A7` + `B-2..B-7` + `C`)

### 3.1 `CombatTuning` (`combat_tuning.gd`)
- Resolves `var ml := Engine.get_main_loop() as SceneTree` (`null`-safe guard before accessing `ml.root.get_node_or_null("Tuning")`, zero bare `Tuning.`).
- Mirrors all `28` `combat_loop.*` `[TEST]` keys in `DEFAULTS`, plus safe lookups (`combat_foundation.test_hostile_hp`, `combat_foundation.test_cameo_hp`).

### 3.2 `CombatDummy` (`combat_dummy.gd` — `B-3`, `B-5`, `B-6`)
- `enum Role {HOSTILE_AGENT, PROTECTED_CAMEO, PROTECTED_ALLY, NEUTRAL, UNTAGGED}`.
- `configure(role: int, entity_id: StringName) -> void` (idempotent first-call-wins):
  - **`B-3` Collision Isolation:** Sets `collision_layer = 8` (layer 4) and **`collision_mask = 1`** (world/static geometry ONLY, excluding `Player` and sibling dummies) so `move_and_collide` NEVER terminates early at surface contact against `Player`.
  - Adds `SafetyTag` (`SafetyEntityTag`; omitted or `UNTAGGED` faction `-1` for `Role.UNTAGGED`), `CombatTarget`, `CollisionShape3D` (`BoxShape3D` clamped `>= dummy.min_collider_dim_m` `0.5 m`), and `Visual` (`MeshInstance3D` `BoxMesh` with shadows off).
  - **`B-5` Explicit HP Init:** Sets `_combat_target.max_hp` to `CombatTuning.f_path("combat_foundation.test_cameo_hp", 100.0)` for `PROTECTED_CAMEO`/`PROTECTED_ALLY` or `CombatTuning.f_path("combat_foundation.test_hostile_hp", 100.0)` otherwise, and calls `_combat_target.reset()` synchronously so newly configured dummies ALWAYS start with `is_alive() == true` and `hp == max_hp`.
  - Attaches `DummyThreatAgent` ONLY for `Role.HOSTILE_AGENT`.

### 3.3 `DummyThreatAgent` (`dummy_threat_agent.gd` — `B-3`, `B-6`)
- FSM: `enum State {IDLE, PURSUE, REQUEST_TOKEN, TELEGRAPH, STRIKE, STAGGER, DEFEAT}`.
- **`B-6` Freed-Object Guards:** `setup(owner_body: Variant, token_provider: Variant, pool: Variant)` and `activate(target: Variant)` take `Variant` and verify `typeof(x) == TYPE_OBJECT and is_instance_valid(x)`. `CombatTarget` signal handlers validate target & token pool cleanly on every callback.
- **`B-3` Deterministic 60 Hz Range & Golden Trace Semantics (`S8.3.7`):**
  - `agent.strike_range_m` (`1.6 m`) is **center-to-center XZ distance** (`Vector2(target_pos.x - body_pos.x, target_pos.z - body_pos.z).length()`).
  - **Pre-move range check on `PURSUE`:** At the START of a `PURSUE` physics tick (before moving):
    - If `dist_xz <= strike_range_m + 0.0001`: transition **`PURSUE -> REQUEST_TOKEN`** immediately on that tick and do NOT move.
    - Otherwise: move horizontally by `step = minf(speed_mps * delta, maxf(0.0, dist_xz - strike_range_m))` (clamped so it lands cleanly at `strike_range_m` without overshooting!) via `owner_body.move_and_collide(Vector3(dir.x, 0.0, dir.z) * step)` against world mask `1`.
  - Exact 60 Hz trace (`start = 8.0 m`, `strike_range_m = 1.6 m`, `speed_mps = 3.0 m/s`, `delta = 1/60`, `0.05 m/tick`):
    - Ticks `0..127` (`128` moves): moves `-0.05 m/tick`, finishing tick `127` at `dist_xz = 1.60 m`.
    - Tick `128` (pre-move check): `dist_xz <= 1.6 + 1e-4` -> enters **`REQUEST_TOKEN`** (`tick 128`).
    - Tick `129` (`REQUEST_TOKEN` tick): calls `token_provider.request_attack_token(owner_body)` -> granted -> enters **`TELEGRAPH`** (`tick 129`).
    - Ticks `129..182` (`54` ticks = `0.90 s`): `TELEGRAPH` ticks & refreshes token; Tick `183` transitions -> **`STRIKE`** (`strike_executed` emitted once).
    - Ticks `183..197` (`15` ticks = `0.25 s`): `STRIKE` ticks & refreshes token; Tick `198` releases token & returns -> **`PURSUE`**.
  - On invalid `try_transition`, emit `transition_rejected(from, to, reason)` once with no state change. `CombatTarget.stagger_requested` enters/extends `STAGGER` and releases token; `CombatTarget.died` transitions to terminal `DEFEAT` once, releases token once, emits `defeated` once.

### 3.4 `CombatStrikeRequest` & `CombatHitCheck` (`B-2`, `B-6`, `B-7`)
- **`B-7` Vector Alignment:** `CombatStrikeRequest` uses **`SafetyTypes.Vec`** directly (`SafetyTypes.Vec.RAY`, `SafetyTypes.Vec.MELEE`, `SafetyTypes.Vec.AOE`). Requests with `AIM_ASSIST` or `BALLISTIC` (or invalid values) return rejected `Outcome` with `reason = &"UNSUPPORTED_VECTOR"` without calling `apply_damage`.
- **`B-2` Exclude Self:** Callers (`CombatRouter` & `CombatHitCheck.execute`) build a typed `var exclude_rids: Array[RID] = []` containing `player.get_rid()` (plus caller `exclude`) before passing to `filter.evaluate_ray_target(..., exclude_rids)` with `collide_with_bodies = true`.
- **`A7` Field Alignment:**
  - `RAY`: calls `filter.evaluate_ray_target(...)`; if `not verdict.allow_fire` -> `Outcome.reason = &"SUPPRESSED"` and `excluded.append(verdict.blocking_entity_id)`; else checks direct collider or `use_assist` nearest `filter.filter_aim_candidates(...)` within `assist_cone_deg` -> `filter.can_register_hit(...)` -> layered `NEUTRAL` gate -> `apply_damage`.
  - `MELEE`: calls `filter.filter_melee_targets(...)`, copies **`res.blocked_entity_ids`** into `Outcome.excluded`; if `res.suppressed` and no targets -> `SUPPRESSED`; else runs `NEUTRAL` gate + `apply_damage` on `res.allowed_targets`.
  - `AOE`: calls `filter.filter_aoe_targets(center, radius, candidates, true)`, copies **`res.blocked_entity_ids`** into `Outcome.excluded` and `res.protected_nearby` into `Outcome.fear_notified`; runs `NEUTRAL` gate + `apply_damage` on `res.allowed_targets` (flat damage).
- **`B-6` Freed Candidates:** Filters/skips invalid/freed entries in `candidates` cleanly using `is_instance_valid` before queries.

### 3.5 `FightEligibilityAdapter` (`STOP-02`, `C`, Audit Fix #3)
- Static `build(player: Variant, mode_name: StringName = &"ESCAPE", arena_parent_ok: bool = true) -> FightEligibility`:
  - Reads `combat_loop.test_state.*` (`eligibility_open`, `pursuit_gap_m`, `arena_available`) and live `player` state (`is_vaulting()`, `is_staggered()`, guarded with `is_instance_valid`), and constructs via frozen `FightEligibility.make(...)`:
    - arg 1 (`has_weapon`): `eligibility_open` (`bool`)
    - arg 2 (`ammo`): `1 if eligibility_open else 0` (`int`)
    - arg 3 (`pursuit_gap_m`): `CombatTuning.f("combat_loop.test_state.pursuit_gap_m")` (`20.0`)
    - arg 4 (`arena_available`): `CombatTuning.b("combat_loop.test_state.arena_available") and arena_parent_ok`
    - arg 5 (`is_vaulting`): `bool(player.call("is_vaulting"))` if valid player has method else `false`
    - arg 6 (`is_staggered`): `bool(player.call("is_staggered"))` if valid player has method else `false`
    - arg 7 (`mode`): `mode_name` (defaults to live player mode string or `&"ESCAPE"`).
  - Isolates any whitelisted weapon/ammo symbol strictly inside `fight_eligibility_adapter.gd`; `fight_gate.gd` stays frozen. `S8.1` tests both `eligibility_open = false` (gate rejects with weapon/ammo reasons) and `eligibility_open = true` (`FightGate.evaluate(...).is_empty()` returns `true` -> enters fight cleanly).

### 3.6 `CombatRouter` (`B-2`, `B-4`, `B-6`)
- **`A3` / `B-4` Connect Before Enter + Transition Timeout + Gate Rejection Guard:**
  - `request_fight()`: if phase != `IDLE` -> return `false` (no gate call). Builds eligibility via adapter, calls `gate.request_fight(e)`. If it returns `false` or does not transition cleanly -> stays `IDLE` and relays `fight_rejected`.
  - Connects `transition.entered_arena` BEFORE `transition.enter({})`. Sets phase `TRANSITIONING` and resets `_transition_elapsed_s = 0.0`.
  - On `TRANSITIONING` `_physics_process(delta)`: increments `_transition_elapsed_s`; if `>= CombatTuning.f("combat_loop.transition_timeout_s")` (`5.0 s`), invokes idempotent failure cleanup (`&"TRANSITION_TIMEOUT"`).
  - Resolves `arena_root` via `transition.get_active_arena()` (or `find_arena_root`), then calls `encounter.begin(arena_root)` (`2 HOSTILE_AGENT` + `1 PROTECTED_CAMEO`). If arena missing or `begin()` fails: executes idempotent cleanup (`_cleanup_once`, frees partially spawned nodes, clears pool, calls `var did_ret := bool(transition.return_to_run(&"ABORT"))` ONCE if `transition != null`, and calls `gate.notify_returned(&"ABORT")` when `transition == null or not did_ret or transition.get("_fight_gate") != gate`). `S8.5/S8.6` tests verify: (a) same-gate `return_to_run == false` -> `notify_count == 1`, (b) different-gate `return_to_run == true` -> router `gate` `notify_count == 1`, and (c) double cleanup -> `notify_count == 1`.
- **`A7` Correct Polarity on `tick_reticle` per `ACTIVE` tick:**
  - Order (`process_physics_priority = -10`):
    1. `pool.tick(delta)`
    2. Watchdog timer (`combat_loop.encounter_timeout_s`) -> `encounter.abort(&"TIMEOUT")`
    3. `var verdict := filter.evaluate_ray_target(space, look.origin, look.direction, ray_max_m, 0xFFFFFFFF, [player.get_rid()])` -> `var lowered := filter.tick_reticle(verdict, delta)` -> `_reticle_fire_allowed = not lowered`! (`test_strike(RAY)` suppresses whenever `_reticle_fire_allowed == false`!)
- **Normal Ending:** Connects `encounter.ended` BEFORE `begin()`. On `ended`, disconnects per-encounter listeners, sets `ENDING` -> deferred `IDLE`, leaves `return_to_run` / `notify_returned` strictly to `EncounterController`.

---

## 4. `tuning.json` Additions (`28` Keys under `combat_loop.*`)
Exact `27` keys from Claude v1 PLUS `transition_timeout_s` (`value: 5.0, min: 1.0, max: 30.0, unit: "s", source: "TASK_004", status: "TEST"`).

---

## 5. Micro-Batches & Reconciled `S8` Tests (`D1–D3`)
- **D1 (`tuning.json` + `tuning_schema_test.gd` + `CombatTuning` + `CombatDummy` + `DummyThreatAgent` + `S8.0`/`S8.2`/`S8.3` + `agent_fsm_trace.json`)**: includes `B-3` center-to-center trace (`128 -> 129 -> 183 -> 198`), `B-5` alive HP assertion, `B-6` freed-holder test.
- **D2 (`CombatStrikeRequest` + `CombatHitCheck` + `FightEligibilityAdapter` + `S8.1`/`S8.4`)**: includes `B-7` unsupported vector rejection, `A7` `blocked_entity_ids`, `C` `eligibility_open=false/true` FightGate test + frozen `fight_gate.gd` SHA verification, `B-6` freed candidate test.
- **D3 (`CombatRouter` + `CombatDebugPanel` + `combat_loop_test.tscn` + `CombatLoopHost` + `S8.5`/`S8.6`/`S8.7` + CI update)**: includes `B-2` self-hit `player.get_rid()` RAY exclusion test, `B-4` gate rejection / transition timeout / double cleanup (`notify_count == 1`) tests, `S8.6 D` spy transition calling `gate.notify_returned` internally, 20-cycle leak/memory bound, ANGLE `combat_loop_test.tscn` boot, `S8.7` frozen hashes.
