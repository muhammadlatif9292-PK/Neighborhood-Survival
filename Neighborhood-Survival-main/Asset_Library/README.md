# NEIGHBORHOOD SURVIVAL — ENGINE-AGNOSTIC MASTER ASSET LIBRARY

> **Purpose**: Keep all source 3D models, animations, textures, materials, audio, and UI art completely outside `Game/` (Godot 4.3) in standardized, engine-portable formats so future migrations or multi-engine workflows (Godot → Unity → Unreal Engine) require zero re-organization or asset hunting.

---

## Directory Layout & Strict Provenance Separation

```text
Asset_Library/
├── README.md                        (This guide)
├── 00_CLEARED_SOURCE/               (CC0, MIT, CC-BY w/ attribution, or Owner-created/recorded assets — safe for SHARE builds)
│   ├── Characters/                  (Base humanoid meshes + T/A-pose FBX/GLB)
│   ├── Animations/                  (Source FBX/GLB clips grouped by role: Locomotion, Parkour, Combat, Prayer, Kids)
│   ├── Environment/                 (Modular buildings, props, roads, clinic/shop kits)
│   ├── Textures_Materials/          (Master PNG/TGA PBR maps: albedo, normal, roughness, AO, metalness)
│   ├── Audio/                       (48 kHz mono/stereo master WAV: Pashto kid lines, SFX, ambience, adhan/recitation)
│   └── UI_Icons/                    (Master SVG/PNG HUD & menu icons)
├── 01_PRIVATE_PROTOTYPE/            (Local-only prototype placeholders; strictly excluded from Git & SHARE APKs per BUILD-1)
├── 02_QUARANTINE_RAW/               (Raw external/commercial rips & unsorted packs pending inspection or replacement)
└── 99_CONVERSION_PIPELINES/         (Engine-agnostic specs, Blender/Python export presets, bone maps, Drive sync scripts)
```

---

## How Assets Flow Into Any Engine (`Game/` Is Downstream Only)
1. **Master Storage First (`Asset_Library/`)**: Source `.blend`, `.fbx`, `.glb`, `.wav` (48 kHz), `.png`, `.svg` live here—never edited destructively inside an engine's cache folder.
2. **Register Before Import (`Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv`)**: Every asset gets a row with `rights_status` (`CLEARED`, `PRIVATE_ONLY`, or `UNKNOWN`), license file in `Studio_Pipeline/03_ASSETS/LICENSE_RECORDS/`, and replacement target.
3. **Engine Export (`Game/resources/`)**: Only engine-optimized copies (e.g., Godot `<= 512 px` textures, ASTC/ETC2-ready `.glb`, `.ogg`/`.wav`) are placed inside `Game/resources/` behind `BUILD-2` slot scenes (`PlayerVisual`, `ZombieVisual`, `PropVisual`).
4. **Git Protection**: `.gitignore` blocks `01_PRIVATE_PROTOTYPE/`, `02_QUARANTINE_RAW/`, and heavy raw binary formats inside `Asset_Library/` so commercial files or multi-hundred-MB binaries stay safely on local SSD + Google Drive (`T6`) while keeping specs/scripts versioned.
