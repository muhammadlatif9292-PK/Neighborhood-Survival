# NEIGHBORHOOD SURVIVAL — TECHNICAL ARCHITECTURE

> **Status**: Verified Baseline as of `2026-12-06` — Git Repo & Clean Godot 4.3 Project Initialized (`E:\NEIGHBORHOOD_SURVIVAL\Game\`).

---

## 1. Verified Local Environment & Engine
| Component | Verified Value / Path | Status |
| :--- | :--- | :--- |
| **Project Root** | `E:\NEIGHBORHOOD_SURVIVAL\` | Active (`Docs/`, `Studio_Pipeline/`, `Game/`, `Reports/`, `Builds/`) |
| **Godot Project** | `E:\NEIGHBORHOOD_SURVIVAL\Game\project.godot` | **Initialized & Verified** (`Godot 4.3`, `GL Compatibility`, headless `--import`, `--quit`, and ANGLE `--rendering-driver opengl3 --quit` all exited `0`) |
| **Game Engine** | `Godot Engine v4.3.stable.official.77dcf97d8` (`E:\REVERSE ENGINEERING\04_TOOLS_ENGINE\Godot_v4.3-stable_win64.exe` & `_console.exe`) | Verified installed & executable |
| **Renderer** | `gl_compatibility` (GL Compatibility) | Verified running on CF-31 Intel HD 3000 via ANGLE (`OpenGL ES 3.0.0 / D3D11 vs_4_1 ps_4_1`) |
| **Scripting Language** | GDScript (Godot 4.3 typed GDScript 2.0) | Approved (`TECH-1`; avoids experimental C# Android export) |
| **Development PC** | `Panasonic Corporation CF-31JBGEF1M`, `Intel Core i5-2520M @ 2.50GHz` (2C/4T), `3.89 GB (4 GB)` RAM, `Intel HD Graphics 3000`, `KINGSTON SUV400S37240G` 223.57 GB SSD, `Windows 10 Home 10.0.19045` | Verified via CIM + Godot log |
| **Disk Space** | `C:` 97.96 GB free; `E:` 66.52 GB free | Verified |
| **Version Control** | Git `2.55.0.windows.3` (`E:\NEIGHBORHOOD_SURVIVAL\.git\`, branch `main`) | **Initialized** (`.gitignore` excludes `Game/.godot/`, `Builds/*`, `Docs/`, APKs, keystores) |
| **Android Tools (`adb`)** | `E:\tools\platform-tools\adb.exe` installed; **`TECNO BG6` (`109973341V002618`) verified** | Android 13 (SDK 33, `low_ram=true`), Unisoc T606, Mali-G57 GLES 3.2 (ASTC), `720x1612` @ `320` dpi (`80 px` cutout), `3.68 GiB` RAM (`1.32 GiB` idle avail) |
| **Android APK Export** | **MISSING LOCALLY** (`export_templates` empty; no local JDK/SDK) | **Primary Route Recommended (ChatGPT)**: GitHub Actions Linux build (pinned Godot 4.3, OpenJDK 17, SDK 34, Build Tools 34.0.0, NDK r23c, CMake 3.10.2.4988404); **Fallback**: Colab |

---

## 2. Sibling Reference Toolchain (Read-Only Inspection)
- `E:\OPERATION_BIG_DADDY\godot_project\` shows the Owner's verified working Godot 4.3 `gl_compatibility` Android preset (`export_presets.cfg`, `etc2_astc=true`, `msaa_3d=0`, `emulate_touch_from_mouse=true`), and `docs/MASTER_TRACKER.md` confirms APKs were packaged via **Google Colab** (`colab_staging/OBD_Android_Source.zip`).
- `E:\NEIGHBORHOOD_SURVIVAL\Docs\` contains reference math/schemas (`MirrorsEdge_Parkour_Logic.md` + 184 `.cs` files, `PhantomBlade_USMAP_Schema.md`, `PhantomBlade_Parry_Schema.json`, `DyingLight_Movement_Math.md`, `Sifu_Mod_Inventory.md`, `NEIGHBORHOOD_SURVIVAL_Colab_Pipeline.ipynb`).

---

## 3. Mandatory Project Architecture (`BUILD-1` & `BUILD-2`)

### A. Dual Build Profiles (`BUILD-1`)
1. **`PRIVATE_DEV`**:
   - Package ID ends in `.private` (e.g., `com.neighborhoodsurvival.game.private`).
   - Displays a visible `PRIVATE` watermark on screen.
   - Permits `PRIVATE_ONLY` placeholder assets strictly for the Owner's local phone testing.
2. **`SHARE`**:
   - Pre-export validator inspects every referenced `.glb`, `.obj`, `.png`, `.ogg`, `.wav`, `.gd`, `.tscn`, `.tres` against `Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv` (or repo `ASSET_MANIFEST.csv`).
   - **Hard-fails build** if any included asset is not `rights_status == CLEARED`.
   - Only `SHARE` APKs may ever leave the Owner's phone.

### B. 7 Replaceability Rules (`BUILD-2`)
1. **Visual Slot Pattern**: Player, zombies, kids, and props wrap visuals inside dedicated child slot nodes (`PlayerVisual`, `ZombieVisual`, `PropVisual`). Movement/combat scripts NEVER query mesh names or mesh children.
2. **Role-Named Animations**: Animation requests use abstract role strings (`Idle`, `Walk`, `Run`, `Sprint`, `Jump`, `Vault`, `Slide`, `DodgeLeft`, `DodgeRight`, `HitReact`, `Knockdown`, `Pray`) mapped in one animation table/player.
3. **Single Humanoid Bone Map**: All rigged characters target Godot's `SkeletonProfileHumanoid` standard.
4. **Strict World Scale**: `1 Godot unit = 1 meter`. Default humanoid height `~1.75 m` (`radius ~0.35 m`), normalized at import.
5. **Mesh-Independent Colliders**: Gameplay physics uses primitive `CapsuleShape3D` / `BoxShape3D` shapes only (walls `>= 0.5 m` thick to prevent high-speed tunneling).
6. **Central Data-Driven Tuning (`res://data/tuning.json`)**: All movement speeds, gravity, jump velocities, coyote time, buffer windows, swipe thresholds, camera distances, and hit windows live in `tuning.json` loaded by a registered `Tuning` autoload singleton—with source provenance notes—never hard-coded anonymously inside behavior logic.
7. **Asset Register Discipline**: Every asset has a tracked row before import.

---

## 4. Initialized Project Layout & Task 002a Planned Additions
```text
E:\NEIGHBORHOOD_SURVIVAL\
├── .git\                      (Initialized 2026-12-06, main branch)
├── .gitignore                 (Excludes Game/.godot/, Builds/*, APKs, keystores, Docs/, heavy Asset_Library binaries)
├── Asset_Library\             (Engine-agnostic master library: 00_CLEARED_SOURCE, 01_PRIVATE_PROTOTYPE, 02_QUARANTINE_RAW, 99_CONVERSION_PIPELINES)
├── Docs\                      (Existing 190 reference files — preserved intact locally, ignored by Git)
├── Studio_Pipeline\           (Multi-AI orchestration & memory — active)
├── Reports\                   (Build & verification report outputs)
├── Builds\                    (Local APK staging — gitignored)
└── Game\                      (Godot 4.3 GL Compatibility root — res://)
    ├── project.godot          (Initialized & verified; Tuning autoload to be added in Task 002a)
    ├── icon.svg               (Initialized placeholder)
    ├── scenes\
    │   └── main.tscn          (Initialized minimal root scene; expanded in Task 002a)
    ├── scripts\               (To be populated in Task 002a: player/, camera/, input/, autoload/, debug/)
    ├── resources\             (Starter dir created)
    ├── configuration\         (Target dir for tuning.json)
    └── tests\                 (Target dir for headless_test.gd)
```
> **Shared Controller Separation (ChatGPT Design Review — Pending Spec/Audit)**:
> - `Player.gd`: Physics/movement, stamina/action transitions, dual states (**Gameplay Mode** vs **Locomotion/Action State**); decoupled from raw touch, camera math, weapons, zombies, chunks.
> - `CameraRig.gd`: Independent follow/smooth rig with profile hooks (`Exploration`, `Escape`, `Combat`, `Horror`) + look-ahead.
> - `TouchInput.gd`: Pure semantic gesture adapter (pointer tracking, left drag, right swipes, UI rect exclusion, focus-loss reset, keyboard fallback, **preserved camera-look intent channel**).
>
> **Note on Claude's Incomplete Draft**: In `Page 3` (Claude Msg 26), Claude attempted to prototype `ns_002a` inside its remote container and hit `SCRIPT ERROR: Compile Error: Identifier not found: Tuning` at `tests/headless_test.gd:44`. Gemini 4 Neon must resolve `Tuning` cleanly and verify headless tests from a fresh checkout during `IMPLEMENTATION`.
