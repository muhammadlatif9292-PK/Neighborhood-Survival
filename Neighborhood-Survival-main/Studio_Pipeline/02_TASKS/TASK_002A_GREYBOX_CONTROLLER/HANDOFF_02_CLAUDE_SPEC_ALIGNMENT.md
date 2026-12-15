# READY-TO-SEND CLAUDE HANDOFF — TASK_002A DELTA SPECIFICATION (REV-03)

- **Task ID**: `TASK_002A`
- **Handoff Revision**: `REV-03` (Incorporates Claude's completed `ns_task002a_greybox.zip` + ChatGPT Design Review + Verified `TECNO BG6` ADB Profile)
- **Target AI Agent**: `Claude` (`https://claude.ai/chat/8b8ccf89-990d-493d-bc78-b3472166ef6b`)
- **Current Task State**: `SPECIFICATION`

---

```markdown
We downloaded `ns_task002a_greybox.zip` and verified locally in Godot 4.3 headless: **28 of 28 checks pass** (`Tuning` autoload loads `tuning.json`, two-thumb + 100 jittered swipes + 50-swipe harness pass). Great base!

Per our Multi-AI Studio workflow, **do NOT write GDScript code** now. Instead, produce a concise **Delta Specification (`TASK_002A` v2)** aligning that base with **ChatGPT's Design Review** and **verified phone telemetry** so **DeepSeek** can audit it and **Gemini** can implement the exact upgrades into our initialized Git repo (`E:\NEIGHBORHOOD_SURVIVAL\Game\`):

### Verified Facts & Deltas to Cover
1. **Initialized Repo & Paths**: Git root `E:\NEIGHBORHOOD_SURVIVAL\` (`main`), Godot 4.3 `GL Compatibility` project at `Game/` (`Game/configuration/tuning.json`, `Game/scenes/`, `Game/scripts/`, `Game/resources/`, `Game/tests/`). Keep `Docs/` (190 RE files) ignored & untouched.
2. **Verified Phone (`adb` on `TECNO BG6`, Spark Go 2024)**:
   - Android `13`, **`ro.config.low_ram = true`** (Go Edition), `Unisoc T606` (8 cores, `arm64-v8a`), `ARM Mali-G57` (`OpenGL ES 3.2`, hardware ASTC/ETC2).
   - Display: **`1612x720`** landscape (`720x1612`), **`320 dpi` (`2.0x` -> `48 dp = 96 px`)**, active `60 Hz` (`90 Hz` supported), **`80 px` (`40 dp`) punch-hole cutout**.
   - RAM: `3.68 GiB` total, **`1.32 GiB` idle available**.
3. **Required Architectural Upgrades (ChatGPT Review — Keep Primitives Only)**:
   - **`Player.gd`**: Separate **GameplayMode** (`Exploration`, `Escape`, `Combat`, `Horror`) from **LocomotionState** (`Idle`, `Moving`, `Sprinting`, `Airborne`, `Vaulting`, `Sliding`, `Dodging`, `Staggered`), plus clean external methods/signals (`set_gameplay_mode`, movement intent/constraint/stagger hooks, transition signals). No touch/camera/combat/chunk coupling.
   - **`CameraRig.gd`**: Add `CameraProfile` structure (`Exploration`, `Escape`, `Combat`, `Horror`), pitch limits, look-ray getter, and escape look-ahead baseline (implement follow + escape look-ahead only in 002a).
   - **`TouchInput.gd`**: Preserve an unclaimed **`camera_look`** intent channel (`Vector2` / signal, unused or debug-only in 002a), clear all active touches on focus-loss/background pause (`NOTIFICATION_APPLICATION_FOCUS_OUT` / `PAUSED`), and respect cutout/button `ignore_rects`.
   - **`DebugOverlay` & Display**: Base layout `1612x720` (or dynamic aspect scaling) with `DisplayServer.get_display_safe_area()` inset clearing the `80 px` cutout, `>= 96 px` (`48 dp`) touch buttons, and visible **`PRIVATE` watermark** (`BUILD-1`).
   - **`PerfLogger`**: Also surface `avg_ms`, `p95_ms`, and `max_ms` clearly (`33.3 ms` budget) for a `10`-minute continuous test + reload check.
   - **APK Pipeline (GitHub Actions Primary)**: Spec `.github/workflows/build_android_private_dev.yml` (manual `workflow_dispatch`, pinned Godot `4.3` stable + matching 4.3 templates + OpenJDK `17` + Android SDK `34` + Build Tools `34.0.0` + Platform-Tools `>=34.0.0` + NDK `r23c` + CMake `3.10.2.4988404`) + `Game/export_presets.cfg` (`PRIVATE_DEV` debug-signed `.private`, `*.json` filter, `arm64-v8a`; no release keystore).

Output strictly: (1) File manifest under `Game/` & `.github/workflows/`, (2) Exact API/signal/enum additions for `Player`, `CameraRig`, `TouchInput`, `Tuning`, `DebugOverlay`, (3) CI & `export_presets.cfg` spec, (4) Updated Acceptance Checklist (`<= 700 words`, zero code blocks).
```
