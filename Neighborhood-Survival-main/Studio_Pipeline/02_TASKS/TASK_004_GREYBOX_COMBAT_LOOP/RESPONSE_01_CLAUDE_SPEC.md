# TASK_004 v1 Specification: Greybox Playable Encounter Loop

**Branch:** `task/004-greybox-combat-loop`, from tag `milestone-03-foundation-8eda6be`. All paths are relative to `Game/`. All numbers are TEST values.

**Contracts I'm assuming** (DeepSeek verifies each against the merged tree before D3). If one fails, the batch stops and files a spec amendment. No frozen file gets edited.
- **A1 FightGate:**
  - `request_fight(e: FightEligibility) -> bool`.
  - Signals `fight_requested(arena_id)` and `fight_rejected(reasons: PackedStringArray)`.
  - `notify_returned(outcome)`, with the cooldown per 002B S4.2.
- **A2 FightEligibility:** fields `has_weapon`, `ammo`, `pursuit_gap_m`, `arena_available`, `is_vaulting`, `is_staggered`, `mode: StringName`.
- **A3 ArenaTransition:** `enter(snapshot: Dictionary)` and `return_to_run(outcome)`. It instantiates `fight_test_arena.tscn` with markers `SpawnPoint_01..03`, `ReturnMarker` and `PlayerSpawn`. It may or may not expose the arena root, so the router locates the root by marker lookup (section 2.2).
- **A4 EncounterController (TASK_003):**
  - `configure`, `attach`, `begin(arena_root) -> bool` (parents spawned nodes at marker transforms), `request_attack_token`, `request_retreat`, `abort`, `is_running`, and signals `ended` and `target_defeated`.
  - On end it frees spawns, clears the pool, emits `ended`, then calls `transition.return_to_run(outcome)` and `gate.notify_returned(outcome)` once each.
- **A5 AttackTokenPool:** `setup(max, ttl)`, `request_token`, `refresh_token`, `has_token`, `release_token`, `tick`, `get_active_count`. If `refresh_token` is absent from the merged code, the only allowed edit is adding that one method, with no behavior change elsewhere.
- **A6 Player and CameraRig:**
  - `Player.apply_stagger(duration := -1.0, impulse := Vector3.ZERO) -> bool`.
  - `get_gameplay_mode()`, `get_locomotion_state()`, `is_staggered()`.
  - `CameraRig.get_look_ray(max_distance) -> Dictionary` with origin, direction and end.
- **A7 CombatTarget and SafetyTargetFilter:** as in the TASK_003 spec.

**STOP-02 reconciliation:** the frozen `FightEligibility` struct has fields literally named `has_weapon` and `ammo`, and the router must fill them without editing `fight_gate.gd`.
- Only `fight_eligibility_adapter.gd` may contain the exact strings `.has_weapon` and `.ammo`, assigned the constants true/1 or false/0 from a single `eligibility_open` flag.
- No weapon or ammo semantics exist anywhere. The grep guard whitelists those two assignments in that one file.
- ChatGPT should confirm this reading of STOP-02.

## 1. File manifest

**New files**

| Path | Contents |
|---|---|
| `scripts/combat/combat_tuning.gd` | `CombatTuning`, the sole tuning accessor |
| `scripts/combat/combat_strike_request.gd` | `CombatStrikeRequest` |
| `scripts/combat/combat_hit_check.gd` | `CombatHitCheck` (the only caller of `apply_damage`) |
| `scripts/combat/fight_eligibility_adapter.gd` | `FightEligibilityAdapter` (STOP-02 whitelist file) |
| `scripts/combat/dummy_threat_agent.gd` | `DummyThreatAgent` |
| `scripts/combat/combat_dummy.gd`, `scenes/combat_dummy.tscn` | `CombatDummy`, the reusable wrapper |
| `scripts/combat/combat_router.gd` | `CombatRouter` |
| `scripts/combat/combat_debug_panel.gd` | Optional debug buttons for the harness only |
| `scenes/combat_loop_test.tscn`, `scripts/combat_loop_host.gd` | Test harness (at most 12 primitive meshes, 0 shadow lights) |
| `tests/test_combat_loop.gd` | Suite S8 |
| `tests/golden/agent_fsm_trace.json` | Frozen after the first green run |

**Allowed existing edits (additive only)**
- `configuration/tuning.json`: append-only `combat_loop.*`.
- `tests/tuning_schema_test.gd`: add the new keys.
- The CI test list: add S8.
- `scripts/combat/attack_token_pool.gd`: conditional, `refresh_token` only (A5).

**Frozen (SHA-256 equals base):**
- `player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `main.gd`, `debug_overlay.gd`
- `tuning.gd`, `perf_logger.gd`, `main.tscn`, `project.godot`
- `fight_gate.gd`, `arena_transition.gd`
- `vault/*`, `chunks/*`, `fight_test_arena.tscn`
- `combat_foundation_test.tscn`

**Integration scope:** `Main` is frozen, so CombatRouter lives only in the `combat_loop_test.tscn` harness. Wiring it into the real game scene is a later task.

## 2. Contracts

### 2.1 Tuning accessor and dummy wrapper

```
class_name CombatTuning extends RefCounted
  const DEFAULTS: Dictionary          # every combat_loop.* key -> TEST fallback; must equal tuning.json
  static func f(key: String) -> float
  static func i(key: String) -> int
  static func b(key: String) -> bool  # resolve via Engine.get_main_loop().root.get_node_or_null("Tuning"); key must be in DEFAULTS
```
No bare `Tuning.` identifier appears anywhere in the new files.

```
class_name CombatDummy extends CharacterBody3D
  enum Role {HOSTILE_AGENT, PROTECTED_CAMEO, PROTECTED_ALLY, NEUTRAL, UNTAGGED}
  func configure(role: int, entity_id: StringName) -> void
  func get_agent() -> DummyThreatAgent          # null unless HOSTILE_AGENT
```
- `configure` builds `SafetyTag` (faction by role; UNTAGGED builds none), `CombatTarget`, one BoxShape `CollisionShape3D` (every dimension at least `dummy.min_collider_dim_m`), and one BoxMesh `Visual`. Only HOSTILE_AGENT gets a `DummyThreatAgent`.
- Entity ids are anonymous: `agent_01`, `agent_02`, `cameo_test_01`, `ally_test_01`, `neutral_test_01`, `untagged_test_01`.
- **Failure modes:** calling `configure` twice is ignored (first call wins). A collider dimension below the minimum is clamped to the minimum.

### 2.2 CombatRouter

```
class_name CombatRouter extends Node          # process_physics_priority = -10 so pool.tick runs first each tick
  enum Phase {IDLE, TRANSITIONING, ACTIVE, ENDING}
  signal phase_changed(old_phase: int, new_phase: int)
  signal strike_resolved(outcome: CombatHitCheck.Outcome)
  signal player_hit(agent_id: StringName, stagger_s: float, accepted: bool)
  signal loop_ended(outcome: StringName, reason: StringName)
  signal bind_failed(missing: PackedStringArray)
  func bind(refs: Dictionary) -> bool       # keys: player, camera_rig, gate, transition, encounter, filter, pool
  func bind_debug_ui(ui: Object) -> bool    # duck-typed: signal action_requested(action: StringName)
  func unbind() -> void
  func request_fight() -> bool
  func test_strike(vec: int) -> CombatHitCheck.Outcome   # null unless ACTIVE
  func request_retreat() -> bool
  func abort(reason: StringName = &"ABORT") -> bool
  func get_phase() -> int
  func get_candidates() -> Array[Node3D]
  func get_stats() -> Dictionary            # strikes, rejected, player_hits, player_hits_rejected, late_strikes_dropped
  static func find_arena_root(from: Node) -> Node3D   # locates SpawnPoint_01..03 + ReturnMarker; null if incomplete
```
- **Bind:** `bind` verifies every member named in A1 to A7 via `has_method` and `has_signal`. If any is missing it returns false, emits `bind_failed` with the list, and makes no connections. On success it calls `encounter.configure(_spawn_dummy, filter, pool)` and `encounter.attach(gate, transition)`.
- **Debug UI actions:** `&"fight"`, `&"strike_ray"`, `&"strike_melee"`, `&"strike_aoe"` and `&"retreat"`.
- **Valid transitions:** IDLE→TRANSITIONING (on `fight_requested`), TRANSITIONING→ACTIVE (`begin` returned true), TRANSITIONING→ENDING (failure path), ACTIVE→ENDING (encounter `ended`), ENDING→IDLE (deferred one frame, so the controller's return and notify calls finish first).
- **Round trip:**
  1. `request_fight` builds eligibility through the adapter. It uses the `combat_loop.test_state.*` keys and the live `player` state (`is_staggered`, vaulting from the locomotion state, mode name). It then calls `gate.request_fight(e)`. A false return leaves the phase at IDLE.
  2. The gate emits `fight_requested`, and the router moves to TRANSITIONING and calls `transition.enter({})` (an empty snapshot unless a snapshot provider is set).
  3. It finds the arena root in the order `arena_entered` signal, then `get_arena_root()`, then marker lookup.
  4. It calls `encounter.begin(arena_root)`.
  5. It activates every hostile agent against the player, and the phase becomes ACTIVE.
  6. The spawn factory builds index 0 and 1 as HOSTILE_AGENT and index 2 as PROTECTED_CAMEO. The router connects each agent's `strike_executed`.
- **Per ACTIVE physics tick, in order:**
  1. `pool.tick(delta)`.
  2. Watchdog: after `combat_loop.encounter_timeout_s`, call `encounter.abort(&"TIMEOUT")`.
  3. Reticle: evaluate the look ray and store `filter.tick_reticle(...)` as the current fire state.
- **Agent strikes:** `strike_executed` goes to `player.apply_stagger(stagger_s, impulse)` only while ACTIVE and `encounter.is_running()`. Otherwise it is dropped and `late_strikes_dropped` increments. If `apply_stagger` returns false the hit is recorded as not accepted.
- **End:** the router never calls `return_to_run` or `notify_returned` on the normal path. The EncounterController does, so each is called exactly once. On `ended` the router disconnects its per-encounter connections, clears its lists and emits `loop_ended`.
- **Failure modes:**

  | Condition | Behavior |
  |---|---|
  | Required member missing | Bind fails, no side effects |
  | `request_fight` while not IDLE | Returns false, reason BUSY, no gate call |
  | Gate rejects | Phase stays IDLE and `fight_rejected` is relayed |
  | Arena root not found, or `begin` returns false | Failure path (below) |
  | Watchdog timeout | `abort(TIMEOUT)` |
  | Player freed mid-encounter | `abort(PLAYER_LOST)`, once, no errors |
  | Router exits the tree mid-encounter | Abort once, disconnect |
- **Failure path:** the controller never started, so the router itself calls `transition.return_to_run(&"ABORT")` then `gate.notify_returned(&"ABORT")`, exactly once each, and emits `loop_ended(ABORT, reason)`.
- **Strike rules (`test_strike`):**
  - It returns null with reason NO_FILTER if no filter is bound, null if the phase is not ACTIVE, and null with reason COOLDOWN within `test_strike.cooldown_s` or twice in one tick.
  - A RAY strike additionally requires the reticle fire state to be true, otherwise the outcome reason is SUPPRESSED.
  - Candidates come from `get_candidates()`, which is the live spawned nodes.
- **Debug panel:** the five actions map one-to-one to the methods above. Buttons are at least 48 dp (96 px), placed inside the safe area via the 002A v2 `SafeAreaLayout`, and shown only in PRIVATE_DEV or the editor.

### 2.3 Strike request and hit check

```
class_name CombatStrikeRequest extends RefCounted
  enum Vec {RAY, MELEE, AOE}
  var vec: int; var use_assist: bool = false
  var origin: Vector3; var direction: Vector3; var center: Vector3
  static func ray(look_ray: Dictionary, use_assist := false) -> CombatStrikeRequest
  static func melee(origin: Vector3, forward: Vector3) -> CombatStrikeRequest
  static func aoe(center: Vector3) -> CombatStrikeRequest
class_name CombatHitCheck extends RefCounted
  class Entry:  entity_id: StringName; faction: int; stage: StringName   # &"FILTER"|&"HIT_VERDICT"|&"APPLY"
                applied: float; rejected: bool; killed: bool; hp_after: float; reason: StringName
  class Outcome: vec: int; accepted: bool; reason: StringName   # &"OK"|&"NO_FILTER"|&"SUPPRESSED"|&"NO_TARGET"
                 entries: Array[Entry]            # sorted by (distance, entity_id)
                 excluded: Array[StringName]      # protected ids removed before apply_damage
                 fear_notified: Array[StringName]
  func setup(filter: SafetyTargetFilter) -> void
  func execute(req: CombatStrikeRequest, space: PhysicsDirectSpaceState3D, candidates: Array[Node3D], exclude: Array[RID]) -> Outcome
```
Every vector goes through the filter, with no bypass. Amount, stagger, impulse, range, arc, radius and ray length all come from `combat_loop.test_strike.*`.
- **RAY:**
  1. `evaluate_ray_target`. If `fire_allowed` is false, the outcome reason is SUPPRESSED and the protected id goes to `excluded`.
  2. If the verdict has no target and `use_assist` is on, pick the nearest candidate returned by `filter_aim_candidates` within `assist_cone_deg`, with ties broken by `entity_id`. Otherwise the reason is NO_TARGET.
  3. `can_register_hit(origin, hit_position, target)` must return `allowed`.
  4. The NEUTRAL gate.
  5. The `apply_damage` call.
- **MELEE:** `filter_melee_targets`, with `protected_in_arc` recorded as `excluded`, then the NEUTRAL gate and `apply_damage` per target in order.
- **AOE:** `filter_aoe_targets(center, radius, candidates, true)`, with `protected_excluded` and `fear_notified` recorded, then the NEUTRAL gate and `apply_damage` per target. The amount is flat, with no falloff.
- **NEUTRAL gate:** a NEUTRAL target is rejected with `NEUTRAL_BLOCKED` before `apply_damage` unless `combat_loop.neutral_strike_allowed` is true. The TASK_003 `neutral_damageable` default is unchanged, so the two layers stack.
- **Failure modes:** a target without a `CombatTarget` child is rejected with `NO_COMBAT_TARGET`. `filter == null` is a null-filter outcome before any query. Packet impulse is the normalized vector from the strike origin to the target position times `test_strike.impulse`. Stagger is `test_strike.stagger_s`.

```
class_name FightEligibilityAdapter extends RefCounted
  static func build(player: Object, mode_name: StringName) -> FightEligibility
```
It builds the A2 struct from `combat_loop.test_state.*` and live `player` state, and is the only file with the whitelisted strings.

### 2.4 DummyThreatAgent

```
class_name DummyThreatAgent extends Node
  enum State {IDLE, PURSUE, REQUEST_TOKEN, TELEGRAPH, STRIKE, STAGGER, DEFEAT}
  signal state_changed(old_state: int, new_state: int)
  signal strike_executed(agent_id: StringName, stagger_s: float, impulse: Vector3)
  signal strike_whiffed(agent_id: StringName)
  signal defeated(agent_id: StringName)
  signal transition_rejected(from_state: int, to_state: int, reason: StringName)
  func setup(owner_body: CharacterBody3D, token_provider: Object, pool: AttackTokenPool) -> void
  func activate(target: Node3D) -> bool           # IDLE -> PURSUE; false otherwise
  func deactivate() -> void
  func try_transition(to_state: int) -> bool      # validated entry point, also used by tests
  func get_state() -> int
  func get_state_ticks() -> int
  func get_strikes_executed() -> int
  static func is_valid_transition(from_state: int, to_state: int) -> bool
```
**Valid transitions** (everything else is invalid):

| From | To |
|---|---|
| IDLE | PURSUE |
| PURSUE | REQUEST_TOKEN, STAGGER, DEFEAT, IDLE |
| REQUEST_TOKEN | TELEGRAPH, PURSUE, STAGGER, DEFEAT, IDLE |
| TELEGRAPH | STRIKE, PURSUE (token lost), STAGGER, DEFEAT, IDLE |
| STRIKE | PURSUE, STAGGER, DEFEAT, IDLE |
| STAGGER | PURSUE, DEFEAT, IDLE |
| DEFEAT | none (terminal) |

**Behavior:**
- **Processing:** `_physics_process` runs only outside IDLE and DEFEAT. No randomness; the only inputs are `delta` and the target position.
- **PURSUE:** moves in the horizontal plane with `owner_body.move_and_collide(dir × speed × delta)`, with y locked. It enters REQUEST_TOKEN when the distance is at most `strike_range_m` plus 1e-4.
- **REQUEST_TOKEN:** it calls `token_provider.request_attack_token(owner_body)`. If granted it enters TELEGRAPH. If denied it stands still and retries every `token_retry_s`. If the target moves beyond `strike_range_m + reacquire_margin_m` it returns to PURSUE.
- **TELEGRAPH:** lasts `telegraph_s` (54 ticks at 60 Hz), and the Visual tint changes. Every tick it calls `pool.refresh_token(owner_body)`. If that returns false or `has_token` is false it aborts to PURSUE with no strike.
- **STRIKE entry:** it emits `strike_executed` exactly once per STRIKE visit, and only if the token is held, the target is valid, the distance is within `strike_range_m + reacquire_margin_m` and the encounter is active. Otherwise it emits `strike_whiffed`. Duration is `strike_s` (15 ticks), refreshing the token each tick, then it releases the token and returns to PURSUE.
- **Hit reaction:**
  - `CombatTarget.stagger_requested` moves it to STAGGER with a stagger clamped to [`stagger_min_s`, `stagger_max_s`], releasing the token.
  - A hit while already in STAGGER extends the timer to the max of the remaining time and the new stagger, with no new transition. Knockback impulse is ignored.
- **Defeat:** `CombatTarget.died` moves it to DEFEAT from any state, releasing the token. It emits `defeated` exactly once. It then stops processing, and `try_transition` returns false.
- **Deactivate:** `deactivate()` (encounter end) returns any non-DEFEAT state to IDLE and releases the token.
- **Failure modes:**
  - An invalid transition changes nothing and emits `transition_rejected` once.
  - A freed target deactivates the agent.
  - An incomplete `setup` makes `activate` return false.
  - A missing token at STRIKE entry produces no emission.

## 3. tuning.json: `combat_loop.*`

Append-only (0 deletions). Each entry has `value`, `unit`, `min` and `max` (bool entries use `unit: "flag"`), plus `"source": "TASK_004"` and `"status": "TEST"`. `CombatTuning.DEFAULTS` mirrors every value.

| Key | Value | Range |
|---|---|---|
| `encounter_timeout_s` | 90 | 10–600 |
| `neutral_strike_allowed` | false | flag |
| `test_state.eligibility_open` | true | flag |
| `test_state.pursuit_gap_m` | 20.0 | 0–100 |
| `test_state.arena_available` | true | flag |
| `test_strike.amount` | 25.0 | 1–1000 |
| `test_strike.stagger_s` | 0.40 | 0.1–2.0 |
| `test_strike.impulse` | 4.0 | 0–20 |
| `test_strike.ray_max_m` | 60 | 10–200 |
| `test_strike.melee_range_m` / `melee_arc_deg` | 2.0 / 90 | 0.5–5 / 20–180 |
| `test_strike.aoe_radius_m` / `aoe_forward_m` | 4.0 / 4.0 | 1–12 / 0–15 |
| `test_strike.assist_cone_deg` | 6.0 | 0–30 |
| `test_strike.cooldown_s` | 0.25 | 0–2 |
| `agent.speed_mps` | 3.0 | 0.5–8 |
| `agent.strike_range_m` | 1.6 | 0.8–4 |
| `agent.reacquire_margin_m` | 1.0 | 0–5 |
| `agent.telegraph_s` | 0.9 | 0.3–3 |
| `agent.strike_s` | 0.25 | 0.1–1 |
| `agent.token_retry_s` | 0.4 | 0.1–2 |
| `agent.player_stagger_s` / `player_impulse` | 0.5 / 3.0 | 0.1–2 / 0–15 |
| `agent.stagger_min_s` / `stagger_max_s` | 0.1 / 2.0 | 0.05–1 / 0.5–5 |
| `dummy.width_m` | 0.6 | 0.5–1.5 |
| `dummy.hostile_height_m` / `cameo_height_m` | 1.8 / 1.2 | 0.5–3 / 0.5–2 |
| `dummy.min_collider_dim_m` | 0.5 | 0.5–2 |
| `budget.scene_max_meshes` | 12 | 1–64 |
| `budget.encounter_max_meshes` | 45 | 1–128 |
| `budget.memory_growth_mb` | 1.0 | 0.1–10 |

The existing `combat_foundation.max_active_attackers`, `token_ttl_s`, `test_hostile_hp` and `test_cameo_hp` are reused unchanged.

## 4. Batch split and S8 acceptance

**Batches** (each ends with its tests green and a DeepSeek diff audit)
- **D1:**
  - Add the keys, the schema test and `CombatTuning`.
  - Build `CombatDummy` and `DummyThreatAgent`.
  - Use a test-shim token provider over the real pool.
  - Freeze the trace golden.
  - Tests: S8.0 (key equality and static scans), S8.2, S8.3.
- **D2:** `CombatStrikeRequest`, `CombatHitCheck` and the eligibility adapter. Tests: S8.1 and S8.4.
- **D3:**
  - `CombatRouter`, the debug panel, the test scene and host.
  - Tests: S8.5, S8.6, S8.7.
  - Update the CI list.
  - Then tag `milestone-04-combat-loop-<sha>`.

**S8.0: preconditions and guards**
1. Every `combat_loop.*` key in `tuning.json` equals its `CombatTuning.DEFAULTS` value, and each has full provenance with the value inside its range.
2. Contract probe: every assumed member in A1 to A7 exists. The failure message lists each missing member.
3. Static scans:
   - `apply_damage(` appears only in `combat_hit_check.gd`.
   - No write to `.hp` appears in any new file.
   - No bare `Tuning.`.
   - Zero hits for the STOP-02 token list in new files. The two whitelisted assignment forms in the adapter are the only exception.
4. The 389 existing tests still pass.

**S8.1: safety, all 5 vectors**

The five vectors are ray, assist-ray, ballistic, melee and AoE. Targets: cameo, ally, neutral (default policy), untagged, and a freed instance.
1. For each vector and target:
   - The protected targets are excluded or rejected with PROTECTED or PROTECTED_IN_PATH.
   - Neutral gives `NEUTRAL_BLOCKED`, and untagged gives UNTAGGED.
   - HP, agent state, velocity and the token set are unchanged.
   - There is no `damaged` and no `stagger_requested`.
2. `apply_damage(packet, null)` gives NO_FILTER. An unbound router's `test_strike` returns NO_FILTER before any filter call.
3. With `neutral_strike_allowed` and `neutral_damageable` both true, the neutral takes the damage (positive control).
4. The cameo's HP is at maximum at the end of every scenario.
5. A hostile takes damage in every vector, with one `damaged` each.

**S8.2: token lifecycle**
1. A grant: an agent in range reaches TELEGRAPH.
2. A deny: with pool max 1 and two agents in range, only one is in TELEGRAPH or STRIKE at any tick. The other retries every `token_retry_s` ±1 tick.
3. A refresh: with TTL 1.0 s and telegraph plus strike totalling 1.15 s, there is no EXPIRED event and the strike is emitted.
4. An expiry: with a frozen holder, the token is released with EXPIRED at TTL ±1 tick, exactly once. On unfreeze the agent aborts to PURSUE with no strike.
5. A release on stagger: a hit during TELEGRAPH enters STAGGER and releases the token the same tick, with no strike.
6. A release on defeat: exactly one release event.

**S8.3: agent state machine**
1. Every valid edge in the table is exercised.
2. These invalid edges return false with no state change and one `transition_rejected` each: IDLE→STRIKE, IDLE→TELEGRAPH, PURSUE→STRIKE, PURSUE→TELEGRAPH, REQUEST_TOKEN→STRIKE, TELEGRAPH→REQUEST_TOKEN, STRIKE→TELEGRAPH, STAGGER→STRIKE, and DEFEAT→any.
3. `strike_executed` fires exactly once per STRIKE visit, and a whiff fires `strike_whiffed` with no stagger on the player.
4. A lethal hit from each of the 6 non-terminal states gives DEFEAT once, one `died` and one `defeated`. Further damage returns DEAD.
5. A re-hit in STAGGER extends the timer with no extra transition.
6. After `deactivate`, no strike is emitted.
7. The trace golden: an agent starting 8.0 m from a stationary target enters REQUEST_TOKEN at tick 128 ±2, TELEGRAPH at 129, STRIKE at 183, and returns to PURSUE at 198. The first green run freezes the exact ticks.
8. The same trace is identical across two runs.

**S8.4: damage determinism**
1. A hostile with HP 100 and four hits of 25 reports applied 25, HP 75, 50, 25, 0, reason OK, with `killed` only on the fourth. The packet impulse equals the normalized direction times 4.0, and stagger is 0.4.
2. A rejected hit leaves HP, agent state, tokens and velocity untouched.
3. The Entry transcript is identical across 2 runs.

**S8.5: router**
1. A bind missing a member returns false, emits `bind_failed` with the list and makes no connections.
2. `test_strike` returns null outside ACTIVE. A second strike inside the cooldown returns COOLDOWN.
3. `request_fight` while busy returns false (BUSY) with no gate call. Gate rejection is relayed (the test asserts only that reasons exist and `fight_rejected` fired).
4. A watchdog timeout gives `ended(ABORT)` once. A freed player mid-encounter gives one abort and no errors.
5. A late agent strike after the end is dropped and counted.
6. Debug-panel presses call the right router methods.

**S8.6: round trip (A to C use the real FightGate, ArenaTransition and EncounterController; D uses spies)**
- **A, WON:** `request_fight`, then `fight_requested`, then `enter`, then `begin` with 2 agents and the cameo spawned. The agents are defeated by melee strikes. Assert:
  - `ended(WON)` fires exactly once.
  - The arena is freed exactly once.
  - The gate is in cooldown.
  - An immediate second request is rejected.
  - After the cooldown and one tick a request is accepted again.
  - The cameo HP is at maximum.
- **B, passive player:** at least one `apply_stagger` is accepted with no duplicate strike inside one STRIKE visit. Then `request_retreat` gives `ended(RETREAT)` once.
- **C, ABORT:** `abort("TEST")` at tick 5 gives one `ended(ABORT)`, the same cleanup, and a later abort or retreat does nothing.
- **D, spy variants:** the spies' call counters prove `return_to_run` and `notify_returned` run exactly once each, in that order, for WON, RETREAT and ABORT. The begin-failure path (missing markers) calls each exactly once with ABORT.
- **Leak checks after every scenario plus 2 frames:**
  - Node count equals the baseline.
  - Orphans are 0.
  - The `safety_tag` group is back to its baseline.
  - Active tokens are 0, and the router phase is IDLE.
- **20 seeded cycles** with a random outcome mix grow static memory by at most `budget.memory_growth_mb`.
- **Scene budgets:**
  - The scene file has at most 12 meshes.
  - Runtime meshes during ACTIVE are at most 45.
  - There are 0 shadow-casting lights.
  - Every collider dimension is at least 0.5 m.
  - The agents never target the cameo.
- **Boot:** `combat_loop_test.tscn` exits 0 under ANGLE GL Compatibility.

**S8.7: guards**
1. The SHA-256 of every file in the frozen list equals the base.
2. The `tuning.json` diff has 0 deletions.
3. No media files in `Game/`, and zero paths or commits from `showcase/*`.
4. `git merge-base --is-ancestor milestone-03-foundation-8eda6be HEAD` is true.
5. `player.gd`'s existing grep guard is still clean.