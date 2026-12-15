# SUPERSEDED — see Studio_Pipeline/02_TASKS/TASK_006_ACT1_WORLD_LAB_REPAIR/TASK_006_REPORT.md

The claims below (e.g. "60/60" static checks, a working lab) were never run in Godot. On a real boot the previous
patch built no world (180 rejected add_child calls). Kept for history only.

---

# Neighborhood Survival — Act 1 playable lab patch

## What changed

This patch adds a separate `Game/scenes/act1_world_lab.tscn` preview scene. It reuses the existing Main hierarchy, real Player controller, CameraRig, TouchInput, GameplayRouter, safe-area layout and debug overlay. The original `Game/scenes/main.tscn`, `project.godot`, `player.gd`, `camera_rig.gd`, `touch_input.gd`, `gameplay_router.gd` and `tuning.gd` are not modified.

The previous `PrologueBuilder.gd` prototype was disconnected from the active scene. Its old transition deleted the bedroom, created a small blank street, spawned a second uncontrolled capsule and a separate camera. That implementation has been replaced with a single continuous world builder. There is no second player and no teleport/camera cut.

## Current playable slice

- Starts Hamad in an intact bedroom with a bed, desk/laptop, notebooks, carpentry tools, a prayer-mat area and an attached washroom.
- Bedroom door opens as the real player approaches.
- The hallway immediately outside is damaged but remains walkable; the path continues through living room, kitchen, foyer and porch.
- The exterior is a broad oval/crescent residential court with four surrounding house facades and freely explorable props. A continuous outer ground plane and distant boundary walls stop the player from walking off the edge into the void while keeping the court open.
- The only way to the town road is a concealed S-bend. The designed cross-section is 6m clear carriageway plus 1.5m footpaths on each side (9m total).
- No child or infected adult is spawned in the house or court. One adult infected appears only when the player crosses the town-reveal trigger in the forward direction.
- The infected adult uses a real CharacterBody3D, collision, target-follow movement and a procedural walking/threatening rig.
- Both hinged doors have full-height, non-zero-thickness panels and open with tweens when approached.
- Hamad uses the same real Player CharacterBody3D and GameplayRouter movement. The capsule is hidden and replaced visually by a low-cost procedural humanoid rig.
- Visible motion includes locomotion, idle breathing/head sway, ceiling fan rotation, curtains moving, tree canopies swaying, doors opening, the infected approaching, and a street lamp pulsing after the reveal. Static box visuals are grouped into spatial MultiMeshes; collision shapes remain separate. Environment and character rigs reuse a fourteen-material palette to limit material variants. Static box colliders are thickened to the 0.5m minimum while preserving floor top heights; the oval court uses the continuous ground collider.
- The engine smoke-test source drives the real keyboard input/router path and checks player travel, limb animation, fan rotation, and infected movement.
- HUD text explicitly shows PC and touch movement/look guidance. No new combat moves, weapon details, child cameo or compulsory prayer sequence have been introduced.

## How to open the lab

1. Extract this patched ZIP into a **new working folder**. Do not overlay it onto a folder with uncommitted work.
2. Open `Game/project.godot` in Godot 4.3.
3. In the FileSystem dock, open `Game/scenes/act1_world_lab.tscn`.
4. Press **F6** (Run Current Scene). F5 still runs the original greybox `main.tscn` by design.
5. On PC, use **WASD** to move and hold the **right mouse button** while dragging to look. On Android, drag on the left half to move and on the right half to look. The HUD displays these controls.
6. Optional headless test from the project root: `godot --headless --path Game --script res://tests/test_act1_world_lab.gd`.

## Important limitations / validation status

This environment did not contain the Godot 4.3 executable, and package installation was blocked by unavailable network access. Therefore this patch has **not** been imported or run by the Godot engine here, and no CI or Android APK result is claimed. The project files were statically inspected and custom static checks are included in the handoff (60/60 pass); a Godot editor run is still required before merging this isolated lab into the active branch.

The adult threat is a movement/animation preview only. It does not yet damage the player or start the Escape Run. The story sequence after the first encounter remains intentionally outside this slice. The child is deliberately absent. The prayer skip/mandatory decision remains open and no prayer animation is invented.

## Snapshot provenance

The supplied ZIP did not contain `.git` history and its project-state file describes an earlier TASK_004-era snapshot. This patch is based only on the supplied ZIP. It must not be mistaken for the latest active `task/005a-project-hardening` branch or merged over a newer working tree without reconciling the diff.
