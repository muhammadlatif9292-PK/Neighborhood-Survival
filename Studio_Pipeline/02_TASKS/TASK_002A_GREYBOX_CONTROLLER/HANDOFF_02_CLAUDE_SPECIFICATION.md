# READY-TO-PASTE CLAUDE HANDOFF — TASK_002A (SPECIFICATION)

- **Task ID**: `TASK_002A`
- **Handoff Revision**: `REV-02`
- **Target AI Agent**: `Claude` (`https://claude.ai/chat/8b8ccf89-990d-493d-bc78-b3472166ef6b` — "Comparing planning discussions", Project `MUHALLA`)
- **Current Task State**: `SPECIFICATION`
- **Quota Note**: Send ONLY after Claude's free usage resets (`22:50` / 10:50 PM 2026-12-06).
- **Sent Status**: `NOT_SENT_AWAITING_AUTHORIZATION`

---

## COPY EVERYTHING BELOW THE LINE INTO CLAUDE

```markdown
Role: Project Planning & Specification Specialist for Neighborhood Survival.
Workflow Boundary: Do NOT write complete GDScript files or run bash builds in your container. Your job is ONLY to write the authoritative Technical Specification, GitHub Actions build spec, and Acceptance Criteria for TASK_002A. DeepSeek will audit your spec, and Gemini 4 Neon (Pro) will write all GDScript/scene files locally via Antigravity Hydrogen.

### 1. Verified Local State & Actions Completed (2026-12-06)
- Git repository initialized at `E:\NEIGHBORHOOD_SURVIVAL\` (`main` branch).
- `.gitignore` excludes `Game/.godot/`, `Builds/`, `*.apk`, `*.keystore`, and `Docs/` (190 commercial RE reference files remain safely local on disk, never committed to Git).
- Clean starter Godot 4.3 (`GL Compatibility`) project created and verified at `E:\NEIGHBORHOOD_SURVIVAL\Game\`:
  - `project.godot`, `icon.svg`, `scenes/main.tscn`, plus empty `scenes/`, `scripts/`, `resources/`, `configuration/`, `tests/` directories (and top-level `Reports/` and `Builds/`).
- **Verified Target Phone (`adb` live measurement on `109973341V002618`)**:
  - Model: `TECNO BG6` (`TECNO-BG6`, Spark Go 2024), Android `13` (SDK `33`), **`ro.config.low_ram = true`** (Android Go Edition).
  - SoC / GPU: `Unisoc T606` (`ums9230`, 8 cores, `arm64-v8a` + `armeabi-v7a`), `ARM Mali-G57` (`OpenGL ES 3.2 v1.r40p0`, hardware **ASTC** + `ETC2` supported).
  - Display: `720x1612` (`1612x720` landscape) at `320` dpi (`2.0x` scale -> `48 dp = 96 px`), active `60 Hz` (`90 Hz` supported), **`80 px` (`40 dp`) top display cutout** (side safe-area inset in landscape).
  - Memory / Storage: `MemTotal = 3,861,584 kB (~3.68 GiB)`, `MemAvailable = 1,384,028 kB (~1.32 GiB)` idle, `11 GB` free storage. (Because `low_ram=true`, keep target runtime memory tight and respect the `80 px` cutout margin).
- Note on your previous container run: it paused on quota after hitting `Compile Error: Identifier not found: Tuning` at `res://tests/headless_test.gd:44`. We are starting `TASK_002A` cleanly on disk from this spec so Gemini 4 Neon resolves `Tuning` cleanly from scratch.

### 2. ChatGPT External Design Review Summary (Input to Spec)
1. **Project Structure**: Clean start inside `Game/` approved (`Game/project.godot` isolated from `Docs/` and `Studio_Pipeline/`). Do not wait on Google Drive skeletons.
2. **Android Build Route**:
   - **Primary**: GitHub Actions Linux workflow (manual `workflow_dispatch` or key commits) pinned to Godot 4.3 stable + matching 4.3 export templates + OpenJDK 17 + Android SDK Platform 34 + Build Tools `34.0.0` + Platform-Tools `>= 34.0.0` + NDK `r23c` + CMake `3.10.2.4988404`, exporting a debug-signed `PRIVATE_DEV` APK (`BUILD-1` — no release keystore yet) and uploading APK + build log artifacts.
   - **Fallback**: Verified Google Colab export pipeline (deferred unless GitHub Actions hits a blocker).
   - **Local Windows export**: Deferred (no local Android SDK/JDK/templates on 4 GB CF-31).
3. **Shared Controller Architecture (`G5`)**:
   - `Player.gd`: Owns character physics/movement, sprint/stamina foundation, collision & transition interfaces. Must separate **Gameplay Mode** (`Exploration`, `Escape`, `Combat`, `Horror`) from **Locomotion/Action State** (`Idle`, `Moving`, `Sprinting`, `Airborne`, `Vaulting`, `Sliding`, `Dodging`, `Staggered`). Minimum API: set mode, accept normalized movement intent, requested action, external movement constraints, damage/stagger hooks, expose velocity/grounded/action state, emit transition signals. Must NOT touch touch UI, camera positioning, weapons, zombies, or chunks.
   - `CameraRig.gd`: Independent follow/smooth rig with profile architecture (`Exploration`, `Escape`, `Combat`, `Horror`), camera-relative movement basis, look target/ray hook, pitch limits, collision avoidance. TASK_002A implements follow + escape look-ahead baseline only.
   - `TouchInput.gd`: Pure gesture adapter. Left-half relative drag -> movement intent; right-half directional swipes (`up`/`down`/`left`/`right`) -> semantic action requests; button press -> explicit action; tracks touch pointer IDs for two thumbs; 1 gesture = 1 action; ignores UI control rects; resets cleanly on release/focus loss; desktop keyboard fallback; **preserve a separate camera-look intent channel** (unmapped or debug-only for now, never stealing action-reserved gestures).
   - **Replaceability (`BUILD-2`)**: `PlayerVisual` slot (primitive capsule + nose marker), role-named animation hook (`Run`, `Vault`, `Slide`, `HitReact`, `Knockdown`), central `Game/configuration/tuning.json` loaded by `Tuning` autoload (no scattered constants).
4. **Expanded Acceptance Additions**:
   - Clean checkout headless import + `headless_test.gd` passes with zero unresolved autoload/identifier errors (`Tuning` explicitly verified).
   - 50-swipe test (balanced across 4 directions while left thumb steers), proportional left-drag neutral return, `>= 48 dp` UI controls, camera wall-collision/jitter/look-ahead checks.
   - Android real-device verification on Tecno phone: verify exact model & RAM, Compatibility renderer runs on device GPU, 30 FPS (`33.3 ms` frame-time budget: avg, 95th percentile, max), 10-minute session check (thermal, memory growth, scene reload, background/resume input reset), debug APK report.

### 3. Requested Output Format (Strict — Spec Only, Zero Code)
Output the complete **`TASK_002A` Technical Specification** using these sections:
1. Exact directory/file manifest under `Game/` and `.github/workflows/` (aligned with `Game/configuration/`, `Game/resources/`, `Game/scenes/`, `Game/scripts/`, `Game/tests/`).
2. `Tuning` autoload & `tuning.json` key schema (initial `[TEST]` keys + how headless tests resolve `Tuning` cleanly).
3. Exact script contracts (`Player.gd`, `CameraRig.gd`, `TouchInput.gd`, `DebugOverlay`, `PerfLogger`, `SwipeTest`) — interfaces, signals, enums, states, and responsibilities only (NO GDScript implementations).
4. GitHub Actions `PRIVATE_DEV` APK build workflow specification (exact pinned tools, `export_presets.cfg` requirements, artifact outputs).
5. Headless & Tecno device Acceptance Checklist with pass/fail thresholds.
6. Explicit `OUT OF SCOPE` exclusions to protect against scope creep.
```
