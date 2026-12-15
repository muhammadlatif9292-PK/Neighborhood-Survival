# DeepSeek Fresh Thread Pre-Spec Audit (`pageId: 34`, `a1a55b20-22c1-4546-9e41-d394359d85df`)

**Verdict:** `BLOCKED_TASK_004_SPEC` pending 3 exact spec fixes (all prior blockers `B-1..B-7`, `A3..A7`, reticle polarity, golden FSM math, HP init, freed-object guards, enum reuse resolved).

1. **STOP-02 scope contradiction:** Explicitly scope STOP-02 forbidden-token scan to new/modified `TASK_004` files only (`task/004-greybox-combat-loop` diff vs `milestone-03-foundation-8eda6be`), grandfathering frozen `002A/002B/TASK_003` baseline (`fight_gate.gd`, etc.). Keep adapter whitelist (`fight_eligibility_adapter.gd`).
2. **`_cleanup_once` notify boolean condition:** Change guard to:
   `if transition == null or not did_ret or transition.get('_fight_gate') != gate: gate.notify_returned(&'ABORT')`
   and add `S8.5/S8.6` tests for same-gate `return_to_run == false`, different-gate `return_to_run == true`, and double cleanup (`notify_count == 1`).
3. **`FightEligibilityAdapter.build` complete field mapping:** Explicitly specify ALL fields populated on `FightEligibility` (`FightEligibility.make(open, 1 if open else 0, pursuit_gap_m, arena_available, is_vaulting, is_staggered, mode_name)`) while keeping `has_weapon`/`ammo` isolated, plus `S8.1` `eligibility_open = false / true` tests.

Non-blocking notes: guard `Engine.get_main_loop() as SceneTree` before accessing `.root`; build typed `Array[RID]` for ray `exclude`.
