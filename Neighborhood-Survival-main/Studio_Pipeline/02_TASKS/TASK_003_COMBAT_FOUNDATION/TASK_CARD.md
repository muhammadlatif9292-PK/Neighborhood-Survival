# TASK CARD: TASK_003 — Core Combat Foundation, Cameo Safety Filter & Prayer Schedule Data Contract

- **Branch**: `task/003-combat-foundation` (branched cleanly from Stage B `12e6562` / tag `milestone-02-002b-stageB-12e6562`)
- **Authorization**: ChatGPT Work Order 1 (`RESPONSE_05_CHATGPT_STAGE_B_EVAL.md`)
- **Specification**: Claude v1 (`RESPONSE_01_CLAUDE_SPEC.md`) -> DeepSeek Audit (`RESPONSE_02_DEEPSEEK_AUDIT.md`, pending)
- **Frozen Constraints**:
  - ZERO modifications to frozen `TASK_002A` / `TASK_002B` core files (`player.gd`, `touch_input.gd`, `camera_rig.gd`, `gameplay_router.gd`, `main.gd`, `debug_overlay.gd`, `project.godot`, `fight_gate.gd`, `arena_transition.gd`, `vault_*`, `chunk_*`).
  - ZERO invented `[OPEN]` Bible rules (`G13`, `S10–S14`, `P8`, `A4`, `K1`, title) and ZERO `blood`, `gore`, `dismember`, `rifle`, `pistol`, `shotgun`, `zombie`, `likeness`, or liturgical terms (`takbir/ruku/sajd/qiyam/salam/qunoot`) in code.
- **Micro-Batches (`Gemini Pro Neon High` -> `Antigravity` -> `DeepSeek` Audit)**:
  - `C1`: Append-only `tuning.json` (`prayer.*`, `combat_foundation.*`), `tuning_schema_test.gd` extensions, `safety_types.gd`, `safety_entity_tag.gd` (adjacent fear ladder), `safety_target_filter.gd` (classification + ray vector + reticle hold), primitive `combat_foundation_test.tscn` (`<= 12` meshes).
  - `C2`: `SafetyTargetFilter` vectors 2–5 (`aim_assist`, `ballistic`, `aoe`, `melee`), `DamagePacket`, `DamageResult`, `CombatTarget`, `test_safety_and_prayer.gd` (`S5`, `S7.1–S7.2`).
  - `C3`: `prayer_schedule.json` (`OWNER_CONFIRMED` 32 rak'ahs), `PrayerSchedule`, `PrayerContext`, `PrayerScheduleService` (`0` buffs/penalties/countdowns, atomic save/load), `test_safety_and_prayer.gd` (`S6`).
  - `C4`: `AttackTokenPool` (`<= 2` active cap), `EncounterController` (`SpawnPoint_01..03`, safe Stage B `ArenaTransition`/`FightGate` hooks), `test_combat_foundation.gd` (`S7.3–S7.12`), ANGLE boot, full guard + DeepSeek audit + CI APK.
