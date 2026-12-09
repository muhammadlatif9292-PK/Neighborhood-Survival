# TASK_003 Audited Specification: Core Combat Foundation, Cameo Safety Filter & Prayer Schedule Contract

- **Branch:** `task/003-combat-foundation` (branched cleanly from Stage B `12e6562` / tag `milestone-02-002b-stageB-12e6562`)
- **Authorization:** ChatGPT Work Order 1 (`RESPONSE_05_CHATGPT_STAGE_B_EVAL.md`)
- **Base Spec:** Claude v1 (`RESPONSE_01_CLAUDE_SPEC.md`) reconciled against DeepSeek Audit (`RESPONSE_02_DEEPSEEK_AUDIT.md`, fixing `B1–B4` and `F1–F2`)

---

## 0. Hard Locks & Constraints (Enforced Every Micro-Batch)
1. **Frozen `002A` / `002B` Files Untouched (`Guard G1`):** ZERO modifications to `player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `main.gd`, `debug_overlay.gd`, `project.godot`, `fight_gate.gd`, `arena_transition.gd`, `vault_*`, `chunk_*`, or `chunk_*.tscn` / `fight_test_arena.tscn`. Zero new autoloads.
2. **Open Bible Preservation (`Guard G5`):** `G13`, `S10–S14`, `P8`, `A4`, `K1` & game title remain `[OPEN]`. Zero weapon stats/rosters, zero `blood/gore/dismember/rifle/pistol/shotgun/zombie/likeness`, and zero liturgical tokens (`takbir/ruku/sajd/qiyam/salam/qunoot`) in any code or asset. `max_packet_amount = 1000` (`[TEST]`) is strictly a numeric sanity ceiling, not a weapon stat.
3. **No Bare `Tuning.` Identifier (`Guard G4`):** Every new script resolves `/root/Tuning` safely via `Engine.get_main_loop().root.get_node_or_null("Tuning")` with identical in-code `[TEST]` fallbacks so headless `-s` scripts never hit autoload compile errors.
4. **Primitives Only (`Guard G6` & Budget):** Zero binary media inside `Game/`. Test scene `combat_foundation_test.tscn` uses `<= 12` primitive `MeshInstance3D` nodes, `0` shadow-enabled lights, and colliders `>= 0.5 m` in every dimension.

---

## 1. Exact File Manifest (**B1 Reconciled: `15` New Files + `3` Existing Updates**)
1. `Game/scripts/combat/safety_types.gd` (NEW) — `SafetyTypes` shared enums/constants (avoids tag/filter cyclic deps)
2. `Game/scripts/combat/safety_entity_tag.gd` (NEW) — `SafetyEntityTag` (`"SafetyTag"` child, group `&"safety_tag"`, adjacent fear ladder)
3. `Game/scripts/combat/safety_target_filter.gd` (NEW) — `SafetyTargetFilter` (fail-closed 5-vector filter + reticle hold + stats)
4. `Game/resources/damage_packet.gd` (NEW) — `DamagePacket` (`Resource`)
5. `Game/scripts/combat/damage_result.gd` (NEW) — `DamageResult` (`RefCounted`)
6. `Game/scripts/combat/combat_target.gd` (NEW) — `CombatTarget` (`Node`)
7. `Game/scripts/combat/attack_token_pool.gd` (NEW) — `AttackTokenPool` (`RefCounted`)
8. `Game/scripts/combat/encounter_controller.gd` (NEW) — `EncounterController` (`Node`)
9. `Game/resources/prayer_schedule.gd` (NEW) — `PrayerSchedule` (`Resource` + strict `from_json` schema validation)
10. `Game/scripts/systems/prayer_context.gd` (NEW) — `PrayerContext` (`RefCounted`)
11. `Game/scripts/systems/prayer_schedule_service.gd` (NEW) — `PrayerScheduleService` (`Node`, atomic save/load, zero buffs/penalties/timers)
12. `Game/configuration/prayer_schedule.json` (NEW) — `OWNER_CONFIRMED` content catalog (`FAJR 4`, `ZUHR 10`, `ASR 4`, `MAGHRIB 5`, `ISHA 9` = `32`; `posture_clip_roles: []`)
13. `Game/scenes/combat_foundation_test.tscn` (NEW) — `<= 12` primitive meshes, `0` shadow lights, `>= 0.5m` colliders (`1` cameo + `2` hostile dummies + markers)
14. `Game/tests/test_safety_and_prayer.gd` (NEW) — Suites `S5` (`S5.1–S5.13`) & `S6` (`S6.1–S6.10`)
15. `Game/tests/test_combat_foundation.gd` (NEW) — Suite `S7` (`S7.1–S7.12` + `F1`/`F2`/`B2` tests)
- **Modified Existing Files (3):** `Game/configuration/tuning.json` (append-only `prayer.*` & `combat_foundation.*`), `Game/tests/tuning_schema_test.gd` (required key assertions), CI workflow / verification runner list.

---

## 2. Explicit Audit Resolutions (`B1–B4` + `F1–F2`)

### B2 — `EncounterController <-> ArenaTransition / FightGate` Idempotency Rule
- `EncounterController._end_encounter(outcome: StringName)` is guarded by a single-shot boolean `_ended_once`. Subsequent calls (`won`, `retreat`, `abort`) return `false` immediately without mutating state, freeing, or signaling.
- Cleanup sequence inside `_end_encounter(outcome)`:
  1. Free spawned arena entities cleanly (`remove_child` + `queue_free()`).
  2. Call `_pool.clear()`.
  3. Emit `ended(outcome)`.
  4. **Stage B Idempotency Rule:** Merged `ArenaTransition.return_to_run(outcome)` ALREADY calls `_fight_gate.notify_returned(outcome)` internally when `_fight_gate != null`. Therefore:
     - When `_transition != null`, `EncounterController` calls `_transition.return_to_run(outcome)` ONCE and MUST NOT call `_gate.notify_returned(outcome)` (no double cooldown reset).
     - Only when `_transition == null` (isolated controller test) AND `_gate != null`, `EncounterController` calls `_gate.notify_returned(outcome)` once.
  - Added Test **`S7.8b`**: Calling `_end_encounter` twice / triggering retreat after abort results in `notify_returned` called **exactly once** (counter verified) without double-resetting cooldown.

### B3 — Fail-Closed `NEUTRAL` Handling in `SafetyTargetFilter` & `CombatTarget`
- Both `SafetyTargetFilter` AND `CombatTarget` honor `combat_foundation.neutral_damageable` (default **`false`**, with `tuning.json` & test fixture explicitly overriding to `[TEST]` value `false` under production check or `true` when explicitly configured for neutral-test checks — wait: let `combat_foundation.neutral_damageable` in `tuning.json` ship **`false`** (`default safe/fail-closed` with source `TASK_003`!), and tests override cleanly to test BOTH `false` -> protected/rejected and `true` -> allowed!).
  - Specifically, under default `combat_foundation.neutral_damageable = false`: `UNTAGGED`, `PROTECTED_CAMEO`, `PROTECTED_ALLY`, AND `NEUTRAL` are ALL treated as protected (`is_protected(target) == true`, ray `fire_allowed = false`, excluded from AimAssist/Ballistic/AoE/Melee, and `CombatTarget.apply_damage` returns `rejected = true, reason = &"PROTECTED"`).
  - Under explicit override `set_neutral_damageable(true)` (`[TEST]`): `NEUTRAL` becomes damageable (still excluded from AimAssist unless `aim_assist_includes_neutral == true`).
- Added Test **`S5.13`**: Assert `NEUTRAL` is rejected across `SafetyTargetFilter` & `CombatTarget` by default (`neutral_damageable = false`), and permitted when `neutral_damageable = true`.

### B4 — `PrayerSchedule` Data Ownership & Content-Layer Separation
- Chosen Architecture: **Option (b)** — `Game/configuration/prayer_schedule.json` is an **Owner-confirmed static content catalog** (NOT numeric tuning parameters), loaded directly by `PrayerSchedule.from_json("res://configuration/prayer_schedule.json")` via `FileAccess` & `JSON`. `configuration/tuning.json` remains the sole Tuning database (e.g., `prayer.safe_pocket_radius_m`).
- Content vs Forbidden Token Clarification: Period names (`FAJR`, `ZUHR`, `ASR`, `MAGHRIB`, `ISHA`), unit kinds (`FARZ`, `SUNNAH`, `WITR`), and `WUDU`/`TAYAMMUM` are **Owner-confirmed Bible structural enums (`GAME_BIBLE` P4 / PRAYER-1)** cleanly living in `PrayerSchedule` & `prayer_schedule.json`. Specific liturgy/recitation terms (`takbir`, `ruku`, `sajd`, `qiyam`, `salam`, `qunoot`) remain strictly prohibited until `PRAYER_SPEC`.
- Added Test **`S6.10`**: Validates `res://configuration/prayer_schedule.json` schema (`schema_version == 1`, `status == "OWNER_CONFIRMED"`, exact keys, exact totals `[4, 10, 4, 5, 9] = 32`, `posture_clip_roles == []`), rejecting malformed/extra-key/missing-key content files.

### F1 — `CombatTarget` `NO_FILTER` Fail-Closed Guarantee
- `CombatTarget.apply_damage(packet, filter)` enforces:
  - If `filter == null`: ALWAYS return `rejected = true, applied = 0.0, killed = false, reason = &"NO_FILTER"` with ZERO HP change, ZERO impulse/stagger, regardless of faction (including `HOSTILE`). Safety filter is mandatory, never bypassed.
  - Otherwise check filter/tag protection (`PROTECTED` / `UNTAGGED`) -> `INVALID_PACKET` -> `DEAD` -> apply.
- Added Test **`S7.2b`**: `apply_damage(packet, null)` returns `NO_FILTER` on both protected and hostile targets with HP unchanged.

### F2 — `AttackTokenPool` TTL Refresh (`refresh_token`)
- `AttackTokenPool` provides `func refresh_token(attacker: Object) -> bool` alongside `request_token` / `release_token` / `tick(delta)`:
  - Resets elapsed hold duration for an active holder to `0.0` (used while an attack swing/burst is actively executing) so active attacks (`e.g., 8.0 s` simulated continuous attack) are NEVER revoked mid-attack at `ttl_s = 6.0`, while stalled/idle holders expire cleanly at `6.0 s`.
- Added Test **`S7.4b`**: Holder refreshed periodically survives past `8.0 s` (`> 6.0 s`), whereas unrefreshed holder expires with `token_released(id, &"EXPIRED")` at `6.0 s`.

---

## 3. Append-Only `tuning.json` Keys (Schema v2, Full Provenance, `status: "TEST"`)
- `prayer.safe_pocket_radius_m`: `30.0` (`[5.0, 100.0]`, `"m"`)
- `combat_foundation.max_active_attackers`: `2` (`[1, 6]`, `"count"`)
- `combat_foundation.token_ttl_s`: `6.0` (`[0.5, 30.0]`, `"s"`)
- `combat_foundation.untagged_policy`: `"PROTECT"` (`string`)
- `combat_foundation.neutral_damageable`: `false` (`bool`)
- `combat_foundation.aim_assist_includes_neutral`: `false` (`bool`)
- `combat_foundation.protect_margin_m`: `0.35` (`[0.05, 1.0]`, `"m"`)
- `combat_foundation.reticle_hold_s`: `0.20` (`[0.0, 1.0]`, `"s"`)
- `combat_foundation.max_packet_amount`: `1000.0` (`[1.0, 100000.0]`, `"hp"`)
- `combat_foundation.fear.rattled_distance_m`: `15.0` (`[5.0, 50.0]`, `"m"`)
- `combat_foundation.fear.gunfire_radius_m`: `20.0` (`[5.0, 60.0]`, `"m"`)
- `combat_foundation.fear.explosion_radius_m`: `25.0` (`[5.0, 80.0]`, `"m"`)
- `combat_foundation.fear.bolt_after_s`: `8.0` (`[2.0, 30.0]`, `"s"`)
- `combat_foundation.fear.recover_after_s`: `5.0` (`[1.0, 30.0]`, `"s"`)
- `combat_foundation.fear.extra_notify_m`: `6.0` (`[0.0, 20.0]`, `"m"`)
- `combat_foundation.encounter.max_spawn`: `3` (`[1, 3]`, `"count"`)
- `combat_foundation.test_hostile_hp`: `100.0` (`[1.0, 1000.0]`, `"hp"`)
- `combat_foundation.test_cameo_hp`: `100.0` (`[1.0, 1000.0]`, `"hp"`)
- `combat_foundation.test_ray_max_m`: `60.0` (`[10.0, 200.0]`, `"m"`)
- `combat_foundation.test_aoe_radius_m`: `6.0` (`[1.0, 20.0]`, `"m"`)
- `combat_foundation.test_melee_range_m`: `2.0` (`[0.5, 5.0]`, `"m"`)
- `combat_foundation.test_melee_arc_deg`: `90.0` (`[20.0, 180.0]`, `"deg"`)

---

## 4. Micro-Batch Execution Order (`C1–C4`)
- **Batch C1**: Append `22` `tuning.json` keys + extend `tuning_schema_test.gd` + create `safety_types.gd`, `safety_entity_tag.gd`, `safety_target_filter.gd` (classification + ray vector + reticle hold + fear ladder) + primitive `combat_foundation_test.tscn` (`<= 12` meshes) + `test_safety_and_prayer.gd` (`S5.1–S5.3, S5.10–S5.13` safety-side checks).
- **Batch C2**: Extend `safety_target_filter.gd` with vectors 2–5 (`filter_aim_candidates`, `can_register_hit`, `filter_aoe_targets`, `filter_melee_targets`, `stats`), create `damage_packet.gd`, `damage_result.gd`, `combat_target.gd`, extend `test_safety_and_prayer.gd` (`S5.4–S5.9, S5.11, S5.13`) and start `test_combat_foundation.gd` (`S7.1–S7.2b`).
- **Batch C3**: Create `prayer_schedule.json`, `prayer_schedule.gd`, `prayer_context.gd`, `prayer_schedule_service.gd`, append `S6.1–S6.10` to `test_safety_and_prayer.gd`.
- **Batch C4**: Create `attack_token_pool.gd` (`refresh_token`, TTL/prune), `encounter_controller.gd` (`B2` idempotent Stage B hooks), complete `test_combat_foundation.gd` (`S7.3–S7.12` + `S7.4b` + `S7.8b`), ANGLE boot check on `combat_foundation_test.tscn`, full `G1–G6` + `Guard 1..9` verification, DeepSeek final audit, and `milestone-03-foundation-<sha>`.
