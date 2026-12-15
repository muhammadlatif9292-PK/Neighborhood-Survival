# CC0 Sourcing & Validation Checklist (`Asset_Library/`)

> **Policy (`BUILD-1` & Engine Portability):** Keep `Game/` (`TASK_002A` & initial `TASK_002B` baseline) strictly on built-in Godot primitives (`AST-0001`) until `TECNO BG6` real-device benchmarks pass cleanly. All external CC0 / cleared assets land in engine-agnostic `Asset_Library/` first, retaining exact license evidence and normalized transforms (`1u = 1m`, `-Z` forward, `1.75 m` humanoid, GLB/PNG/48 kHz WAV) for zero-friction portability across Godot 4.3, Unity, and Unreal.

---

## 1. Cleared CC0 Candidate Sources (Initial Prototype Scope)

| Source | Primary Content | License Rule & Verification Warning |
|---|---|---|
| **Poly Haven** (`https://polyhaven.com/`) | PBR materials, 3D environment props, HDRIs | Published as **CC0**. Retain pack link & SHA-256 hash. Downscale textures (`<= 512 px` / `<= 1024 px` ORM/Albedo) for `TECNO BG6` Mali-G57 (`1.32 GiB` idle RAM). |
| **ambientCG** (`https://ambientcg.com/`) | Brick, concrete, asphalt, plaster, road PBR textures | Published **CC0 1.0**. Verify ORM packing (`AO / Roughness / Metallic`) and ETC2/ASTC compatibility in GL Compatibility. |
| **Kenney** (`https://kenney.nl/assets`) | Simple modular greybox-to-prototype props | Generally **CC0 public domain**. Still inspect included `License.txt` inside every downloaded archive before logging `CC0_VERIFIED`. |
| **Quaternius** (`https://quaternius.com/`) | Modular environments & humanoid characters | **WARNING — PER-PACK CHECK MANDATORY:** Older packs are CC0, while newer packs use the **Quaternius Asset License (QAL)**, which is **NOT CC0**. Only ingest packs whose included license explicitly confirms CC0. |

---

## 2. Two-Gate Admission Process (License Gate != Technical Gate)

Never assume a technically clean `.glb` is legally cleared, or a CC0 file is mobile-safe:

| Stage | Inspection Requirement |
|---|---|
| **1. Source** | Record exact creator, original download URL, download date, and original archive filename. |
| **2. License** | Verify explicit CC0 text / `License.txt`; copy proof into `Asset_Library/00_CLEARED_SOURCE/_LICENSES/` (never confuse QAL/CC-BY-NC/unknown with CC0). |
| **3. Integrity** | Compute SHA-256 hash of original archive and extracted normalized file. |
| **4. Preview** | Generate/attach contact sheet or render thumbnail before promotion. |
| **5. Geometry** | Verify `1u = 1m`, `-Z` forward, pivot at ground/origin, clean manifold mesh, mobile triangle count. |
| **6. Materials** | Single-pass Standard/ORM material count `<= 2` per prop (`no transparent overdraw layers`). |
| **7. Performance** | Resize mobile copies (`512x512` / `1024x1024`), ASTC/ETC2-clean UV borders. |
| **8. Rigging** | Shared humanoid skeleton (`SkeletonProfileHumanoid` / `Mixamo`-compatible bone names, T/A rest pose) + role-named clips (`Idle`, `Run`, `Vault`, `Slide`, `HitReact`, `Knockdown`). |
| **9. Collision** | Separate simple box/capsule/convex collision primitives (`>= 0.5 m` wall thickness rule); never mix render poly meshes as physics colliders. |
| **10. Conversion** | Keep original archive unmodified; export normalized `GLB/glTF 2.0` + `PNG` + `48 kHz WAV`. |
| **11. Import** | Clean headless test import into `Godot 4.3.stable` (`--headless --import`, zero errors). |
| **12. Device Test** | Measure delta FPS (`>= 30 fps` / `p95 <= 33.3 ms`) and static/PSS memory on `TECNO BG6` vs primitives baseline. |

---

## 3. Manifest Status Lifecycle (`Studio_Pipeline/03_ASSETS/ASSET_REGISTER.csv`)

Valid promotion states (aligned with ChatGPT evaluation & `BUILD-1`/`BUILD-2`):
1. `LICENSE_UNCLEAR` -> quarantined/blocked from `SHARE` or `Game/`
2. `CC0_VERIFIED` -> license evidence saved & SHA-256 logged
3. `TECHNICAL_REVIEW` -> geometry/materials/rigging/collision normalized in `Asset_Library/`
4. `IMPORT_PASSED` -> clean `Godot 4.3 --headless --import`
5. `DEVICE_PASSED` -> verified on `TECNO BG6` within Mali-G57 budgets (`<= 100` draw calls, `p95 <= 33.3 ms`) -> eligible for `Game/` visual slot swap
6. `REJECTED` -> fails legal, scale, or mobile budget gate

Recommended tracking fields to maintain per asset: `asset_id, asset_name, category, creator, source_url, downloaded_date, original_filename, sha256, license_name, license_version, license_evidence_path, rights_status, file_format, polycount, dimensions, scale, materials, texture_sizes, rig_type, animation_roles, collision_status, import_status, intended_use, performance_test, reviewer_notes`.
