RE-AUDIT DELTA — TASK_003 AUDITED SPEC (All B1-B4 & F1-F2 Fixed)

Thank you! All 4 hard blockers (B1-B4) and both non-blocking fixes (F1-F2) have been reconciled cleanly into TASK_003_AUDITED_SPEC.md:

1. B1 (Manifest count): Corrected cleanly to 15 new files (3 safety + 5 combat foundation + 4 prayer + 1 test scene + 2 test suites) + 3  existing updates (tuning.json append-only, tuning_schema_test.gd, CI test list).
2. B2 (EncounterController <-> ArenaTransition/FightGate idempotency): Single-shot _ended_once guard. Since Stage B's ArenaTransition.return_to_run(outcome) already calls _fight_gate.notify_returned(outcome) internally, EncounterController calls _transition.return_to_run(outcome) ONCE and MUST NOT call _gate.notify_returned directly when _transition != null (only calling _gate.notify_returned once in fallback when _transition == null). Added S7.8b verifying notify_returned invoked strictly once even on double end call.
3. B3 (NEUTRAL handling in SafetyTargetFilter): Safe fail-closed default `combat_foundation.neutral_damageable = false` in tuning.json; UNTAGGED, PROTECTED_*, and NEUTRAL are ALL rejected by SafetyTargetFilter and CombatTarget under default config unless neutral_damageable=true [TEST] override is active. Added S5.13 verifying NEUTRAL rejection under false and allowance under true.
4. B4 (Prayer data separation & content tokens): Chose Option (b) — `configuration/prayer_schedule.json` is an OWNER_CONFIRMED static content catalog loaded via FileAccess/JSON in PrayerSchedule.from_json(), keeping tuning.json exclusively for numeric/flag tunables. Declared period/unit/purification enums (FAJR..ISHA, FARZ/SUNNAH/WITR, WUDU/TAYAMMUM) as Owner-confirmed content tokens outside the prohibited liturgical list (`takbir/ruku/sajd/qiyam/salam/qunoot`). Added S6.10 strict schema validation test on prayer_schedule.json.
5. F1 (CombatTarget NO_FILTER): `apply_damage(packet, null)` strictly fails closed (`rejected=true, applied=0, reason=&"NO_FILTER"`) on every entity including HOSTILE. Added S7.2b.
6. F2 (AttackTokenPool TTL): Added `refresh_token(attacker)` resetting hold elapsed timer during active attacks so multi-second attacks (>=6s) never expire mid-attack, while stalled holders expire at ttl_s=6.0. Added S7.4b.

If all B1-B4 & F1-F2 resolutions look airtight, please respond with `PASS_FOR_IMPLEMENTATION` so Micro-Batch C1 can start immediately.
Thought for 14 seconds

We need answer re-audit delta. Need audit fixes. Need decide PASS_FOR_IMPLEMENTATION or REVISE_SPEC. Need be concise ruthless. Need inspect each resolution for airtight. Need identify any residual blockers. Let's parse.

We have prior blockers B1-B4, F1-F2. User claims fixed. Need verify logically.

B1 manifest corrected to 15 new files + 3 existing updates. Earlier list: safety 3, combat foundation 5, prayer 4, scene & suites 3 = 15. Yes. Existing updates tuning.json append-only, tuning_schema_test.gd, CI test list. Good. But note prayer_schedule.json counted in 4 prayer? Yes resources/prayer_schedule.gd, scripts/systems/{prayer_context.gd, prayer_schedule_service.gd}, configuration/prayer_schedule.json = 4. Scene 1 + tests 2 = 3. Total 15. Good.

B2 idempotency: single-shot _ended_once guard. EncounterController calls _transition.return_to_run(outcome) once and MUST NOT call _gate.notify_returned directly when _transition != null; fallback only when null. Added S7.8b verifying notify_returned invoked strictly once even on double end call. This seems adequate. Need consider if _transition.return_to_run internally calls notify_returned when _fight_gate != null. If _transition non-null but its internal _fight_gate null? Then no notify. But EncounterController must not call gate directly. Is that okay? Spec says connects via duck-typing to Stage B ArenaTransition & FightGate. If transition exists but gate not wired inside, then gate won't be notified. But in Stage B ArenaTransition has _fight_gate optionally. EncounterController could check _transition's gate? But spec says must not call directly. If _transition != null but its _fight_gate == null, then no gate notification. Is that acceptable? Need maybe require that EncounterController only skips direct gate call when _transition != null AND _transition's gate is non-null? But can't access private. Could define contract: transition owns gate notification; if transition has no gate, then no gate to notify. That's fine. But if EncounterController has a _gate reference and transition has null internal gate, then gate not notified despite EncounterController knowing gate. Is that a safety bug? Maybe not if wiring invariant requires transition and gate paired. Need spec state invariant: if _transition != null, it must be configured with the same _gate instance; else fail fast. Does resolution include? Not explicitly. Could be residual. But S7.8b verifies notify once on double end. Need maybe accept.

B3 NEUTRAL: default false in tuning.json; SafetyTargetFilter rejects UNTAGGED, PROTECTED_*, NEUTRAL under default unless neutral_damageable=true [TEST]. Added S5.13. Good. Need note "combat_foundation.neutral_damageable = false in tuning.json" is a tuning flag. Fine. Fail-closed. Good.

B4 prayer data separation: Option b: configuration/prayer_schedule.json OWNER_CONFIRMED static content catalog loaded via FileAccess/JSON in PrayerSchedule.from_json(); tuning.json numeric/flag only. Declared period/unit/purification enums as Owner-confirmed content tokens outside prohibited liturgical list. Added S6.10 strict schema validation. This addresses. Need check: "Bare Tuning. identifier forbidden; resolve via Engine.get_main_loop().root.get_node_or_null("Tuning") + TEST fallbacks." For prayer_schedule.json loaded via FileAccess/JSON, not Tuning. Fine. But from_save_dict? PrayerSchedule.from_json? Need schema validation. Good. Need ensure no liturgical tokens in code: enums FAJR..ISHA, FARZ/SUNNAH/WITR, WUDU/TAYAMMUM. Prohibited list includes takbir/ruku/sajd/qiyam/salam/qunoot. These new tokens not prohibited. Good. However "ISHA" etc are Islamic prayer names; Owner confirmed. Fine.

F1 CombatTarget NO_FILTER: apply_damage(packet, null) strictly fails closed on every entity including HOSTILE (rejected=true, applied=0, reason=&"NO_FILTER"). Added S7.2b. This is stronger than prior. Good. But need check order: If NO_FILTER fails closed, then how does damage ever apply? There must be a valid filter. That's fine. Safety.

F2 AttackTokenPool TTL: refresh_token(attacker) resetting hold elapsed timer during active attacks so multi-second attacks >=6s never expire mid-attack, stalled holders expire at ttl_s=6.0. Added S7.4b. Good. Need consider idempotent per holder. refresh_token must only refresh existing token for holder; if no token, no-op. Spec says resetting hold elapsed timer during active attacks. Fine. Need ensure refresh_token cannot be abused to hold forever by spamming? If attacker actively attacking, refresh each tick. Stalled holders expire. That's intended. Good.

Need decide verdict. Are all airtight? Need maybe identify residual spec ambiguity: B2 fallback when _transition == null: "only calling _gate.notify_returned once in fallback when _transition == null." But what if _gate == null and _transition == null? Then no notify. Fine. What if _transition != null but _gate != null and _transition.return_to_run doesn't notify because internal _fight_gate null? Spec says Stage B merged code fact: ArenaTransition.return_to_run already calls _fight_gate.notify_returned internally when _fight_gate != null. So if transition has gate, yes. Need require transition configured with gate. Not explicit but likely in wiring. Could mention as non-blocking? The user asks if all look airtight respond PASS. We need be ruthless. Is there any hard blocker? Maybe B4: "PrayerSchedule.from_json()" loads via FileAccess/JSON. But spec says "Bare Tuning. identifier forbidden; resolve via Engine.get_main_loop().root.get_node_or_null("Tuning") + TEST fallbacks." Does PrayerSchedule.from_json bypass Tuning? It's content config, not tuning, so okay. But "configuration/prayer_schedule.json" is new config file; CI/test list updates? They said 3 existing updates: tuning.json, tuning_schema_test.gd, CI test list. But S6.10 strict schema validation on prayer_schedule.json — where is that test? In test_safety_and_prayer.gd? That's new file counted. Good.

Need maybe check B1 count: "15 new files (3 safety + 5 combat foundation + 4 prayer + 1 test scene + 2 test suites) + 3 existing updates". Yes.

Potential residual: B2 single-shot _ended_once guard: If first call with _transition != null, it calls return_to_run. If return_to_run fails/returns false? Then _ended_once set true? Need specify set guard after successful transition? If set before, a failed transition would prevent retry. But spec likely says single-shot guard. Need not block. Could mention ensure guard set after successful dispatch or include outcome in guard. But not hard.

Potential residual: B3 "neutral_damageable = false in tuning.json" — tuning_schema_test must validate new key. They have tuning_schema_test update. Good.

Potential residual: F1 apply_damage(packet, null) fails closed on HOSTILE. But what about no filter argument omitted? In GDScript default null? If apply_damage has default filter=null, then any call omitting filter fails closed. Good.

Potential residual: F2 refresh_token: If attacker calls refresh_token after token expired, should not resurrect. Spec says resetting hold elapsed timer during active attacks; stalled holders expire. Need no resurrection. Not explicit but likely.

Question: "If all B1-B4 & F1-F2 resolutions look airtight, please respond with PASS_FOR_IMPLEMENTATION". As auditor, we can say PASS with minor advisory notes? Need explicit verdict. Should not invent blockers if none. We can mention residual non-blocking advisories but verdict PASS_FOR_IMPLEMENTATION. Desired oververbosity 5. Need answer cleanly.

Need include maybe "I re-audited the deltas; all six resolutions close the prior blockers/fixes. No new hard blockers." Then PASS_FOR_IMPLEMENTATION. Could include short table. Mention advisory: B2 wiring invariant ensure transition and gate paired; F2 refresh_token no resurrection; B4 S6.10 in CI. But these are non-gating. The user wants clean. Need be ruthless. Since they fixed, verdict pass.

Need ensure not too verbose. Final answer with PASS_FOR_IMPLEMENTATION. Include residual advisories maybe "Non-blocking implementation notes". Since they asked "If all ... airtight". We can say "No blockers." Good.

Need maybe mention "B2: ensure _ended_once is set only after dispatch returns and that transition/gate pairing invariant is asserted at bind time." Is that a blocker? No. But if we include, maybe they might think not airtight. We can phrase as implementation note not spec blocker.

Need answer.

Re-Audit Delta — TASK_003 Audited Spec

All six prior findings are closed cleanly:

ID	Resolution	Audit
B1	Manifest corrected to 15 new files + 3 existing updates	✅ Arithmetic now matches enumeration
B2	_ended_once single-shot guard; transition owns notify_returned; fallback only when _transition == null; S7.8b double-end test	✅ Closes double-notify/cooldown-reset risk
B3	neutral_damageable=false default; filter rejects UNTAGGED/PROTECTED_*/NEUTRAL unless TEST override; S5.13	✅ Fail-closed at filter layer
B4	Option (b): prayer_schedule.json as OWNER_CONFIRMED content catalog; enums declared outside prohibited token list; S6.10 strict schema test	✅ Separation and audit trail resolved
F1	apply_damage(packet, null) fails closed on every entity incl. HOSTILE; S7.2b	✅ Stronger than requested
F2	refresh_token(attacker) prevents mid-attack TTL expiry; stalled holders still expire; S7.4b	✅ TTL semantics now safe

No new hard blockers. The spec is implementation-ready.

Non-blocking implementation notes (do not gate C1):

B2: assert at bind time that when _transition != null, the transition is configured with the same _gate instance; set _ended_once only after dispatch returns.

F2: refresh_token() must not resurrect an already-pruned/expired holder.

B4: ensure S6.10 is wired into the CI test list alongside the tuning_schema_test.gd update.

Verdict: PASS_FOR_IMPLEMENTATION

DeepThink
Search
AI-generated, for reference only