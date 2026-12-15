# LOCAL & EXTERNAL ASSET SOURCES INVENTORY (READ-ONLY CATALOG)

> **Policy (`BUILD-1` & `TASK_002A` Gate)**: `TASK_002A` uses strictly Godot built-in primitives (`AST-0001`). Do NOT copy commercial extracts or external media into `Game/` until cleared and gated per phase. Tracked masters belong in `Asset_Library/` (outside `Game/`) for clean portability across Godot 4, Unity, and Unreal (`99_CONVERSION_PIPELINES/ENGINE_PORTABILITY_SPEC.md`).

## 1. Local `E:\HORROR\public\assets\` (Observed `2026-12-07`)
- **Audio** (`mp3`, candidate indoor horror placeholders — verify license/convert to 48 kHz `.wav`/`.ogg` into `Asset_Library/` before use):
  - `ambient_ward.mp3` (`241,674` bytes)
  - `entity_drone.mp3` (`63,892` bytes)
  - `footsteps_debris.mp3` (`161,418` bytes)
  - `footstep_loop.mp3` (`56,970` bytes)
- **Textures** (`webp`, PBR triples `diffuse` / `normal` / `roughness` — verify license/ASTC compatibility for indoor horror phase):
  - `ceiling_stain_{diffuse,normal,roughness}.webp`
  - `door_metal_{diffuse,normal,roughness}.webp`
  - `floor_tile_{diffuse,normal,roughness}.webp`
  - `wall_ward_{diffuse,normal,roughness}.webp`
- **Video** (`mp4`):
  - `cctv_loop.mp4`, `menu_bg.mp4`

## 2. Local `E:\UPLOAD_TO_DRIVE\` (`PRIVATE_ONLY` Quarantine / Colab Extraction Pool)
- `01_Mobile_APKs/`: `JazzGame_0.0.4993.xapk`, `PowerSpider_17.2.xapk` (strictly `PRIVATE_ONLY` / Colab research only; never in Git or `SHARE`).
- `02_Sifu_Combat_Mods/`: Sifu archives & unpacked `.pak`/`.sig` (`Sifudoka Moveset`, `Sifun Camera`, `Sifun Combat`, `Sifu Vortex Extension`).
- `03_UE5_Blueprints/`: `ProjectPBZ-5.7.4-302256-full.usmap` archive + `.usmap`.
- `04_Custom_Characters/`: Staging folder (`README.txt`: *"Place Avaturn / Mixamo custom character .glb or .fbx models here later"* -> route cleaned characters into `Asset_Library/00_CLEARED_SOURCE/Characters/` once approved in Milestone 02+).
- `05_Reference_Scripts/`: `DyingLightGame.c`, `DyingLight_Movement_Math.md`, `MirrorsEdge_Parkour_CS.zip`, `MirrorsEdge_Parkour_Logic.md`, `PhantomBlade_Parry_Schema.json`, `PhantomBlade_USMAP_Schema.md`, `Sifu_Mod_Inventory.md` (already mirrored in ignored `E:\NEIGHBORHOOD_SURVIVAL\Docs\`).
- `NEIGHBORHOOD_SURVIVAL_Colab_Pipeline.ipynb`: Existing Google Colab reference pipeline.

## 3. Sibling Local Reference Project (`E:\OPERATION_BIG_DADDY\`)
- Verified Godot 4.3 Android export syntax example in `E:\OPERATION_BIG_DADDY\godot_project\export_presets.cfg` (`gradle_build/use_gradle_build=false`, `architectures/arm64-v8a=true`, `package/signed=true`), plus `docs/MASTER_TRACKER.md` and `colab_staging/` archives (separate project, reference pattern only).

## 4. Portability Readiness Notes & Cloud/Cleared Inventory (Updated `2026-12-08`)
- **`Asset_Library/00_CLEARED_SOURCE/` (`CC0_VERIFIED`, Tracked & Ready for Milestone 02+ Slot Swaps)**:
  - **Temporary Rigged CC0 Humanoid + Animation Library (`AST-0007`)**: `Animations/Universal_Animation_Library_CC0/AnimationLibrary_Godot_Standard.gltf` + `.bin` (`1.83 m` `Mannequin` rigged mesh, `13,743 tris`, `46` Godot-standard loops/clips: `Idle_Loop`, `Jog_Fwd_Loop`, `Sprint_Loop`, `Crouch_*`, `Jump_*`, `Roll`, `Fixing_Kneeling`, `Hit_Chest`, `Hit_Head`, `Death01`, `Punch_*`, `Pistol_*`).
  - **Secondary CC0 Character (`AST-0008`)**: `Characters/Godot_Robot_CC0/3DGodotRobot.glb` (`1.74 m`, `6,072 tris`, `20` animations).
  - **Roads & Props (`AST-0009`, `AST-0010`)**: `PolyHaven_Roads_CC0` (`asphalt_02`, `concrete_floor_02` 1k PNG triples) + `PolyHaven_Street_Props_CC0` (`concrete_road_barrier`, `concrete_road_barrier_02`, `Barrel_01`, `covered_car`).
  - **Audio SFX (`AST-0011`)**: `Audio/CC0_Essential_SFX/` (`32` `.ogg`/`.wav` clips for footsteps, concrete impacts, whooshes, doors, HUD clicks + `CC0_Audio_LICENSE.txt` and per-pack Kenney `License.txt`).
- **`Asset_Library/01_PRIVATE_PROTOTYPE/` (`.gitignore`d `PRIVATE_ONLY`, Synced from Google Drive `2026-12-08`)**:
  - `JazzGame_Parkour_Lite.zip` (`18.7 MB`, `40` entries), `CoverFire_Combat_Lite.zip` (`26.3 MB`, `129` entries), `PowerSpider_Hero_Lite.zip` (`51.9 MB`, `237` entries), `Godot_Project_Skeleton.zip` (`1,663 B`: `attack_token_manager.gd`, `cover_snap_system.gd`).
- **Google Drive Reference Docs Synced to `.gitignore`d `Docs/`**:
  - `GODOT_MASTER_GAMEPLAY_MATH.md`, `ANIMATION_AND_FBX_MAP.md`, `FF_MOVEMENT_MATH.json`, `CoverFire_Mechanics.md`, `Sifu_Combat_Data.md`, `MASTER_ASSET_MANIFEST.md`, `README_CHARACTERS_AVATURN_MIXAMO.txt`, `README_ENVIRONMENT_CC0.txt`, `FREEFIRE_AUDIO_AND_MESHES_LOCATION.txt`.
- **Local Horror Draft Mesh (`C:\Users\USER\Downloads\entity5.glb`, `AST-0017`)**: `1.25 MB`, `3` unrigged `Shroud_*` meshes (`QUARANTINED` pending rigging & clearance).
- **Target Conventions (`Asset_Library/`)**: `1u = 1m`, `1.75–1.83 m` humanoid scale, `-Z` forward, `Mixamo`/`Humanoid` bone naming (`99_CONVERSION_PIPELINES/ENGINE_PORTABILITY_SPEC.md`).
