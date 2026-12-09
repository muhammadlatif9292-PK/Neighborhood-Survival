WORK ORDER 1 (APPROVED BY CHATGPT) — TASK_003 FOUNDATIONS SPECIFICATION

TASK_002B Stage B is provisionally approved (247/247 PASS; CI APK run 47981443204 running). Now specify TASK_003 Foundation Interfaces cleanly on branch task/003-combat-foundation WITHOUT implementing full combat/weapon balancing/gore/enemy AI yet, and WITHOUT touching frozen TASK_002A/002B files (player.gd, touch_input.gd, camera_rig.gd, gameplay_router.gd) or [OPEN] Bible items (G13, S10-S14, P8, A4, K1 likenesses).

Specify strictly these 4 decoupled Godot 4.3 modules + primitive-only test scene & automated verification suite (S5–S7):

SafetyTargetFilter (Game/scripts/combat/safety_target_filter.gd, class_name SafetyTargetFilter):

Standalone target protection gate (PROTECTED_CAMEO / PROTECTED_ALLY / NEUTRAL / HOSTILE).
Query API covering ALL 5 vectors: aim reticle ray (evaluate_ray_target), aim-assist candidate filter (filter_aim_candidates), ballistic hit validation (can_register_hit), area blast filter (filter_aoe_targets), melee arc filter (filter_melee_targets).
Protected entity tag (SafetyEntityTag
optional fear state CALM -> RATTLED -> PANICKING -> BOLTS, strictly 0 HP damage).
Must suppress weapon fire / lower reticle cleanly when reticle intersects a protected cameo.

PrayerSchedule (Game/resources/prayer_schedule.gd, Game/scripts/systems/prayer_schedule_service.gd):

Data + JSON save-state contract ONLY (no invented ritual/fiqh details, zero combat buffs P1, zero fail punishment P2).
Encodes Owner-confirmed 5 daily periods (FAJR: 4 [2 farz+2 sunnah], ZUHR: 10 [4 sunnah+4 farz+2 sunnah], ASR: 4 [4 farz], MAGHRIB: 5 [3 farz+2 sunnah], ISHA: 9 [4 farz+2 sunnah+3 witr] = 32 daily rak'ahs), purification_mode (WUDU when water source present else TAYAMMUM), safe_pocket_radius_m (30.0 [TEST], refuses cleanly if alerted enemy in range), and posture_clip_roles list externalized for future Owner recordings.
Serializable save dict (to_save_dict / from_save_dict, schema_version, unlit missed periods).

Combat Foundation Interfaces (Game/resources/damage_packet.gd, Game/scripts/combat/combat_target.gd, Game/scripts/combat/attack_token_pool.gd, Game/scripts/combat/encounter_controller.gd):

Pure interface layer (no hardcoded G13 weapon stats, no gore, no full enemy locomotion AI):
DamagePacket (amount, impulse, stagger_s, hit_point, hit_normal, source_kind).
CombatTarget (entity_id, faction, max_hp, hp, is_alive(), apply_damage(packet, filter) -> strictly 0 damage & rejected if SafetyTargetFilter flags protected!).
AttackTokenPool (max_active_attackers = 2 [TEST], request_token, release_token, auto-prunes freed targets).
EncounterController hooking cleanly to ArenaTransition / FightGate (SpawnPoint_01..03, completion/retreat/abort hooks).

Primitive-Only Test Scene + S5/S6/S7 Suites:

Append-only tuning.json keys (prayer.*, combat_foundation.* with status: "TEST", provenance, min/max).
Game/scenes/combat_foundation_test.tscn (<= 12 meshes, 0 shadow lights, >= 0.5m colliders, 1 protected cameo primitive + 2 target dummies).
Headless tests test_safety_and_prayer.gd (S5 cameo 0-damage & suppression across all 5 vectors + fear transitions, S6 32-rak'ah schedule / safe-pocket gate / zero buffs / save-load roundtrip) and test_combat_foundation.gd (S7 token cap <=2, defeat/abort lifecycle, 0 orphans), broken into micro-batches C1–C4 for Gemini Neon High + DeepSeek audit.

Keep response concise and exact: contracts, signatures, tuning keys, and S5–S7 assertions.

Message collapsed
Show more
5 minutes ago



Claude responded: TASK_003 v1 Specification: Foundation Interfaces
Updating memory
Added to memory
neighborhood-survival-game.md

Added to memory neighborhood-survival-game.md
TASK_003 v1 Specification: Foundation Interfaces

Branch: task/003-combat-foundation, cut from the commit with the 002B Stage B tag. All paths are relative to Game/. Every number is a TEST value in configuration/tuning.json, except the owner-confirmed rak’ah counts (section 1).

Rules that apply to everything below:

Frozen: nothing from 002A or 002B is edited. That includes player.gd, touch_input.gd, camera_rig.gd, gameplay_router.gd, project.godot, fight_gate.gd, arena_transition.gd, and all vault_* and chunk_* files. There are no new autoloads.
Open Bible items (G13, S10–S14, P8, A4, K1, title): no weapon names or stats, no likeness data, no names for the cameo, and no ritual wording. Cameo entity_id values are anonymous (cameo_test_01).
Tuning access: no bare Tuning. identifier in any new file. Resolve it through Engine.get_main_loop().root.get_node_or_null("Tuning") with in-code fallbacks equal to the TEST values. Tests use load() and untyped variables, so -s runs never hit early-compile failures.
Types: the cyclic reference between tag and filter is avoided by putting shared enums in safety_types.gd.
1. File manifest
Path	Action	Content
scripts/combat/safety_types.gd	NEW	class_name SafetyTypes (enums and constants)
scripts/combat/safety_entity_tag.gd	NEW	SafetyEntityTag and the fear ladder
scripts/combat/safety_target_filter.gd	NEW	SafetyTargetFilter
resources/damage_packet.gd	NEW	DamagePacket
scripts/combat/damage_result.gd	NEW	DamageResult
scripts/combat/combat_target.gd	NEW	CombatTarget
scripts/combat/attack_token_pool.gd	NEW	AttackTokenPool
scripts/combat/encounter_controller.gd	NEW	EncounterController
resources/prayer_schedule.gd	NEW	PrayerSchedule
scripts/systems/prayer_context.gd	NEW	PrayerContext
scripts/systems/prayer_schedule_service.gd	NEW	PrayerScheduleService
configuration/prayer_schedule.json	NEW	Owner-confirmed counts (not a tuning file)
configuration/tuning.json	MODIFY, append-only	prayer.* and combat_foundation.*
scenes/combat_foundation_test.tscn	NEW	Primitive test scene
tests/test_safety_and_prayer.gd	NEW	S5 and S6
tests/test_combat_foundation.gd	NEW	S7
tests/tuning_schema_test.gd and the CI test list	MODIFY	Add the new keys and the two suites

Why the counts are not in tuning: rak’ah counts are content, not tunables.

prayer_schedule.json carries schema_version, status: "OWNER_CONFIRMED", a source note, periods and posture_clip_roles.
posture_clip_roles ships empty. The owner fills it from the recordings.
The units, in the owner’s listing order:
FAJR: FARZ 2, SUNNAH 2
ZUHR: SUNNAH 4, FARZ 4, SUNNAH 2
ASR: FARZ 4
MAGHRIB: FARZ 3, SUNNAH 2
ISHA: FARZ 4, SUNNAH 2, WITR 3
2. Contracts
2.1 Safety

class_name SafetyTypes
  enum Faction {PROTECTED_CAMEO, PROTECTED_ALLY, NEUTRAL, HOSTILE}
  const UNTAGGED := -1
  enum FearState {CALM, RATTLED, PANICKING, BOLTS}
  enum Vec {RAY, AIM_ASSIST, BALLISTIC, AOE, MELEE}

class_name SafetyEntityTag extends Node        # direct child named "SafetyTag" of the entity root
  const GROUP := &"safety_tag"                 # joins in _enter_tree, leaves automatically
  @export var entity_id: StringName
  @export var faction: SafetyTypes.Faction
  @export var fear_enabled: bool = false
  signal fear_state_changed(old_state: int, new_state: int)
  static func find_for(obj: Object) -> SafetyEntityTag     # climbs parents from a collider
  func get_world_aabb() -> AABB                            # union of the owner's CollisionShape3D boxes
  func get_fear_state() -> int
  func report_threat_distance(d_m: float) -> void
  func report_gunfire(d_m: float) -> void
  func report_explosion(d_m: float) -> void
  func report_grab_attempt() -> void
  func notify_rescued() -> void                            # BOLTS -> RATTLED only
  func reset_fear() -> void
No damage path: the tag has no HP and no damage method.
Fear ladder:
Steps are adjacent only: CALM → RATTLED → PANICKING → BOLTS. Emissions never skip a state, even when the trigger targets a higher level.
A threat within fear.rattled_distance_m or gunfire within fear.gunfire_radius_m targets RATTLED.
A grab attempt or an explosion within fear.explosion_radius_m targets PANICKING.
PANICKING held for fear.bolt_after_s becomes BOLTS.
Each state decays one step toward CALM after fear.recover_after_s without triggers.
BOLTS exits only through notify_rescued().
Processing: the tag processes itself only while fear_enabled and not settled at CALM, and calls set_physics_process(false) otherwise.

class_name SafetyTargetFilter extends RefCounted
  class RayVerdict:  fire_allowed: bool; reticle_lowered: bool; target: Object; faction: int
                     entity_id: StringName; distance_m: float
                     reason: StringName      # &"CLEAR" | &"PROTECTED_HIT" | &"PROTECTED_MARGIN" | &"UNTAGGED_HIT"
  class HitVerdict:  allowed: bool; reason: StringName; entity_id: StringName
                     # &"OK" | &"PROTECTED" | &"PROTECTED_IN_PATH" | &"UNTAGGED" | &"INVALID_TARGET"
  class AoeResult:   damageable: Array[Node]; protected_excluded: Array[StringName]; fear_notified: Array[StringName]
  class MeleeResult: targets: Array[Node]; protected_in_arc: Array[StringName]
  signal protected_blocked(entity_id: StringName, vector: int)
  signal reticle_lowered(entity_id: StringName)
  signal reticle_cleared
  func setup(tree: SceneTree) -> void                       # reads the safety_tag group
  func classify(target: Object) -> int                      # Faction or UNTAGGED
  func is_protected(target: Object) -> bool                 # PROTECTED_*, or UNTAGGED under policy PROTECT
  func evaluate_ray_target(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3,
        max_distance_m: float, mask: int = 0xFFFFFFFF, exclude: Array[RID] = []) -> RayVerdict
  func tick_reticle(verdict: RayVerdict, delta: float) -> bool        # final fire_allowed with hold
  func filter_aim_candidates(origin: Vector3, candidates: Array[Node3D]) -> Array[Node3D]
  func can_register_hit(origin: Vector3, hit_position: Vector3, target: Object) -> HitVerdict
  func filter_aoe_targets(center: Vector3, radius_m: float, candidates: Array[Node3D],
        notify_fear: bool = true) -> AoeResult
  func filter_melee_targets(origin: Vector3, forward: Vector3, range_m: float, arc_deg: float,
        candidates: Array[Node3D]) -> MeleeResult
  func get_stats() -> Dictionary      # per Vec: {queries, blocked}
  func reset_stats() -> void
Fail closed: untagged_policy is PROTECT by default, and a freed or invalid instance is always rejected. An untagged target logs a SAFETY_UNTAGGED warning.
Margin rule: a protected entity counts as hit when the ray or segment passes within protect_margin_m of its world AABB surface. It applies only to protected entities nearer than the first hit.
Reticle hold: once lowered, fire stays suppressed for reticle_hold_s after the ray clears.
Ray rule: the nearest hit decides. A protected entity behind a nearer hostile does not suppress fire.
Aim assist: it includes HOSTILE only, plus NEUTRAL when aim_assist_includes_neutral. It also drops any candidate whose line from the origin passes within the margin of a protected entity.
Ballistic: it rejects a protected target, and also a protected entity inside the margin on the segment from muzzle to hit.
AoE: protected entities are removed from damageable. With notify_fear, entities within radius + fear_extra_m get report_explosion(distance). The filter never changes HP.
Melee: protected entities are never in targets. Those inside range and arc are listed in protected_in_arc so a later layer can choose a non-damaging reaction.
2.2 Combat foundation

class_name DamagePacket extends Resource
  enum SourceKind {RANGED, MELEE, AOE, ENVIRONMENT}
  @export var amount: float; impulse: Vector3; stagger_s: float; hit_point: Vector3; hit_normal: Vector3
  @export var source_kind: SourceKind
  func is_valid() -> bool            # finite, amount >= 0, stagger_s >= 0, amount <= max_packet_amount

class_name DamageResult extends RefCounted
  var applied: float; rejected: bool; killed: bool
  var reason: StringName             # &"OK" | &"PROTECTED" | &"UNTAGGED" | &"NO_FILTER" | &"DEAD" | &"INVALID_PACKET"

class_name CombatTarget extends Node     # direct child named "CombatTarget"; needs the sibling SafetyTag
  @export var max_hp: float = 100.0
  var hp: float
  var entity_id: StringName          # read-through to the tag
  var faction: int                   # read-through to the tag, or UNTAGGED
  signal damaged(packet: DamagePacket, applied: float, hp_after: float)
  signal stagger_requested(stagger_s: float, impulse: Vector3)
  signal died(entity_id: StringName)
  signal damage_rejected(entity_id: StringName, reason: StringName)
  func is_alive() -> bool
  func apply_damage(packet: DamagePacket, filter: SafetyTargetFilter) -> DamageResult
  func reset() -> void
  func get_hp_fraction() -> float
Order of checks: NO_FILTER, then PROTECTED or UNTAGGED, then INVALID_PACKET, then DEAD. Safety always wins.
Rejected means no effect: no damage, no impulse, no stagger and no signals except damage_rejected.
NEUTRAL: damageable by default (neutral_damageable, TEST). The Bible does not define it, so it is a decision item for the owner.

class_name AttackTokenPool extends RefCounted
  signal token_granted(attacker_id: StringName)
  signal token_denied(attacker_id: StringName)
  signal token_released(attacker_id: StringName, reason: StringName)  # RELEASED|FREED|DEAD|EXPIRED|REVOKED|CLEARED
  func setup(max_active: int = -1, ttl_s: float = -1.0) -> void       # -1 = tuning
  func request_token(attacker: Object) -> bool       # idempotent for a current holder
  func release_token(attacker: Object, reason: StringName = &"RELEASED") -> bool
  func has_token(attacker: Object) -> bool
  func tick(delta: float) -> int                     # prunes freed, dead and expired holders; returns count
  func set_max_active(n: int) -> void                # clamps to >= 1; revokes the newest holders if lowered
  func get_active_count() -> int
  func get_active_attackers() -> Array[Object]
  func get_max_active() -> int
  func clear() -> void
Holder identity is the instance id. Dead means its child CombatTarget reports not alive.
Grants are first-come. There is no queue, so denied attackers retry.

class_name EncounterController extends Node
  signal encounter_started(spawned_count: int)
  signal target_defeated(entity_id: StringName, remaining: int)
  signal ended(outcome: StringName)                  # &"WON" | &"RETREAT" | &"ABORT"
  func configure(spawn_factory: Callable, filter: SafetyTargetFilter, pool: AttackTokenPool) -> void
        # factory(index: int, marker: Marker3D) -> Node3D with SafetyTag and CombatTarget; no enemy types known here
  func attach(gate: Object, transition: Object) -> void   # duck-typed to the 002B Stage B classes
  func begin(arena_root: Node3D) -> bool             # finds SpawnPoint_01..03 by name; false if running or a marker is missing
  func request_attack_token(attacker: Node) -> bool  # rejects protected and untagged, otherwise pool.request_token
  func release_attack_token(attacker: Node) -> void
  func request_retreat() -> bool
  func abort(reason: StringName = &"ABORT") -> bool
  func is_running() -> bool
  func get_hostile_remaining() -> int
  func get_outcome() -> StringName                   # &"" while running
Completion: WON when every HOSTILE spawn is defeated. Protected spawns never count and never hold a token.
End sequence, single-shot guard:
Free the spawned nodes.
pool.clear().
Emit ended(outcome).
Call transition.return_to_run(outcome).
Call gate.notify_returned(outcome).
The order of steps 4 and 5, and the method names, must be verified against the merged Stage B code.
No locomotion AI exists here. The controller only spawns, counts and ends.
2.3 Prayer

class_name PrayerSchedule extends Resource
  enum PeriodId {FAJR, ZUHR, ASR, MAGHRIB, ISHA}
  enum UnitKind {FARZ, SUNNAH, WITR}
  enum PurificationMode {WUDU, TAYAMMUM}
  enum PeriodStatus {UPCOMING, ACTIVE, COMPLETED, MISSED}
  @export var schema_version: int = 1
  @export var periods: Array[Dictionary]             # {id, units:[{kind, rakahs}]} in authored order
  @export var posture_clip_roles: Array[StringName]  # owner-authored, ships empty
  func total_rakahs(id: int) -> int
  func total_daily_rakahs() -> int
  func units_of(id: int) -> Array
  func validate() -> PackedStringArray               # [] = valid
  static func from_json(path: String) -> PrayerSchedule   # null on failure

class_name PrayerContext extends RefCounted
  var has_water: bool; in_safe_pocket: bool
  var alerted_enemy_distance_m: float = INF          # supplied by the caller; no AI coupling
  var safe_radius_m: float = -1.0                    # -1 = tuning prayer.safe_pocket_radius_m

class_name PrayerScheduleService extends Node
  enum Refusal {PERIOD_NOT_ACTIVE, ALREADY_COMPLETED, NOT_IN_SAFE_POCKET, ALERTED_ENEMY_IN_RANGE, IN_PROGRESS}
  signal period_activated(period_id: int)
  signal prayer_started(period_id: int, purification: int)
  signal prayer_completed(period_id: int)
  signal prayer_cancelled(period_id: int)
  signal prayer_refused(period_id: int, reasons: PackedStringArray)
  signal period_missed(period_id: int)
  signal day_advanced(day_index: int)
  signal save_point_requested(period_id: int)
  func setup(schedule: PrayerSchedule) -> bool
  func resolve_purification(has_water: bool) -> int
  func evaluate_prayer(ctx: PrayerContext) -> PackedStringArray   # pure; [] = allowed
  func activate_period(id: int) -> bool              # an unfinished ACTIVE period becomes MISSED; false while praying
  func begin_prayer(ctx: PrayerContext) -> bool      # refusal changes no state and emits only prayer_refused
  func complete_prayer() -> bool
  func cancel_prayer() -> bool                       # returns to ACTIVE with no penalty
  func advance_day() -> void
  func get_status(id: int) -> int
  func get_active_period() -> int                    # -1 = none
  func get_day_index() -> int
  func get_missed_count() -> int                     # cosmetic: unlit rings today
  func to_save_dict() -> Dictionary
  func from_save_dict(d: Dictionary) -> bool         # atomic
Rules:
One prayer per period.
The service has no _process or _physics_process method, so there is no countdown.
It never touches combat state.
Tayammum is used when has_water is false, and water scarcity never refuses a prayer.
A missed period is only a status.
Save dict (strict key set, deterministic order): {schema_version:1, day_index:int, active_period:"FAJR"|"", periods:[{id, status, purification:"WUDU"|"TAYAMMUM"|""} × 5 in enum order]}.
from_save_dict: returns false and leaves state untouched on any of these: an unknown schema, an unknown or missing key, a bad enum string, a wrong period set. Unknown extra keys are rejected, so no buff or penalty field can be smuggled in.
3. tuning.json additions

Append-only (0 deletions). Every entry has value, unit, source, status: "TEST", plus min and max for numerics. Bool and string entries omit min and max.

Key	Value	Range
prayer.safe_pocket_radius_m	30.0	5–100
combat_foundation.max_active_attackers	2	1–6
combat_foundation.token_ttl_s	6.0	0.5–30
combat_foundation.untagged_policy	“PROTECT”	string
combat_foundation.neutral_damageable	true	bool
combat_foundation.aim_assist_includes_neutral	false	bool
combat_foundation.protect_margin_m	0.35	0.05–1.0
combat_foundation.reticle_hold_s	0.20	0–1
combat_foundation.max_packet_amount	1000	1–100000
combat_foundation.fear.rattled_distance_m	15	5–50
combat_foundation.fear.gunfire_radius_m	20	5–60
combat_foundation.fear.explosion_radius_m	25	5–80
combat_foundation.fear.bolt_after_s	8.0	2–30
combat_foundation.fear.recover_after_s	5.0	1–30
combat_foundation.fear.extra_notify_m	6.0	0–20
combat_foundation.encounter.max_spawn	3	1–3
combat_foundation.test_hostile_hp / test_cameo_hp	100 / 100	1–1000
combat_foundation.test_ray_max_m	60	10–200
combat_foundation.test_aoe_radius_m	6.0	1–20
combat_foundation.test_melee_range_m / test_melee_arc_deg	2.0 / 90	0.5–5 / 20–180

The test_* keys are fixtures only. They are not weapon stats, and G13 stays open.

4. Test scene and suites

combat_foundation_test.tscn budgets:

At most 12 MeshInstance3D, all Box, Capsule, Cylinder, Plane or Sphere, with no textures.
0 Light3D with shadow_enabled.
Every collider dimension is at least 0.5 m.
Exactly 1 PROTECTED_CAMEO primitive (box 0.6×1.2×0.6 at (0, 0.6, 0)) and 2 HOSTILE dummies (boxes 0.6×1.8×0.6): A at (0, 0.9, −6), directly behind the cameo, and B at (4, 0.9, 0).
Markers SpawnPoint_01..03 and ReturnMarker.

Test-built fixtures (ally, neutral, untagged, extra dummies) are runtime-only. The shooter origin is (0, 1.2, 10) aiming along −Z. The tests run under -s, with a Godot 4.3 headless clean unzip.

S5: safety and fear (test_safety_and_prayer.gd)

S5.1 Classification:
Cameo, ally, neutral and hostile classify to their own factions.
An untagged box and a freed instance return UNTAGGED and are protected under the default policy.
The tag resolves from a collider child through find_for.
S5.2 Ray (vector 1):
A ray at the cameo centre gives fire_allowed=false, reticle_lowered=true and reason PROTECTED_HIT.
A ray at B gives fire allowed, with the reticle not lowered.
A ray 0.2 m outside the cameo surface is suppressed (PROTECTED_MARGIN), and one 0.5 m outside is allowed.
A hostile placed nearer than the cameo on the line leaves fire allowed.
S5.3 Reticle hold:
After a protected verdict, tick_reticle stays false for reticle_hold_s (12 ticks ±1 at 60 Hz) and then clears.
A ±0.05 m jitter at the margin boundary over 120 ticks toggles fire at most 2 times.
S5.4 Aim assist (vector 2):
Candidates [A, B, cameo, ally, neutral, untagged] return [A, B].
With aim_assist_includes_neutral=true the neutral is added.
A is excluded with the cameo directly between it and the origin, and included with the cameo 1 m aside.
S5.5 Ballistic (vector 3):
A hit on the cameo gives PROTECTED.
A hit on A with the cameo on the path gives PROTECTED_IN_PATH.
A clear path gives OK, and an untagged target gives UNTAGGED.
Stats counters rise per vector.
S5.6 AoE (vector 4):
Blast at (0, 0.9, −3), radius 6: damageable is exactly {A, B}.
protected_excluded contains the cameo and the ally.
With notify_fear, the cameo’s fear escalates and its HP is unchanged.
S5.7 Melee (vector 5):
Origin near the cameo, facing it, range 2.0, arc 90: targets excludes the cameo and protected_in_arc contains it.
A hostile inside the arc is included.
A hostile outside the arc, or a cameo outside range, appears in neither list.
S5.8 Zero damage end to end:
For each of the 5 vectors, a packet of amount 999 with impulse and stagger 1.0 is applied to the cameo and to the ally.
Each returns rejected=true, applied=0, reason PROTECTED. HP equals max, with no damaged, no stagger_requested and no impulse.
A hostile receives the damage as a positive control, with damaged emitted once.
apply_damage(packet, null) returns NO_FILTER.
A protected target with an invalid packet returns PROTECTED.
S5.9 Fire suppression: a simulated weapon aimed at the cameo for 120 ticks fires 0 shots. Aimed at B, it fires on every cooldown.
S5.10 Fear ladder:
Threat at 14.9 m gives CALM→RATTLED. After 5.0 s of calm it returns to CALM.
Threat then a grab attempt gives CALM→RATTLED→PANICKING, with no skipped emission.
PANICKING held for 8.0 s becomes BOLTS, and it persists through 30 s of calm until notify_rescued() gives RATTLED, which then decays to CALM.
An explosion at 24.9 m while CALM walks the ladder to PANICKING, while 25.1 m has no effect.
Gunfire at 19.9 m gives RATTLED.
A tag with fear_enabled=false never changes state.
HP stays at max throughout.
S5.11 Determinism: running the whole vector table twice gives identical verdict transcripts.
S5.12 Cleanup: after freeing the scene, orphan nodes equal baseline and the safety_tag group is empty.

S6: prayer (test_safety_and_prayer.gd)

S6.1 Schedule data:
validate() is empty.
Period order is FAJR, ZUHR, ASR, MAGHRIB, ISHA.
Totals are 4, 10, 4, 5, 9, and the daily total is 32.
ZUHR, ASR, MAGHRIB and ISHA match the exact unit sequences in section 1. FAJR asserts the kind multiset (2 FARZ, 2 SUNNAH) only. Its performance order is owner and recording-defined.
Authored order is preserved exactly.
S6.2 Negative schedules: a missing period, duplicate id, zero rak’ahs, unknown kind and wrong total each give a distinct validate issue and a false setup.
S6.3 Purification: resolve_purification(true) is WUDU and (false) is TAYAMMUM. Praying without water begins and completes, and the purification used is stored.
S6.4 Safe pocket:
An alerted enemy at 29.99 m gives ALERTED_ENEMY_IN_RANGE, and 30.01 m or INF is allowed.
in_safe_pocket=false gives NOT_IN_SAFE_POCKET, and both conditions list both reasons.
A refusal leaves to_save_dict() deep-equal to before, and emits only prayer_refused.
A refusal causes no lockout: the next attempt can succeed.
S6.5 Lifecycle:
Beginning in an UPCOMING period gives PERIOD_NOT_ACTIVE.
Activate, begin and complete gives COMPLETED and exactly one save_point_requested.
A second begin in that period gives ALREADY_COMPLETED.
Activating the next period with the previous unfinished makes it MISSED and emits period_missed.
activate_period returns false while praying, and cancel_prayer returns to ACTIVE.
S6.6 Zero buffs and punishment (P1, P2):
The service’s signal list, property list and save-dict keys contain none of: buff, damage, heal, health, stamina, ammo, speed, timer, deadline, countdown, penalty, punish.
has_method("_process") and has_method("_physics_process") are both false.
A sentinel CombatTarget’s HP and the pool’s max stay unchanged after a day of 5 completions and after a day of 5 misses.
S6.7 Day cycle: over 3 simulated days with mixed outcomes, advance_day resets statuses to UPCOMING and increments the day index. get_missed_count matches, with no cumulative penalty.
S6.8 Save and load roundtrip:
The state holds a WUDU completion, a TAYAMMUM completion, a MISSED period, the ACTIVE period and an UPCOMING one.
to_save_dict stringified with sorted keys, parsed, loaded into a fresh service and saved again gives a byte-identical string. MISSED is preserved.
These all return false with state unchanged: schema 2, an unknown period id, a missing key, a bad enum string, an extra key and truncated JSON.
S6.9 Posture clip roles: the shipped list is empty. A 3-role fixture round-trips verbatim, in order.

S7: combat foundation (test_combat_foundation.gd)

S7.1 DamagePacket: NaN, INF, negative amount and negative stagger are invalid. duplicate() preserves every field.
S7.2 CombatTarget:
Hostile HP 100 with 30 damage gives HP 70, damaged once, and stagger_requested once iff stagger_s > 0.
A lethal hit gives killed=true and died exactly once.
Further damage returns DEAD.
An untagged target returns UNTAGGED. NEUTRAL follows neutral_damageable.
S7.3 Token cap:
3 attackers requesting every tick for 600 ticks: active ≤ 2 on every tick.
Re-request does not double-count.
A release lets the next requester in.
With release after 1.0 s over 12 s, all 3 attackers are granted at least once.
S7.4 Auto-prune:
queue_free on a holder is pruned within 1 tick with exactly one token_released(FREED), and the slot is reusable in the same tick.
A dead target gives DEAD.
TTL expiry at 6.0 s ±1 tick gives EXPIRED.
set_max_active(1) revokes the newest holder and leaves active ≤ 1.
set_max_active(0) clamps to 1.
S7.5 Lifecycle, WON:
The factory spawns 3 hostile dummies at SpawnPoint_01..03 within 1 mm of the markers.
begin returns true, and a second begin while running returns false.
encounter_started(3) is emitted.
Defeating them in turn emits target_defeated with remaining 2, 1, 0.
After the last, ended(WON) fires exactly once and the spawned nodes are freed within 2 frames.
S7.6 RETREAT: a mid-fight retreat emits ended(RETREAT) once. All spawns are freed, tokens are released with CLEARED, and the defeat count is kept.
S7.7 ABORT and single-shot: abort at tick 5 emits ended(ABORT) once, with the same cleanup. A later abort, retreat or defeat does nothing.
S7.8 Gate integration (real 002B classes):
With the real fight_test_arena.tscn, read-only, the SpawnPoint_01..03 markers exist.
For each outcome, transition.return_to_run(outcome) then gate.notify_returned(outcome) are each called exactly once, in that order.
Afterwards the gate follows the 002B S4.2 lifecycle: COOLDOWN, then a new trigger is allowed.
S7.9 Protected in the arena:
A cameo spawned in the arena is never granted a token over 600 ticks.
It is not counted for completion.
Its HP stays max.
S7.10 Cycles: 20 seeded begin/end cycles with random outcomes end with node count equal to baseline, 0 orphans and static memory growth ≤ 1 MB.
S7.11 Scene budget: the scene meets the budgets above, with exactly one cameo and two HOSTILE dummies.
S7.12 Boot: combat_foundation_test.tscn boots to exit 0 under ANGLE GL Compatibility.

Guards (all micro-batches)

G1: git diff <base>..HEAD --name-only shows only the manifest paths. The SHA-256 values of every frozen file match the base.
G2: the tuning.json diff has 0 deletions, and every new entry has full provenance with values inside range.
G3: the 247 existing tests plus the new suites pass in CI. Both tuning_schema_test.gd and the two new suites run.
G4: no bare Tuning. identifier in the new files.
G5: grep, case-insensitive, with zero hits in the new files for: blood, gore, dismember, rifle, pistol, shotgun, zombie, likeness. The tokens takbir, ruku, sajd, qiyam, salam and qunoot also get zero hits in prayer code, because that wording belongs to the owner’s PRAYER_SPEC.
G6: no binary assets in the new paths.
5. Micro-batches (each ends green plus a DeepSeek diff audit)
C1: tuning keys and schema test, safety_types, tag with fear ladder, filter classification and the ray vector, scene skeleton. Tests S5.1–S5.3, S5.10–S5.12.
C2: vectors 2–5, DamagePacket, DamageResult, CombatTarget. Tests S5.4–S5.9, S5.11, S7.1–S7.2.
C3: PrayerSchedule, JSON, context and service. Tests S6 in full.
C4: token pool, encounter controller, gate hooks, scene budget and boot, CI list. Tests S7.3–S7.12. Then tag milestone-03-foundation-<sha>.
6. Audit flags for DeepSeek
NEUTRAL semantics: NEUTRAL is undefined in the Bible, so it is a TEST default (damageable, excluded from aim assist) pending the owner.
Merged Stage B API: the ArenaTransition and FightGate method names and call order are from my 002B spec, not the merged code. Verify them before C4.
Fajr order: the schedule stores the owner’s authored order, and the test pins only the kind multiset for FAJR.
Counts location: the rak’ah counts live in a content JSON, not in tuning. Move them if the audit prefers.
Prayer context: the nearest alerted-enemy distance is supplied by the caller, so the service has no enemy AI dependency.












Claude is AI and can make mistakes.
Sonnet 5.5
 Extra
Claude finished the response