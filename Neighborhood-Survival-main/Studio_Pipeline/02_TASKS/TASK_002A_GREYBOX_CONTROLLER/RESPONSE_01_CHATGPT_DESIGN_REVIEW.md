# EXTERNAL REVIEW RESPONSE — CHATGPT (REV-01)

- **Task ID**: `TASK_002A`
- **Handoff Revision Answered**: `REV-01` (`HANDOFF_01_CHATGPT_DESIGN_REVIEW.md`)
- **AI Agent**: `ChatGPT` (`Understand Game Vision (1)`)
- **Received / Recorded Date**: `2026-12-06T20:24:30+05:00`
- **Disposition**: `AI Recommendation` (Actions 1 & 2 — Git repo at `E:\NEIGHBORHOOD_SURVIVAL\` and clean Godot 4.3 GL Compatibility project inside `Game/` — explicitly authorized and executed by Owner; remaining specification/workflow proposals advance to Claude `SPECIFICATION` -> DeepSeek `INDEPENDENT_AUDIT` -> Owner approval).

---

## Verbatim ChatGPT Design & Architecture Review

TASK_002A — External Design & Architecture Review

Review complete
Ready for Claude's specification draft

My recommendation is to proceed with a clean Godot project, use GitHub Actions as the primary Android build route, and establish a small but extensible shared-controller interface.

The goal is to prevent architectural rework later without overengineering the first prototype.

### 1. Clean start vs. Drive skeleton
DECISION: Clean start approved
Do not block TASK_002A while searching Drive for Godot_Project_Skeleton.

The existing project inspection establishes that the referenced skeleton and scripts are not locally available. We have enough information to establish a fresh project.

Recommended structure:
E:\NEIGHBORHOOD_SURVIVAL\
│
├── .git\
├── .gitignore
├── Docs\                   [existing reference library]
├── Studio_Pipeline\
│
├── Game\
│   ├── project.godot
│   ├── export_presets.cfg
│   ├── scenes\
│   ├── scripts\
│   ├── resources\
│   ├── configuration\
│   └── tests\
│
├── Reports\
└── Builds\

Why Game/ rather than placing project.godot directly in the root?
- Docs/ contains 190 reference files that should not be scanned as game resources.
- Studio_Pipeline/ is development tooling, not runtime game content.
- It creates a clean boundary between the actual game and research materials.
- The Git repository still starts at the requested E:\NEIGHBORHOOD_SURVIVAL\ location.
Additional rules:
- Do not delete or relocate existing documents.
- Do not automatically import reference material into Godot.
- Do not commit commercial-game extraction materials or unknown assets to a remote repository.
- Ignore generated .godot/ cache, temporary exports and build outputs in Git.
- Commit the clean starter project and its documentation.
No dependency on an unavailable Drive skeleton is necessary.

### 2. APK export pipeline
DECISION: GitHub Actions primary
Given the 4 GB RAM CF-31 and missing local Android toolchain, I recommend this order:
- GitHub Actions: Primary (Repeatable remote Linux build; avoids local SDK/Gradle workload)
- Google Colab: Fallback (Existing Big Daddy workflow may be reusable, but needs verification)
- Local Windows export: Defer (SDK, JDK and templates are missing; avoid burdening the laptop)

GitHub Actions requirements:
Claude should design a reproducible build workflow pinned to:
- Godot 4.3 stable, matching the local editor.
- Matching Godot 4.3 Android export templates.
- OpenJDK 17.
- Android SDK Platform 34.
- Android Build Tools 34.0.0.
- Android Platform-Tools 34.0.0 or later.
- Command-line tools.
- The Godot 4.3-compatible NDK r23c and CMake 3.10.2.4988404, as specified in the versioned documentation.

The build should:
1. Check out the repository.
2. Install or retrieve the pinned Godot 4.3 editor and matching templates.
3. Configure Java and Android SDK paths.
4. Validate/import the project in headless mode.
5. Run the project smoke tests.
6. Export a debug-signed PRIVATE_DEV APK.
7. Upload the APK and build log as workflow artifacts.

Do not create or store a release keystore yet. TASK_002A only needs a private debug build.
Keep GitHub Actions builds manual (`workflow_dispatch`) or limited to meaningful commits within Free plan allowances (2,000 Linux min / 500 MB storage).
Colab fallback: must pass a clean end-to-end test using this exact Godot 4.3 project.
Important: Do not confuse a successful Windows Godot launch through ANGLE/D3D11 with successful Android rendering. The Tecno's actual Android graphics driver must be tested independently.

### 3. Shared-controller architecture guardrails (G5)
DECISION: One controller, separate responsibilities
Three distinct responsibilities:
A. Player.gd — movement and player state:
- Owns: Character physics/movement, grounded/airborne state, sprint/stamina foundation, movement action transitions, collision & basic interaction interfaces, current gameplay movement profile.
- Two separate state concepts:
  - Gameplay mode: `Exploration`, `Escape`, `Combat`, `Horror`
  - Locomotion/action state: `Idle`, `Moving`, `Sprinting`, `Airborne`, `Vaulting`, `Sliding`, `Dodging`, `Staggered`
- Minimum external interface: set gameplay mode, receive normalized movement intent, receive requested action, receive external movement constraints, receive damage/stagger events, expose current velocity/grounded state/current action, emit movement/action transition events.
- Must NOT directly handle screen touches, camera positioning, weapon inventory, zombie AI, mission progression, or chunk generation.

B. CameraRig.gd — camera behaviour:
- Independent of player physics; follow target & configurable follow offset, smooth position/rotation, separate exploration/escape/combat/horror camera profiles, camera-relative movement basis, look target/ray interface for later aiming, look-ahead for escape obstacles, pitch limits and collision avoidance.
- For TASK_002A, only basic follow and look-ahead functionality needs implementation.

C. TouchInput.gd — gesture recognition only:
- Left-half relative drag -> Movement/steering intent
- Right upward swipe -> Upward traversal/action request
- Right downward swipe -> Slide/roll request
- Right sideways swipe -> Dodge request
- Button press -> Explicit action request
- Track individual touch IDs, simultaneous left+right thumb support, one gesture = one action, clean release/reset, ignore gestures over UI controls, cancel on focus loss, configurable thresholds.
- Unresolved interface issue: preserve a separate camera-look input channel now (without stealing an action-reserved swipe gesture; final gesture mapping decided later).

Animation requirement: preserve replaceable `PlayerVisual` slot; request animations by role name (`Run`, `Vault`, `Slide`, `HitReact`, `Knockdown`), not hardcoded filenames.
Tuning requirement: all test values and thresholds live in central configuration.

### 4. Top three risks and acceptance-test improvements
1. Android build & headless test pipeline (Critical): fresh checkout must import/validate with no missing autoloads, unresolved identifiers (like prior `Tuning` error), or parse errors; headless validation passes before Android export; remote pipeline builds debug APK; installs & launches on real Tecno phone; build report logs engine/template/SDK/JDK versions, APK size, and error log.
2. Two-thumb input & camera ergonomics (High): mandatory 50-swipe test balanced across 4 directions while left thumb continuously steers; proportional left drag + neutral return; simultaneous two pointers; `>= 48 dp` main touch targets; camera jitter/wall-penetration/framing/escape look-ahead/rapid maneuver stability checks.
3. Real-device performance & graphics compatibility (High): verify actual device GL Compatibility rendering, 30 FPS target (`33.3 ms` frame-time reference: average, 95th percentile, worst frame time), 10-minute continuous session, thermal throttling, memory leak/crash check, scene reload stalls, resolution/aspect ratio, backgrounding pause/resume + input reset, and verify exact Tecno model & RAM.

### 5. Final handoff decisions for Claude
- Clean project start: Approved; Git root `E:\NEIGHBORHOOD_SURVIVAL\`, Godot project `E:\NEIGHBORHOOD_SURVIVAL\Game\`
- Android build: GitHub Actions primary, Colab verified fallback, defer local SDK/JDK
- Shared controller: One controller foundation, separate Gameplay Mode vs Locomotion State, independent CameraRig with profiles, independent TouchInput semantic gesture adapter + preserved camera-look channel, central tuning, primitive/replaceable `PlayerVisual` slot, role-based animation interface
- Scope: Primitives only; no complicated general-purpose action framework, no combat, no zombie AI, no chunk generation, no final animations in TASK_002A.
