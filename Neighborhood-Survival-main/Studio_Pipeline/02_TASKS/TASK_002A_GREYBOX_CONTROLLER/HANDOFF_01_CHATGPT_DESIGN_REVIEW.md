# READY-TO-PASTE CHATGPT HANDOFF — TASK_002A (DESIGN REVIEW)

- **Task ID**: `TASK_002A`
- **Handoff Revision**: `REV-01`
- **Target AI Agent**: `ChatGPT` (`https://chatgpt.com/c/6b14f76d-83b4-83e8-a329-f2e04a94eeb6` — "Understand Game Vision (1)")
- **Current Task State**: `DESIGN_REVIEW`
- **Source Revision**: `UNTRACKED` (No `.git` repo or Godot project inside `E:\NEIGHBORHOOD_SURVIVAL\` yet)
- **Sent Status**: `NOT_SENT_AWAITING_AUTHORIZATION`

---

## COPY EVERYTHING BELOW THE LINE INTO CHATGPT

```markdown
Role: First External Design & Architecture Reviewer for Neighborhood Survival.
Quota Rule: Be concise and decisive (bullets/tables). Do NOT write GDScript code (Claude will write the Technical Brief after your review, DeepSeek will audit it, and Gemini 4 Neon will write the scripts).

### 1. Verified Project State (Local Inspection on 2026-12-06)
- **Repo / Project Root (`E:\NEIGHBORHOOD_SURVIVAL\`)**: Currently contains ONLY `Docs/` (190 reference files from Mirror's Edge, Phantom Blade Zero, Dying Light, Sifu) and the new `Studio_Pipeline/`. There is **NO `project.godot`**, **NO Godot scripts/scenes**, and **NO `.git` repository** yet.
- **Missing Referenced Assets**: `Godot_Project_Skeleton`, `Assets/Godot_Ready_Lite`, `GODOT_MASTER_GAMEPLAY_MATH.md`, `attack_token_manager.gd`, and `cover_snap_system.gd` referenced in prior chats do NOT exist on local disk (likely in Google Drive or older session).
- **Engine & CF-31 Hardware (Measured)**:
  - `Godot Engine v4.3.stable.official.77dcf97d8` is installed locally.
  - Laptop is `Panasonic CF-31JBGEF1M` (`i5-2520M`, `4 GB RAM`, `240 GB Kingston SSD`, `Intel HD Graphics 3000`, Win 10). Native OpenGL < 3.3, **verified** Godot 4.3 `gl_compatibility` runs locally via ANGLE (`OpenGL ES 3.0.0 / D3D11`).
- **Android Build Gap (Critical)**:
  - `adb.exe` is installed locally (0 phones currently connected), **BUT Godot 4.3 Android `export_templates`, JDK, Android SDK, and keystore are NOT installed locally**. Our sibling Godot 4.3 project (`Operation: Big Daddy`) staged a source zip for **Google Colab APK compilation**.
- **Previous Claude Run**: Claude started writing `Task 002a` inside its own remote container, hit a headless compile error (`Identifier not found: Tuning` in `tests/headless_test.gd`), and paused on free-tier quota until 10:50 PM. Nothing was delivered locally.

### 2. Relevant Approved Game Bible Rules (`v0.2` + Section 17)
- **Engine**: Godot 4.3, GL Compatibility renderer, GDScript (`TECH-1`). Target floor: Tecno Spark 2024 Android 13, 30 fps default (`TECH-2`).
- **Controls (`G3`)**: Left-half relative drag to steer; right-half directional swipes for actions; Fight button later when unlocked.
- **Shared Controller (`G5`)**: ONE third-person controller foundation shared across Exploration, Combat, Escape Run, and Indoor Horror.
- **Build & Replaceability (`BUILD-1`, `BUILD-2`)**:
  - Dual profiles (`PRIVATE_DEV` vs `SHARE` manifest check).
  - Visuals in `PlayerVisual` slot; role-named animations; primitive colliders (`>= 0.5 m` walls); central `tuning.json`; primitives only for `TASK_002A` (`NEXT-2`).

### 3. Objective for Your Design Review (`TASK_002A`)
Before Claude drafts the strict `TASK_002A` specification (and Gemini 4 Neon writes the GDScript), please review and decide:
1. **Clean Start vs Drive Skeleton**: Confirm initializing a clean Godot 4.3 project + `.git` repo directly inside `E:\NEIGHBORHOOD_SURVIVAL\` using primitives only (instead of blocking to search Drive for `Godot_Project_Skeleton`).
2. **APK Export Pipeline**: Given local Android SDK/JDK/export templates are missing and the CF-31 has 4 GB RAM, recommend the fastest reliable APK build path for Task 002a (e.g., Colab headless Godot 4.3 Android export pipeline, GitHub Actions Linux export, or installing local templates/SDK).
3. **Shared Controller Architecture Guardrails (`G5`)**: What minimal state/interface design must `Player.gd`, `CameraRig.gd`, and `TouchInput.gd` include right now in `TASK_002A` so later Escape Run (`G2/G6` wide steering + chunk pursuit), Combat (`G1/G12`), and Dark-House Horror (`S4/G10`) plug in cleanly without rewriting Task 002a?
4. **Top 3 Risks & Acceptance Tweaks**: Flag any missing test/ergonomic check for the Tecno Spark phone run (including the `50`-swipe test and camera behavior).

Keep your response crisp and structured for handoff to Claude's Specification step.
```


---
### Handoff Execution Log
- **Sent Status**: `SENT_BY_OWNER`
- **Response Saved As**: `RESPONSE_01_CHATGPT_DESIGN_REVIEW.md`
- **Disposition**: `AI Recommendation` (Actions 1 & 2 authorized/executed; specs move to Claude `SPECIFICATION`)
- **Next Action**: `Send HANDOFF_02_CLAUDE_SPECIFICATION.md to Claude after quota resets (22:50 PKT)`
