# Neighborhood Survival — Act 1 World Spec v0.2
## Repository-aware design reconciliation and Gemini 4 Neon master prompt

**Status:** Proposed correction to Claude's `Act 1 World: Spec and Studio Prompts v0.1` (10 Dec 2026). This document is a design/review brief, not an owner approval of unresolved story, faith, weapon, or architecture decisions. It must be reconciled against the latest repository before implementation.

**Purpose:** Preserve the technical strengths of v0.1 while correcting conflicts with the Owner's described opening, the Game Bible, the recorded decision log, and the actual Godot project. Give Gemini 4 Neon substantial creative freedom over spatial composition, cinematic staging, environmental storytelling, and visual design without allowing it to invent canon or damage the existing architecture.

---

# Part A — Corrections to v0.1 before any implementation

## 1. Overall verdict

Claude's v0.1 is a useful technical starting point. Keep its strongest principles:

- Godot 4.3, GDScript, GL Compatibility, Android Go performance awareness.
- Data-driven world layout and deterministic seeded prop placement.
- Primitive-first greybox construction, visual slots, and replaceable assets.
- Safe-area-aware mobile interaction prompts rather than desktop-only controls.
- No volumetric fog, expensive post-processing, or real-time shadows.
- Rights-aware asset manifests and no direct dependency on named third-party or extracted commercial assets.
- Headless regression tests, CI coverage, and no direct writes to target HP.

However, **v0.1 is not ready to hand to Neon as an unquestioned implementation contract**. It contains layout, story-order, scope, integration, and validation assumptions that must be reconciled first.

## 2. Owner's spatial vision — this is the primary layout requirement

The opening world must not be a straight residential road with houses on its sides. It should feel like a small, rounded residential court / circular neighborhood pocket, with several houses arranged around it and one road-width opening between two houses that bends around a corner and connects to the larger town road.

The intended player experience is:

1. Hamad wakes in his own intact, calm bedroom.
2. He leaves the bedroom, passes through the house, and exits the front door.
3. He enters a quiet, rounded/circular residential area with roughly four or five nearby houses. The houses should feel arranged around the area rather than simply placed in two straight rows.
4. The court contains wrecked cars, debris, broken household/street objects, damaged facades, and subtle signs that something terrible happened. It is explorable; it is not just a narrow corridor to a trigger.
5. A road-width opening between two houses leads toward the town. It includes a real road surface, kerbs/footpaths, and a concealed turn/corner. It should feel like a genuine street connection, not an arbitrary narrow tunnel.
6. From the bedroom, hallway, living room, front door, porch, and the initial part of the court, the player must **not** see the main avenue, the FIX-IT van, the child, or the hostile infected.
7. The player must be able to explore the quiet court and approach the corner naturally. The main town road is revealed only after physically passing the concealed corner.

### Geometry interpretation

Treat this as a **rounded residential court with a dogleg/corner exit**, not necessarily a mathematically perfect circle. Do not force a perfect circular road if an irregular curved court creates a more believable, cinematic, and playable layout. The visual impression must still be clearly rounded/circular, with houses around the perimeter and a distinct road-width opening between two of them.

The previous DeepSeek idea of a roughly 15 m radius and a 4 m opening is only a starting proposal, not an approved fixed dimension. Let Neon evaluate practical dimensions against the existing player scale, camera, footpaths, collision shapes, and walkable space. Road and footpath continuity matter more than preserving an arbitrary 4 m value.

### Reveal and occlusion are mandatory

- Use actual building mass, facade returns, walls, parked wrecks, or other suitable solid geometry to block the avenue sightline.
- Do not rely only on disabling NPC rendering or putting a trigger over an otherwise visible road.
- Check third-person camera sightlines as well as the player's eye-level view. Camera peeking around the corner must not reveal the avenue prematurely.
- The first reveal should happen through natural movement around the corner; no teleport, forced camera cut, or sudden cutscene is required.
- Keep the court open enough for free exploration and return movement. Do not turn it into a maze or a single-file corridor.
- NPCs and their voice/audio cues must not disclose the hidden encounter prematurely.

## 3. Correct the encounter chronology — do not reveal the child too early

The DeepSeek suggestion that the corner trigger spawns both zombies and the child immediately is **not consistent with the approved early progression concept in DEC-022**.

Use the following story order as the sequence to preserve:

1. Fajr/home opening and exit.
2. Quiet residential-court exploration.
3. Corner reveal of the larger town road and the first severe infected-adult danger.
4. Initial unarmed survival / hand-to-hand danger, taking damage, and the Escape prompt.
5. Escape Run.
6. Bandage discovery and recovery.
7. Only then does Hamad notice/help the first mildly infected child, near the FIX-IT van area.
8. The old, rust-stiffened/seized revolver, limited ammunition, jam, humorous machine-oil exchange, and short fictional maintenance beat follow the approved concept.
9. The hollow steel pipe becomes relevant after rounds are exhausted, with exact mechanics and balance still open.

Therefore:

- The **corner reveal may activate or reveal the adult infected encounter**, subject to the actual encounter architecture.
- The child must remain hidden/absent from the player's view until the post-Escape, post-bandage story gate.
- The child anchor may exist in the layout data at the FIX-IT van, but the child actor must not become visible/interactive until the correct narrative state.
- Do not let W1's world builder itself invent actor AI or spawn the child as soon as the corner trigger fires. Separate spatial anchors from story-state activation.

The approved DEC-020 safety rule remains absolute: severe infected adults ignore mildly infected children and pursue Hamad only; children are never harmed or killed and are cured by antidotes. All target selection and damage must respect the existing safety architecture.

## 4. House interior — make it a believable home, not just a bedroom box

v0.1 provides a useful start, but the interior description is too compressed for the Owner's request to make the room and the house feel lived-in.

Design the interior as a connected, believable domestic sequence. At minimum, evaluate these modules:

- **Hamad's bedroom:** intact, calm, personal, and recognizably lived-in. Bed, desk/laptop, shelf/storage, modest personal objects, warm practical light, and a clear prayer-mat space. Include the father's carpentry/mechanical tools in a believable storage/display location, reflecting DEC-019. Do not clutter or destroy the bedroom or prayer area.
- **Attached washroom / wudu area:** a modest sink/tap and usable wash area. Do not invent religious instructions or depict ritual steps in code.
- **Hallway:** the transition from safe familiarity to the wrong morning. It may show disruption outside the bedroom, but it must not contain a jump scare or reveal the main avenue.
- **Living room:** overturned or displaced objects, stopped clock candidate, damaged window/curtains, and evidence of interrupted routine.
- **Kitchen / dining area:** consider a compact connected room or combined dining/kitchen space so the home reads as a complete house, not only a corridor. Use restrained details and preserve performance budgets.
- **Entrance / porch:** front door, doormat, threshold, and a natural step out to the quiet court.

This is a fictional home informed by the Owner's personal context, not a claim that Neon knows the exact real-world floor plan. If actual room photos/sketches are not supplied, propose a coherent, warm, modest arrangement and label its exact furnishing choices as design proposals.

**Sightline requirement:** Bedroom windows and interior openings may reveal a sheltered yard, neighboring facade, or a small piece of the empty residential court, but must not reveal the main avenue, the child, the FIX-IT van, or infected adults.

The Fajr opening must remain dignified. Continue to use the existing `PrayerScheduleService` / owner-approved schedule. Never invent rak'ah counts, prayer postures, recitation, adhan, or school-specific details. The 32-rak'ah catalog is immutable unless the Owner changes it.

## 5. Keep unresolved Bible items unresolved

The following remain OPEN or owner-controlled. Neon may offer clearly labelled suggestions, but must not silently decide them or encode them as canon:

- S11: outbreak / cordon cause.
- S13: exact dream-waking ending.
- S14: final architectural style decision.
- G13: exact ammunition count, damage/balance, empty-revolver behavior, pipe mechanics/weight/durability/condition/impact/animations/discovery details, broader arsenal and enemy roster.
- P8: school-specific religious details, exact recitation, permissions, adhan source, and representation questions.
- A4: hero spoken language/music.
- K1: parental consents.
- Child identity/which neighbor child appears at the FIX-IT van, unless already owner-approved elsewhere in the repository.

The Owner has expressed a preference for an original fictional world with an older European brick/stone atmosphere and some restrained rural/local warmth. Treat this as a **visual direction to explore**, not as a final resolution of S14. Keep facade modules and materials swappable so the Owner can choose the final direction later.

## 6. Fix the five-clue conflict with S9

The Game Bible's S9 calls for **three** small “wrong morning” clues. v0.1 lists five items under its clue section:

- `clock_stopped`
- `breakfast_table` with apparently warm/steaming cups
- `backpack_toys`
- `cordon_notice`
- `radio_loop`

Do not automatically classify all five as the three dream clues. Ask Neon to recommend exactly three candidates from the existing list, explain why each is subtle and fair, and mark that trio `[PROPOSED — OWNER REVIEW]`. The remaining objects may be ordinary environmental details or optional investigation points, not extra canonical “wrong morning” clues. No clue should reveal S11 or S13.

## 7. Remove or defer the unapproved combo system in W3

v0.1 W3 combines a useful character-visual foundation with a new three-step melee combo controller and precise timing values. These are separate scopes.

- Keep the **character visual slot**, role-based animation mapping, and empty-map/placeholder fallback concept.
- Remove `MeleeComboController`, `light_a/light_b/heavy_c`, combo queue timing, and their golden trace from the Act 1 world task.
- Do not create or tune new combat mechanics while G13 and combat style decisions remain open.
- Neutral locomotion / traversal / hit-reaction / interaction role names can be proposed after source inspection. Do not hard-code a boxing/karate style or exact pipe moves.
- The already approved hollow-steel-pipe *story concept* does not approve its mechanics, attack timing, damage, durability, or animation set.

If Neon believes a combo system is essential, it must be presented as a separate future proposal, not implemented in Act 1 W3/W4.

## 8. Keep PrologueBuilder isolated until source inspection proves otherwise

`Game/scripts/PrologueBuilder.gd` has previously been kept as an isolated, unintegrated prototype. It may be useful as a read-only reference, but Neon must first verify whether it is present in the supplied repository archive and what its actual status is.

- Do not assume it is tracked or included in a normal `git archive`.
- Do not silently integrate it into `main.tscn` / `main.gd`.
- Do not overwrite or modify it just because v0.1 lists it as a file to change.
- If a new W1 builder can be implemented independently and tested in an isolated Act 1 world-lab scene, prefer that boundary for the first batch.
- If later integration genuinely requires modifying PrologueBuilder or production main-scene files, propose the exact dependency, diff, and approval gate first.

Neon must inspect the actual branch and files before asserting what exists. Do not fabricate the “seven act1_*.gd files” mentioned in v0.1 if they are absent.

## 9. Correct validation and mobile performance language

Keep v0.1's low-end mobile constraints, but make the measurements technically honest:

- Godot 4.3, GL Compatibility, Android 13 Go / TECNO BG6 class, 30 FPS target.
- No volumetric fog, SSAO, SSR, SDFGI, glow, reflection probes, lightmaps, or real-time shadows for this task. All created lights have `shadow_enabled = false`; at most two visible OmniLights if genuinely needed.
- Use depth fog / atmospheric color, geometry, occlusion, restrained emissive cards, and material variation to achieve cinematic depth cheaply.
- Use primitive box colliders only for solid greybox structures/props; all dimensions must be at least 0.5 m. Do not add collision to every small debris piece.
- No binary media in `Game/` unless an existing repository policy is explicitly amended and rights validation is in place. First pass should use procedural/flat-color materials and empty optional texture slots. Do not disable or weaken Guard 3 to add textures.
- Store layout-specific geometry in the Act 1 layout JSON. Keep gameplay/timing tuning in the existing tuning system with source/provenance metadata. Do not duplicate existing tuning keys.
- Use deterministic seeded randomness only.
- Build MultiMeshes in buckets grouped by compatible mesh/material/surface; a single MultiMesh cannot magically batch arbitrary different meshes/materials.
- Report separate counts for `MeshInstance3D`, `MultiMeshInstance3D`, MultiMesh instances, materials/surfaces, estimated triangles, and colliders. Do not equate “70 mesh nodes” with “70 GPU draw calls.” CI can validate deterministic/static estimates; real GPU draw-call and frame-time targets require a rendered profiling run.
- `free_world()` / teardown must be idempotent and leave no orphan nodes/resources. Parent-owned nodes should normally be freed by their parent; do not queue-free the same nodes twice in `_exit_tree`.
- Use strict typed GDScript and Godot 4.3 APIs. Never use a bare `Tuning.` identifier; follow the accessor pattern actually present in the supplied repo.
- Every damage route continues through `CombatHitCheck` and `SafetyTargetFilter`. No direct HP writes.

## 10. Improve the route validator for a rounded court

v0.1's V3 route test samples every 1 m slice along a straight X/Z road. That is not sufficient for a curved court and dogleg connector.

The revised validator should validate authored walkable route polylines / corridor polygons, sampling along the curved path. It should check:

- Continuous collision-free pedestrian path around the court and through the corner.
- Minimum clear width at each sampled route segment, including footpath continuity where specified.
- No vehicle/wreck/debris overlap that blocks the intended route.
- No premature line-of-sight from the starting zones to the hidden avenue/encounter/child zone, including a camera-shoulder test proxy if a robust deterministic test is feasible.
- All anchors are valid and are not embedded inside solid footprints.
- Layout bounds, footprint overlap, cordon access, collider dimensions, determinism, and budget proxies.

Do not keep the original straight-road slice algorithm merely because it is already written in v0.1. Design a validator that actually matches the new geometry.

## 11. Revised task sequence

Use one micro-batch at a time. Do not code all of Act 1 in one huge response.

### W0 — Repository and design preflight (NO CODE)
- Inspect the current repo archive, branch/commit, project state, Game Bible, decision log, architecture, existing tests, CI workflow, guards, and all Act 1 files actually present.
- Produce an evidence-based file inventory and a conflict report between v0.1 and the actual repository / Owner vision.
- Produce corrected v0.2 W1–W4 file manifests, task order, dependencies, and acceptance tests.
- Stop for review. Do not implement yet.

### W1 — Rounded residential court, concealed corner, main-road greybox
- Data-driven layout JSON, typed world layout loader, primitive prop factory, world builder, anchors/triggers, and a validator designed for curved route geometry.
- Build first in a dedicated isolated Act 1 world-lab/test scene unless the repo proves an existing safe integration point.
- Court contains no visible or active hostile infected and no child.
- Beyond the dogleg is the main avenue reveal area. Adult encounter anchors may exist, but actual actor activation must use the existing story/encounter systems and happen only after the corner gate.
- Child anchor remains at the FIX-IT van zone and is activated only after the Escape Run + bandage/recovery story gate.
- No main-scene integration in W1 unless specifically approved after W0.

### W2 — Full home interior, contextual interaction, Fajr opening flow
- Modular house interior with bedroom, attached washroom, hallway, living room, kitchen/dining, entrance/porch as justified by the real source layout.
- Contextual mobile interaction button inside native safe area; keyed TouchInput ignore-rectangle ownership, visibility lifecycle and cleanup.
- Prologue state machine respects Wudu -> first Fajr prayer -> door/exit order specified by the existing Bible and service contracts.
- Use PrayerScheduleService exactly as implemented. Placeholder presentation only; no postures, recitation, ritual text, adhan, religious interpretation, buffs, punishment, or timers invented by the AI.
- Do not present a player-facing prayer skip choice as approved. A private test bypass may exist only if hidden, disabled by default, and scoped to automated tests / PRIVATE_DEV.

### W3 — Atmosphere, materials, and environmental clues
- Procedural/flat-color material slots first; optional texture paths remain empty until asset-policy approval.
- Pre-dawn-to-sunrise atmosphere controller with low-cost depth fog and shadowless lighting.
- The sky/light arc is gradual and monotonic over the encounter/progression; do not force an abrupt sky shift merely because the corner trigger fired.
- Exactly three S9 dream-clue candidates, clearly marked proposed pending Owner selection; other objects remain ordinary world details.

### W4 — Character visual slots and protected cameo readiness (NO NEW COMBO SYSTEM)
- Replaceable character visual slots, role mapping, empty-map fallback, and simple test doubles only after inspecting existing character/AI modules.
- Preserve the child as mildly infected, protected, never harmed/killed, cured by antidote, and not targeted by severe infected adults.
- Ensure actor visibility/activation follows the story gates. The child must not appear at the corner reveal before the bandage/recovery beat.
- Do not implement combo timing, weapon mechanics, damage tuning, or fighting-style decisions.

### Later integration gate
Only after W1–W4 are tested and reviewed should Neon propose the minimal main-scene/prologue integration needed to play the Act 1 sequence end-to-end. Reuse existing systems and avoid parallel coordinators. This integration is a separately reviewed batch, not an excuse to modify production files during W0.

---

# Part B — Gemini 4 Neon master prompt

Copy the prompt below into Gemini 4 Neon (High). Attach all three inputs:

1. `Pasted text(20261211-021555).txt` — the DeepSeek/Claude discussion and the Owner's detailed layout clarification.
2. `Act 1 World: Spec and Studio Prompts v0.1 (export).md` — Claude's original proposal.
3. A fresh ZIP of the **latest actual repository source** for the current branch, including `Game/`, `Studio_Pipeline/`, and `.github/`. If `Game/scripts/PrologueBuilder.gd` is still untracked/local-only, attach it separately; a normal `git archive HEAD` will omit untracked files. Do not include `Docs/`, private extracted assets, `.git/`, `.godot/`, APK/build outputs, credentials, or secrets.

```text
ROLE
You are Gemini 4 Neon (High), the lead creative world designer and Godot 4.3 implementation architect for Neighborhood Survival. You are not a generic code generator. You must first understand the Owner's vision, existing game systems, story, approved decisions, unresolved decisions, architecture, and the actual source code before recommending or writing anything.

INPUTS YOU MUST READ
I have attached:
1. The Owner's latest detailed clarification and the DeepSeek/Claude discussion.
2. Claude's Act 1 World Spec and Studio Prompts v0.1.
3. A ZIP of the latest actual Neighborhood Survival repository.
4. The corrected Act 1 World Spec v0.2 review brief (if separately attached; otherwise follow all corrections in this prompt).

Do not assume you can see a GitHub repository, local files, or prior chat context unless the attached inputs actually contain them. First enumerate the files you received. If a critical source file is absent, say so explicitly and do not fabricate it.

YOUR FIRST JOB: UNDERSTAND THE GAME
Before proposing design or code, read and reconcile at least:
- Studio_Pipeline/00_CONTROL/GAME_BIBLE.md
- Studio_Pipeline/00_CONTROL/DECISION_LOG.md
- Studio_Pipeline/00_CONTROL/PROJECT_STATE.md
- Studio_Pipeline/00_CONTROL/NEXT_ACTIONS.md
- Studio_Pipeline/00_CONTROL/AGENT_ROLES.md
- Studio_Pipeline/00_CONTROL/WORKFLOW_RULES.md
- Studio_Pipeline/01_ARCHITECTURE/GAME_SYSTEMS.md
- Studio_Pipeline/01_ARCHITECTURE/TECHNICAL_ARCHITECTURE.md
- Studio_Pipeline/01_ARCHITECTURE/PERFORMANCE_TARGETS.md
- relevant architecture contracts and existing task specifications
- Game/project.godot, Game/scenes, Game/scripts, Game/configuration, Game/tests, and the CI workflow under .github/workflows
- all Act 1 files that actually exist in the bundle

Inspect the current implementations and APIs for Main, Player, CameraRig, TouchInput, GameplayRouter, PrologueBuilder (if supplied), PrayerScheduleService, PrayerContext, ChunkManager/RunDirector/VaultSensor, FightGate/ArenaTransition, CombatHitCheck, SafetyTargetFilter, Act1EncounterDirector and any Act1 player/zombie/kid scripts that actually exist.

Make a source inventory. For every relevant file, report: EXISTS / MISSING / UNTRACKED-ONLY / UNKNOWN, its actual role, relevant public APIs, and whether it is safe to modify. Never invent the “seven act1_*.gd files” if they are not present.

OWNER'S CORE EXPERIENCE — DO NOT DILUTE THIS
The opening must feel quiet, emotionally grounded, familiar, and cinematic before danger appears. The player wakes in Hamad's own intact room in a calm, modest, lived-in home. The bedroom/prayer area is not destroyed or messy. The father's carpentry/mechanical tools and Hamad's desk/laptop can quietly reflect the established protagonist profile.

The travel sequence is bedroom -> attached washroom/wudu area -> hallway -> living room -> kitchen/dining or connected domestic space -> entrance/porch -> outside.

Outside is NOT a long straight road. It is a small rounded/circular residential court with around four or five nearby houses around the perimeter. It has real road surface, kerbs and footpaths, open space to wander, wrecked vehicles, broken objects, debris and subtle traces of interrupted life. The geometry may be irregular and organic rather than a perfect mathematical circle, but the player must clearly feel that the houses surround a rounded residential area.

Between two houses there is a road-width exit/connection leading toward the town. It bends around a real corner/dogleg. From the bedroom, house interior, front door, porch, and initial court, the player must not see the main town avenue, the FIX-IT van, the child, or infected adults. Prevent third-person camera peeking as well as direct eye-level sightlines. Use solid architecture/occlusion, not merely hidden NPC render flags.

The player must be free to explore the wrecked circular area. Do not force him straight to the corner. Let the quietness, space, ordinary debris, and a few subtle clues create anticipation. The transition to danger should come from the player physically walking around the corner, not a teleport or forced cutscene.

CRITICAL STORY ORDER
Do not spawn/reveal the child at the corner. The approved early progression is:
Fajr/home -> quiet court exploration -> corner reveal of main town road and severe infected-adult danger -> unarmed survival/hand-to-hand danger -> damage and Escape prompt -> Escape Run -> bandage discovery/recovery -> then discover/help the first mildly infected child near the FIX-IT van -> old seized/rust-stiffened revolver and limited ammo -> jam -> humorous machine-oil exchange and simplified fictional maintenance -> defend the immediate area -> hollow steel pipe becomes relevant after ammunition is exhausted.

The corner gate may activate the first adult threat encounter, but the child remains absent/hidden until the post-Escape bandage/recovery story gate. The child's world anchor may exist in the layout file; actor activation must obey narrative state.

The severe infected adults ignore the mildly infected children and pursue Hamad only. Children can never be harmed or killed and are cured with antidotes. Every target and damage path must respect the existing SafetyTargetFilter / CombatHitCheck architecture.

CREATIVE FREEDOM — USE IT FULLY, BUT IN THE RIGHT AREAS
You have broad creative freedom to improve:
- the rounded court's shape, spatial rhythm, sightlines, house placement, setback variation and road connection;
- the concealed corner reveal, camera composition, environmental silhouettes and visual pacing;
- the fictional house's room arrangement and lived-in details;
- wrecked-car placement, debris composition, damaged facades, footpaths, street furniture and environmental storytelling;
- the visual contrast between the warm intact bedroom and the cold, abandoned outside world;
- the cinematic atmosphere using low-cost Godot 4.3-compatible methods;
- the placement and subtle presentation of existing story clues;
- data organization, reusable world-building abstractions and elegant test design.

Do not hold back on creative thinking. Generate at least two distinct spatial compositions for the circular court and concealed corner, compare them, then recommend the strongest one. Explain the player's view and camera view at key positions: bedroom door, front door, porch, center of court, approach to exit, around the bend, and first view of the avenue. Include a clear top-down ASCII plan or equivalent coordinate diagram and a short beat-by-beat visual walkthrough.

Use the Owner's preference for an original fictional world with an older brick/stone atmosphere and restrained local/rural warmth as a visual direction to explore. Do not silently settle the unresolved S14 architecture decision. Keep facades/materials modular and label the style as PROPOSED until the Owner approves it.

CREATIVE BOUNDARIES — NEVER CROSS THESE
- Do not invent the outbreak cause, cordon explanation, dream ending, or other S11/S13 lore.
- Do not decide unresolved S14 architecture as canon.
- Do not invent Pashto dialogue, the identity of the child at the FIX-IT van, or parental-consent status.
- Do not invent prayer postures, ritual wording, recitation, adhan source, school details, rak'ah counts or faith mechanics. The owner-approved prayer schedule is exactly 32 rak'ahs; do not edit it.
- Do not add combat combos, new stamina mechanics, weapon stats, ammunition counts, damage values, pipe mechanics, enemy classes, progression, or economy. G13 and fighting-style choices remain open except for the already approved broad story concept.
- In particular, REMOVE the proposed W3 three-step light_a/light_b/heavy_c combo controller and its exact timing values from this Act 1 scope. A role-based animation slot foundation may be proposed, but no new combat mechanic may be implemented.
- Do not add jump scares. Fear is created through absence, scarcity, sound/light restraint, vulnerability and uncertainty.
- Do not target or damage protected children under any circumstances.

TECHNICAL BASELINE
- Godot 4.3, GDScript 2.0, GL Compatibility renderer.
- Target Android Go class hardware (TECNO BG6, Unisoc T606, Mali-G57, ~3.7 GB RAM), 30 FPS default.
- No volumetric fog, SSAO, SSR, SDFGI, glow, reflection probes, lightmaps or real-time shadows for this work. Every new light must have shadows disabled. Use low-cost depth fog, environment colors, geometry, emissive cards and occlusion.
- No binary media in Game/ unless an explicit existing policy permits it and the repo rights guard is satisfied. Start with procedural/flat-color materials and empty optional texture slots. Never weaken a guard to make the build pass.
- No commercial-game model/animation names, paths or loading instructions. Use generic replaceable visual slots and a rights-aware manifest.
- Use deterministic seeded randomness only.
- Use strict typed GDScript and Godot 4.3 APIs; no bare Tuning. identifier. Follow the exact tuning accessor pattern in the source.
- Every damage path goes through CombatHitCheck and SafetyTargetFilter. Never write target HP directly.
- MultiMesh batching must group compatible mesh/material/surface combinations. Report mesh nodes, MultiMesh nodes, materials/surfaces, triangle estimates and colliders separately. A mesh-node count is not the same as measured GPU draw calls.
- Do not add collisions to every tiny debris prop. Solid greybox colliders are primitive boxes with dimensions >= 0.5 m.
- Deterministic builder teardown must be idempotent and leave no orphan nodes/resources. Parent-owned nodes should be freed by their parent; avoid double-free logic.
- Add tests without weakening or deleting existing tests. Preserve frozen-file guards and CI checks.

IMPORTANT REPOSITORY BOUNDARY
PrologueBuilder.gd has been treated as an isolated, unintegrated prototype. If it is absent or untracked in the supplied bundle, report that. Do not silently modify it or connect it to production main.tscn/main.gd. Prefer an isolated Act 1 world-lab scene for W1 until architecture and source dependencies are proven. If production integration is necessary, propose it as a separately reviewed later batch.

REVISE THE CLAUDE SPEC INSTEAD OF COPYING IT BLINDLY
You must correct these known issues:
1. Replace the straight residential road geometry with the rounded court plus road-width dogleg/corner described above.
2. Correct the spawn sequence: adults can be revealed at the corner; the child appears only after Escape Run and bandage/recovery.
3. Expand the house beyond a bedroom/hall/porch corridor. Consider a compact attached washroom, living room, kitchen/dining and entrance while keeping the bedroom calm and intact.
4. Keep three S9 “wrong morning” clues, not five canonical dream clues. Recommend three candidates from the existing list and label them PROPOSED for Owner review.
5. Remove the unapproved three-step melee combo from W3.
6. Keep PrologueBuilder and production main-scene integration isolated until the actual source and dependencies are audited.
7. Redesign route validation for curved court/dogleg geometry; the old straight X/Z slice test is insufficient.
8. Keep the atmosphere change gradual over progression; do not force a sudden sky shift at the corner.
9. Treat draw-call budgets as actual rendering measurements, not inferred directly from mesh-node count.
10. Keep all OPEN Game Bible items open.

YOUR REQUIRED WORK NOW: W0 DESIGN RECONCILIATION ONLY — NO CODE
Do not write GDScript, scenes, JSON replacements or implementation patches in this response. Do not modify files, create branches, commit, push, or claim you ran Godot/CI unless you actually did.

Produce these deliverables:

A. **Repository evidence inventory** — table of the actual relevant files found/missing/untracked-only, actual APIs and integration points, current commit/branch if reliably available, existing test runner and CI workflow. Distinguish verified source facts from assumptions.

B. **Conflict and risk report** — all mismatches between Claude v0.1, the Owner's layout/story instructions, Game Bible/Decision Log, and actual code. Prioritize blockers and explain how each is resolved.

C. **Creative world direction** — at least two rounded-court/corner compositions; coordinate sketches; room-by-room house plan; sightline and camera occlusion walkthrough; environment storytelling; prop placement; empty quiet-area pacing. Recommend one with reasoning. Do not turn proposals into canon.

D. **Act 1 story-state / spawn matrix** — for every phase (home, courtyard, corner reveal, first adult encounter, escape, bandage/recovery, child discovery, FIX-IT van, later equipment beats), state what can be visible, active, interactive, or prohibited. Ensure child timing is correct.

E. **Corrected Act 1 World Spec v0.2** — replace the flawed parts of v0.1; preserve its useful architecture/performance principles. Include exact W1–W4 scope, dependencies, file manifests based only on actual repository inventory, data schemas, API contracts, validation logic, and acceptance tests.

F. **Revised micro-batch plan** — W0 preflight, W1 rounded court and world builder, W2 full house/interactions/prologue, W3 atmosphere/materials/clues, W4 character slots/protected cameo readiness without combo mechanics. Add a later integration batch only if source inspection proves it is needed. Each batch should be small (prefer 2–4 files per code batch), independently testable, and have a CI gate.

G. **Owner decisions list** — list only decisions that genuinely require the Owner. Do not ask questions whose answers are already in the attached sources. Keep S11, S13, S14, G13, P8, A4, K1 and child identity unresolved unless an explicit owner decision exists in the repo.

H. **Recommended first implementation prompt** — after the corrected v0.2 spec, write a separate ready-to-paste Neon prompt for W1 only. It must use the actual file manifest found in the ZIP, not guessed filenames. It must include the rounded court, dogleg sightline protection, free exploration, no child in the court, adult encounter activation only at the correct reveal, and the isolated world-lab boundary. Do not execute that W1 prompt yet.

QUALITY BAR
Think like a senior level designer, cinematic environment artist, mobile technical director, narrative designer and Godot systems architect working together. The result should feel like an intentional opening level, not a generic generated street. Creativity should enrich the Owner's exact emotional pacing: familiar warmth -> quiet wrongness -> freely explored wreckage -> concealed corner -> wider town reveal -> danger. It must remain feasible for this low-end Android project and the actual source architecture.

Stop after delivering A–H. Wait for Owner/ChatGPT review before implementation. Be explicit about any source you could not inspect. Never invent evidence.
```

---

# Part C — Owner handoff checklist

Before sending the master prompt to Gemini 4 Neon:

1. Attach the two source documents: the DeepSeek discussion and Claude's v0.1 pack.
2. Attach a fresh archive of the **current** repository source, not an old AI Studio export. Include `Game/`, `Studio_Pipeline/`, and `.github/` from the current branch.
3. If `Game/scripts/PrologueBuilder.gd` is still only a local untracked file and you want Neon to inspect it, attach it separately. A standard `git archive HEAD` does not include untracked files.
4. Do not include `.git/`, `Game/.godot/`, `Builds/`, APKs, private extracted commercial assets, local `Docs/`, secrets, or keystore material.
5. Ask Neon for **W0 only**. Do not let it start W1 implementation until the revised spec and world layout have been reviewed.
6. Bring Neon's complete A–H response back for review. Then W1 can be authorized as a small, isolated implementation batch.

**Acceptance principle:** a visually impressive plan is not accepted merely because it looks good in a browser preview. It must fit the actual Godot architecture, match the Owner's room-to-court-to-corner pacing, pass deterministic geometry/safety tests, and remain within mobile constraints. Real rendering/performance and phone acceptance remain separate verification gates.
