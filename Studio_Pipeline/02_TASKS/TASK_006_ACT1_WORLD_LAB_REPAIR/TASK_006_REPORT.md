# TASK_006 — Act 1 World Lab: Audit, Repair and Verification

ENGINE_CHECKS: 85

Status: **IMPLEMENTED + LOCALLY ENGINE-TESTED (Linux, Godot 4.3.stable.official.77dcf97d8, headless + software-GL render).**
Not CI-verified. Not device-accepted. Launch path NOT switched (see §6). TASK_006 is **not complete**.

## 0. Provenance (read first)
The supplied `Neighborhood-Survival-act1-lab-patched.zip` has no Git history and is a **pre-TASK_005A snapshot**
(its `headless_test.gd` has 65 checks, no `GUARD_7B`, no multi-owner ignore-rect registry). It must not be laid over
`task/005a-project-hardening @ 2c3af60`. Everything below is therefore delivered as an **additive overlay**: it
touches only Act 1 files (all untracked/new in the real repo except none of the nine TASK_005A files). All results
were produced on the snapshot; **re-run the commands in §4 after applying the overlay to `2c3af60`**.

## 1. What was wrong in the previous patch (all reproduced in the real engine)
| # | Defect | Evidence |
|---|---|---|
| 1 | **The world never built.** `PrologueBuilder._ready()` called `add_child()` on `GreyboxArena`, which is still iterating its children, so Godot rejected 180 calls (`Parent node is busy setting up children`). Result: no floors, walls, fan, HUD; Hamad in free-fall (`State AIRBORNE`). Exit code was still 0, which is why a static audit and a callback-only test could not see it. | boot log + render of the delivered patch |
| 2 | The old smoke test passed 14/15 on an empty void (player "moved", infected "moved", reveal callback invoked directly). | `test_act1_world_lab.gd` v1 |
| 3 | Even if built, the house was **not sealed** (kitchen/wudu unwalled), the exterior was one 68×108 m walkable grass field, doors and all furniture were non-solid, doors swung *toward* the approaching player, doorways were narrowed 15 cm by wall extensions. | flood-fill probe |
| 4 | The "concealed corner" concealed nothing: the road ran straight down the porch axis, and a straight sightline threaded every bend. | line-of-sight probe |
| 5 | Infected used collision layer 2 (`VaultLayers.PLAYER`) instead of the combat hostile layer 8; direct pursuit with no avoidance. | `combat_dummy.gd`, `vault_layers.gd` |
| 6 | Act 1 story panel overlapped the debug overlay; a PanelContainer used the default (blocking) mouse filter. | render, test 78 |
| 7 | Rig: feet sank/floated (no ground planting), head 0.40 m wide, stride unconstrained. | tests 13/26 |
| 8 | `verify_act1_world_lab_static.py` depended on `/mnt/data/...zip` (one AI sandbox). | file |
| 9 | Initial hypothesis "builder runs before Player creates PlayerVisual": **disproved**. `PlayerVisual` is scene-authored; no duplicate capsule existed. `_material()` fallback in the visual **does exist** and works (test 15). The real lifecycle bug was #1. | tests 10–15 |

## 2. What changed (files)
Modified: `Game/scripts/PrologueBuilder.gd` (rewritten), `act1_character_visual.gd` (rewritten), `act1_infected_adult.gd`
(rewritten), `act1_hud.gd` (panel moved, recursive input-ignore), `Game/tests/test_act1_world_lab.gd` (rewritten),
`Studio_Pipeline/04_TESTING/verify_act1_world_lab_static.py` (rewritten, portable), `ACT1_LAB_PATCH_NOTES.md` (superseded notice).
Added: `Game/tests/act1_world_analyzer.gd`, `Studio_Pipeline/04_TESTING/act1_protected_baseline.sha256`, this folder,
`Reports/ACT1_RENDER_EVIDENCE/*.png`. Unchanged: `act1_world_lab.tscn`, `act1_mouse_look.gd`.
**Protected files byte-identical to the snapshot** (manifest-verified): `project.godot`, `main.tscn`, `player.tscn`,
`main.gd`, `player.gd`, `camera_rig.gd`, `tuning.gd`, `prayer_schedule.json`. No `touch_input.gd`/`gameplay_router.gd`
change. No guard edited. No tuning key added.

Design of the repaired lab: world built on a **deferred call** after Main wiring; player parked (`PROCESS_MODE_DISABLED`)
until `world_built`. Sealed bedroom + attached wudu room, hall, living room, kitchen, foyer, porch; round court
(R=16.5 m, house fronts on the ring); connector = 9 m road (6 m carriageway + 2×1.5 m footpaths) between 7.5 m masonry
frontages with four right-angle bends and ≥17 m lateral offset between legs B and D; main avenue with wrecks confined
to parking bays. One-way reveal gate (arms only after the player has been south of it; fires only on northward
crossing; once). Infected: own `CharacterBody3D`, layer 8/mask 1, `SafetyEntityTag` HOSTILE, whisker avoidance, stuck
detection, and road-route following when it has no line of sight. First contact → existing `Player.apply_stagger()` +
stage `first_contact` + signal. Everything else in §5 is gated.

## 3. Interpretation used for "road must not be visible" (owner may overrule)
Verified by physics line-of-sight over **every reachable pre-gate cell × 12 yaws × 5 pitches (−60…+15°)** with the
spring arm shortened by real collisions (omnidirectional, so stricter than the camera frustum):
* main avenue, infected spawn: **never** visible before the reveal gate;
* connector beyond its first two bends (> 28 m of road): **not** visible from the house, porch or court;
* the **first lane stub is visible from the court** (it is the discoverable exit; an open round court cannot hide an
  opening). If the owner wants even the stub hidden, the mouth must move behind a building; say so and it is a
  layout task.

## 4. Verification actually run (Linux sandbox)
| Command | Result |
|---|---|
| `godot --headless --fixed-fps 60 --path Game -s res://tests/test_act1_world_lab.gd` | **85/85 passed, exit 0** |
| `python3 Studio_Pipeline/04_TESTING/verify_act1_world_lab_static.py` | **22/22 passed, exit 0** (text-level only) |
| existing CI steps (tuning 30, headless 65, chunk_run 46, vault_sensor 50, player_vault 21, fight_gate 35, safety_prayer 100, combat_foundation 42, **S8 combat_loop 61**) | **450/450, all exit 0**; 5 scene boot steps exit 0 |
| `verify_all_guards.py` (snapshot's pre-005A script; sandbox Git baseline = the supplied ZIP) | `ALL_LOCAL_REPO_GUARDS: PASS` |
| Mutation checks (reintroduced defects) | 4/4 caught: north-going walls dropped, gate firing on any direction, wreck in carriageway, bend-less connector |
| Lab as `run/main_scene` in a throw-away copy | boots, builds world (see §6) |
Engine test sections: lifecycle/single player/camera; rig and ground contact; doors; **real keyboard walk through real
doors, court and connector to the reveal gate**; flood-fill sealing/reachability/road widths/furniture collision;
visibility; real CameraRig poses; draw/light/material budget; gate direction + both road-edge crossings; infected
(layers, tag, animation, awareness range, shamble speed, wall/ground safety, route chase to the far court without
stalling, first-contact-once, stagger); touch/mouse/focus/HUD/jump/slide; three repeated boots (identical worlds, no orphan leak).
Dummy-renderer messages (`mesh_get_surface_count`) appear as in the existing suites; not suppressed, not investigated.

## 5. Not done — OPEN or owner-gated (nothing invented)
* Unarmed hand-to-hand set, damage/HP model, Escape Run hand-off (`ChunkManager`/`RunDirector` currently live only in
  `chunk_lab`; `main.gd` does not reference them), bandage recovery, child + Pashto audio, revolver beat, hollow pipe.
* Fajr compulsory vs skippable: **OPEN, untouched**. No prayer content, buff, timer or animation exists in Act 1.
* Weapon statistics, ammunition, durability: none.
* Interior camera: the approved rig parks the camera ~1 cm from a wall in small rooms (bedroom corner/south wall,
  hallway). It is never inside geometry and never closer than 0.9 m to the head at the sample poses, but framing is
  tight. A dedicated indoor profile needs a new tuning key (append-only guard) and an owner decision. Not done.
* Cleared CC0 rig (AST-0007 Mannequin, 46 animations) vs Guard 3 (no `.glb/.gltf/.png…` in `Game/`): this is a genuine
  conflict (the asset pipeline plans a BUILD-2 import; Guard 3 forbids it on pure-greybox branches). Not resolved by a
  loophole (e.g. converting to `.res`). Hamad uses the procedural rig; `Act1CharacterVisual` is the slot to replace once
  the owner approves lifting Guard 3 for that slot.

## 6. Launch path (honest status)
The default launch is **unchanged** (`run/main_scene = main.tscn`). Act 1 runs from the editor (open
`res://scenes/act1_world_lab.tscn`, F6) or `godot --path Game res://scenes/act1_world_lab.tscn`.
Making Act 1 the launched game needs one line in `Game/project.godot`:
`run/main_scene="res://scenes/act1_world_lab.tscn"` (`act1_launch_switch.patch`, tested in a copy; `main.tscn` stays
for regression, every existing test loads it by path). But `project.godot` is in GUARD_7's protected list, so applying it
needs a **narrow, owner-approved GUARD_7 exception with a replacement contract check** (the same pattern TASK_005A used
for `touch_input.gd`/`GUARD_7B`: only the `run/main_scene` line may differ). That is a project decision, so it is **not**
applied here. Android: the APK starts whatever `run/main_scene` names; after the switch no export change is needed.

## 7. Device / CI gates still owed
Android/Unisoc T606 frame time and thermals (no device; software GL timings here are meaningless); on-device touch
(headless root window is 64×64, so touch tests call the public `TouchInput.inject_event`, the same entry the engine's
`_input` uses; keyboard events do go through `Input.parse_input_event`); Ubuntu CI run of the new test
(`CI_STEP_ACT1.yml.snippet`); `verify_all_guards.py` of the real 2c3af60 tree.
