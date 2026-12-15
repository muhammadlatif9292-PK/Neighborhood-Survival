# ENGINE PORTABILITY SPECIFICATION (GODOT 4 ↔ UNITY ↔ UNREAL ENGINE)

Every master asset stored in `Asset_Library/00_CLEARED_SOURCE/` MUST follow these engine-independent standards so moving or mirroring into **Godot 4.3**, **Unity**, or **Unreal Engine 5** requires zero manual re-rigging or re-scaling.

---

## 1. Scale & Coordinate Conventions
| Property | Master Standard (`Asset_Library/`) | Godot 4.3 Export | Unity Export | Unreal Engine Export |
| :--- | :--- | :--- | :--- | :--- |
| **Linear Unit** | **`1 unit = 1.0 meter`** | Native (`1u = 1m`) | Native (`1u = 1m`) | Scale `x100` (`1uu = 1cm`) on FBX import |
| **Humanoid Height** | **`~1.75 m`** (adult), kids proportional | Native | Native | `175 uu` on import |
| **Up / Forward Axis** | **Blender/glTF Master**: `+Y Up`, **`-Z Forward`** (or FBX Y-Up/-Z Forward) | Native glTF 2.0 (`+Y Up, -Z Forward`) | Bake axis / convert `+Z Forward` on import | FBX import axis convert (`+Z Up`) |
| **Pivot / Origin** | Character feet at `(0, 0, 0)`; props centered bottom at `(0, 0, 0)`; modular walls snapped on `0.5 m` / `1.0 m` grid | Same | Same | Same |

---

## 2. Formats by Asset Class
| Class | Master Format (Engine-Agnostic) | Godot Runtime (`Game/resources/`) | Notes |
| :--- | :--- | :--- | :--- |
| **3D Meshes & Rigs** | **`.glb` (glTF 2.0)** + **`.fbx`** (and `.blend` source) | `.glb` | `.glb` preserves PBR & skeletons cleanly in Godot; `.fbx` covers Unity/UE cleanly |
| **Animations** | Rigged **`.fbx` / `.glb`** on standard humanoid skeleton | `.glb` / Godot `AnimationLibrary` | Name clips by **Role**, never engine/pack hash (e.g., `Locomotion_Run.glb`, `Parkour_Vault_Low.glb`) |
| **Textures** | Lossless **`.png`** (1024px–2048px master, power-of-2) | Downscaled **`<= 512 px`** `.png` -> Godot ASTC/ETC2 VRAM import | Suffixes: `_albedo`, `_normal` (OpenGL +Y green channel master; flip G for DX if needed), `_roughness`, `_metallic`, `_ao` |
| **Audio** | **`48 kHz`, 16/24-bit Mono `.wav`** (voice/SFX) / Stereo `.wav` (music/ambience) | `.wav` (short SFX) / `.ogg` (long voice/ambience) | Always store 10s room tone & clean unclipped master `.wav` in `00_CLEARED_SOURCE/Audio/` |

---

## 3. Shared Humanoid Skeleton Standard (`BUILD-2` Rule 3 + `R3`)
All characters (Hero, Neighbor Kids, Zombies) map to one unified humanoid bone hierarchy compatible with **Godot `SkeletonProfileHumanoid`**, **Unity Humanoid Avatar**, and **Unreal IK Retargeter**:
- Required core bones: `Hips`, `Spine`, `Chest`, `UpperChest` (optional), `Neck`, `Head`, `LeftShoulder`..`LeftHand`, `RightShoulder`..`RightHand`, `LeftUpperLeg`..`LeftToes`, `RightUpperLeg`..`RightToes`.
- **Naming Convention**: Use **role-based clip names** across engines:
  - Locomotion: `Idle`, `Walk`, `Run`, `Sprint`, `Crouch_Idle`, `Crouch_Walk`
  - Traversal / Parkour: `Jump_Start`, `Jump_Loop`, `Land`, `Vault_Low`, `Vault_High`, `Slide`, `Dodge_Left`, `Dodge_Right`, `Dodge_Back`
  - Combat: `Melee_Light_01`, `Melee_Heavy_01`, `Parry`, `HitReact_Front/Back/Left/Right`, `Knockdown`, `GetUp`
  - Prayer & Kids: `Wudu_Tap`, `Tayammum`, `Pray_Qiyam`, `Pray_Ruku`, `Pray_Sujud`, `Pray_Jalsa`, `Kid_Wave`, `Kid_Panic`

---

## 4. Drive-to-Local Sync Policy (`T6`)
- **Keep in Google Drive**: Full multi-GB raw archives (`01_Mobile_APKs`, Sifu `.pak`, Free Fire / D-Day raw bundles, high-res `.blend` backups).
- **Pull Locally into `Asset_Library/` Only What Active Milestone Needs**:
  - `TASK_002A`: **ZERO** external assets (built-in Godot primitives only).
  - `TASK_002B+` / `TASK_003+`: Pull/source specific `CLEARED` CC0 kits (Kenney, Quaternius, Poly Haven) into `00_CLEARED_SOURCE/` or stage strictly private local prototype tests into `01_PRIVATE_PROTOTYPE/` without touching `00_CLEARED_SOURCE/` or `SHARE` builds.
