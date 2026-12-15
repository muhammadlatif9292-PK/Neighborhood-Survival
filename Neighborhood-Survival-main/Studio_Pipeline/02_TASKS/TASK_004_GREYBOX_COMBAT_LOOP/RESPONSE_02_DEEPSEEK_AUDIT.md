Audit Verdict: BLOCKED (spec not implementation-ready as written)

The four Antigravity corrections are real and must be folded in, but they do not fully resolve the spec. I found additional contract/race/safety gaps that would likely produce D1–D3 failures or unsafe RAY behavior. No STOP-01..STOP-10 intent violation, but several hard API assumptions and one deterministic-math contradiction must be fixed before D1.

A. Antigravity corrections — required addendum (non-negotiable)
ID\tRequired spec change
A3\tReplace all arena_entered → entered_arena; get_arena_root() → get_active_arena(). Connect entered_arena before transition.enter(...).
A4\tRouter failure/cleanup path must mirror merged EncounterController: single _cleanup_once/_ended_once guard; call transition.return_to_run(outcome) only; call gate.notify_returned(outcome) directly only when transition == null or transition.get('_fight_gate') != gate. S8.6 spy ArenaTransition must internally call gate.notify_returned like the real one. Verify return_to_run exact signature (now_s optional?).
A5\tattack_token_pool.gd gets 0 edits; remove any implied edit. DummyThreatAgent uses existing refresh_token.
A7\tUse actual result fields: MeleeResult.blocked_entity_ids + suppressed; AoeResult.blocked_entity_ids + protected_nearby. Replace protected_in_arc / protected_excluded.
B. Additional blocking issues

B-1. Unverified frozen/TASK_003 API calls (hard blocker).
The spec calls APIs that are not proven to exist in 8eda6be:

player.apply_stagger(stagger_s, impulse) — player.gd is frozen and TASK_003 did not add this.

CombatTarget.stagger_requested and CombatTarget.died — TASK_003 spec only described CombatTarget.apply_damage; no stagger signal was specified.

EncounterController.begin(arena_root) spawning 2 hostile + 1 cameo, is_running(), and a public end/abort path — encounter_controller.gd is not in allowed edits.

ArenaTransition.enter({}) exact signature.

SafetyTargetFilter reticle “fire state” getter used by RAY.

Required: Add exact member signatures to the spec addendum. If any is absent, either (a) add an allowed additive edit and update the manifest/frozen list, or (b) move the behavior into a new adapter (e.g., combat_stagger_adapter.gd) using only verified existing APIs. Do not call unverified methods on frozen files.

B-2. RAY must exclude the Player itself.
evaluate_ray_target / test_strike(RAY) will hit the Player collider if exclude omits the player RID. Required: pass [player.get_rid()] (and camera owner if applicable), set collide_with_bodies=true, and add S8.5 test proving RAY does not self-hit and still hits dummy/protected targets correctly.

B-3. S8.3.7 golden math is internally inconsistent unless range semantics are fixed.
At delta=1/60, speed=3.0, step = 0.05 m. From center distance 8.0 m to strike_range_m=1.6 m is 6.4 m → 128 ticks. But move_and_collide against the Player stops at surface contact (combined half-extents), not center 1.6 m, yielding a different tick count. Required: define strike_range_m as center-to-center XZ, stop before moving when distance_xz <= strike_range_m, and set agent collision mask to world/static only (or exclude Player) so move_and_collide cannot prematurely stop. Golden trace must state whether tick 0 or tick 128 triggers TELEGRAPH.

B-4. Router transition/failure race and gate-rejection handling missing.
Required: connect entered_arena before enter; add a transition timeout (or reuse encounter_timeout_s with explicit state); handle gate.request_fight() returning false / not emitting fight_requested by staying IDLE; and make the begin() failure cleanup idempotent with the same guard as B/A4. Add S8.5/S8.6 tests for rejected fight request, transition timeout, and double end-call (notify_count == 1).

B-5. CombatDummy HP initialization unspecified.
CombatTarget has a DEAD check; if CombatDummy.configure() does not initialize HP (e.g., max_hp/current_hp from combat_loop.dummy.*), spawns may be immediately DEAD. Required: specify HP init and add S8.2/S8.4 assertion that fresh dummies are alive.

B-6. Freed-object typing must extend beyond AttackTokenPool.
Extend Variant + typeof == TYPE_OBJECT + is_instance_valid() to: DummyThreatAgent token provider calls, CombatTarget.stagger_requested/died handlers, and filter_aoe_targets/filter_melee_targets candidate arrays. Add one freed-holder/candidate test in S8.

B-7. Enum mismatch (minor but binding).
CombatStrikeRequest.Vec {RAY, MELEE, AOE} vs SafetyTypes.Vec {RAY, AIM_ASSIST, BALLISTIC, AOE, MELEE}. Reuse SafetyTypes.Vec or specify an explicit mapping and reject unsupported vectors with a test.

C. STOP-02 / FightEligibilityAdapter

The adapter can satisfy STOP-02 while keeping fight_gate.gd frozen if it does exactly:

has_weapon = eligibility_open

ammo = 1 if eligibility_open else 0

no other FightEligibility mutation.

Add S8.1 tests for eligibility_open=false (gate rejects on weapon/ammo) and true (gate proceeds to other checks), plus a diff assertion that fight_gate.gd and fight_eligibility.gd are unmodified.

D. Required before resubmission

Write TASK_004_AUDITED_SPEC.md addendum containing A3/A4/A5/A7 exact corrections.

Resolve B-1 by verifying or replacing every unverified API; update manifest/allowed edits if any TASK_003 file must change.

Fix B-2 ray exclusion, B-3 golden range math, B-4 router guard/timeout, B-5 HP init, B-6 freed-object typing, B-7 enum mapping.

Add the corresponding S8 tests listed above.

Verdict: BLOCKED. Resubmit the audited spec with these changes; if the API existence items resolve cleanly, this should be a fast PASS_TASK_004_SPEC.