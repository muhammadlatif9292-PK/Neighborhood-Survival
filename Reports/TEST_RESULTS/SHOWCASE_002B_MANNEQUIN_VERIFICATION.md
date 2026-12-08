# Showcase 002B CC0 Mannequin & World Styling Verification

- **Branch:** `showcase/002b-cc0-mannequin`
- **Base Commit:** `c1bf0dad014ecf258f8b108c555364f7bfd1397d` (clean Stage B `task/002b-escape-run-chunks` baseline; zero `TASK_003` commits inherited)
- **CI Build Commit:** `9f4c86fcad1ab409e6ed9be5a751723c2705df24` (workflow edit `748e5b33bde11f9eafdce8e31ff089f924032810`)
- **Isolation Status:** **STRICT ISOLATION VERIFIED** (`FROZEN_DIFF=[]` on `Game/scripts/player.gd`, `Game/scripts/touch_input.gd`, `Game/scripts/camera_rig.gd`, `Game/scripts/gameplay_router.gd`, `Game/scripts/main.gd`, `Game/scripts/debug_overlay.gd`, `Game/configuration/tuning.json`, `Game/chunks/*`, `Game/scripts/vault/*`, `Game/scripts/fight/*`, `Game/scenes/main.tscn`)

## CC0 Visual Assets Staged (`Game/assets/showcase/`)

Total verified showcase assets: `38` files, `16,982,527` bytes (`~16.20 MB`), accompanied by `CC0_Universal_Animation_Library_LICENSE.txt` and `CC0_PolyHaven_LICENSE.txt`:

1. **Player Character & Locomotion Rig:**
   - `Game/assets/showcase/mannequin/AnimationLibrary_Godot_Standard.gltf` (+ `.bin`, `.import`) — CC0 Quaternius Universal Animation Library.
   - Mounted as `MannequinRoot` inside `Player/PlayerVisual` (`rotation = Vector3(0.0, PI, 0.0)` to align GLTF `+Z` forward onto Player `-Z` forward), shadows disabled (`SHADOW_CASTING_SETTING_OFF`).
   - Placeholder `BodyMesh` and `ForwardMarker` preserved with `visible = false` to maintain full Stage A/B test compatibility.
   - Animation state bindings via `Player.locomotion_state_changed`:
     - `Idle` -> `Idle`
     - `Moving` -> `Walk` / `Jog_Fwd` (planar speed threshold `3.2 m/s`)
     - `Sprinting` -> `Sprint`
     - `Airborne` -> `Jump`
     - `Vaulting` -> `Jump_Start`
     - `Sliding` -> `Crouch_Idle`
     - `Dodging` -> `Roll`
     - `Staggered` -> `Hit_Chest`
2. **Environment & Prop Dressing (`ShowcaseWorldStyler` runtime swaps):**
   - `concrete_road_barrier_1k.gltf` & `concrete_road_barrier_02_1k.gltf` (PolyHaven CC0) -> `LowVaultBox`, single-mesh `Hazard_h*`, `CoverBox_*` (scaled cleanly to `CollisionShape3D` bounds; colliders untouched).
   - `Barrel_01_1k.gltf` (PolyHaven CC0) -> vertical stacks on `DodgePillar*` boxes.
   - `asphalt_02_{albedo,normal,roughness}.png` (PolyHaven CC0) -> world-triplanar `StandardMaterial3D` applied to `Floor`, `FloorMesh`, and `GroundMesh`.

## Automated Local Verification (`Godot v4.3.stable.official.77dcf97d8`)

| Check | Scope | Result |
|---|---|---|
| `res://tests/tuning_schema_test.gd` | Schema & tuning immutability | `30/30 passed (0 failed)`, `EXIT=0` |
| `res://tests/headless_test.gd` | Stage A/B controller, touch & 50-swipe harness | `65/65 passed (0 failed)`, `PERF_SUMMARY verdict=PASS`, `SWIPE_TEST_SUMMARY passed=50/50`, `EXIT=0` |
| `res://tests/test_chunk_run.gd` | Stage B chunk validator & 50-seed run stress | `46/46 passed (0 failed)`, `EXIT=0` |
| `res://tests/test_vault_sensor.gd` | Stage B vault sensor | `50/50 passed (0 failed)`, `EXIT=0` |
| `res://tests/test_player_vault.gd` | Stage B vault state execution | `21/21 passed (0 failed)`, `EXIT=0` |
| `res://tests/test_fight_gate.gd` | Stage B fight gate & arena safety | `35/35 passed (0 failed)`, `EXIT=0` |
| `res://tests/test_showcase_visuals.gd` | Showcase Mannequin, clips, orientations, shadows, runtime prop/road styling, zero orphans | `15/15 passed (0 failed)`, `EXIT=0` |
| **Total Test Assertions** | All 7 local Godot test suites | **`262/262 passed (0 failed)`** |
| ANGLE Scene Boots (`--rendering-driver opengl3`) | `main.tscn`, `chunk_lab.tscn`, `fight_test_arena.tscn` | All `EXIT=0` |
| `Studio_Pipeline/04_TESTING/verify_all_guards.py` | Showcase-scoped Guard 3 + Stage A/B Guards 1–9 | `ALL_LOCAL_REPO_GUARDS: PASS` |

## CI Deliverable (`GitHub Actions Run 48029011251` — `success`)
- **CI URL:** `https://github.com/muhammadlatif9292-PK/Neighborhood-Survival/actions/runs/48029011251`
- **Artifact:** `ns-showcase-mannequin-9f4c86fcad1ab409e6ed9be5a751723c2705df24`
- **Local Download:** `Builds/ns_showcase_mannequin_9f4c86f.apk` (`44,254,542` bytes / `42.20 MiB`)
- **SHA-256:** `3D7D00A4E931997543E46A7AFFA4F8CCEE40E9561C6E1B6B767FD530DCAD9BA1`
- **Manifest & Signing:** `com.neighborhood.survival.privatedev`, `arm64-v8a`, `apksigner` v1/v2/v3 verified (`Number of signers: 1`), `profile: SHOWCASE_CC0_MANNEQUIN`
- **Ubuntu CI Suites (`262/262 passed, 0 failed`):** `tuning_schema_test` (`30/30`), `headless_test` (`65/65`, `SWIPE_TEST_SUMMARY passed=50/50`), `test_chunk_run` (`46/46`), `test_vault_sensor` (`50/50`), `test_player_vault` (`21/21`), `test_fight_gate` (`35/35`), `test_showcase_visuals` (`15/15`).
- **Recommendation:** **Visual showcase APK ONLY** for Owner aesthetic preview after `TECNO BG6` greybox acceptance of `ns_private_dev_4fd3b36.apk`. **Do NOT merge `showcase/002b-cc0-mannequin` into `task/002b-escape-run-chunks` or `task/003-combat-foundation`** without profiling draw calls & VRAM on the real `TECNO BG6`.
