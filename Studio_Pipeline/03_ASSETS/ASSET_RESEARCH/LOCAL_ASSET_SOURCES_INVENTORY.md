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

## 4. Portability Readiness Notes (`Asset_Library/`)
- All future character/environment `.glb`/`.fbx` meshes, `.png` PBR sets (`Albedo`, `Normal`, `ORM`), and `48 kHz WAV` audio clips go into `Asset_Library/00_CLEARED_SOURCE/` using `1u = 1m`, `1.75 m` humanoid scale, `-Z` forward, `Mixamo`/`Humanoid` compatible bone naming before importing or converting into `Game/` (`Godot`), Unity, or Unreal.
