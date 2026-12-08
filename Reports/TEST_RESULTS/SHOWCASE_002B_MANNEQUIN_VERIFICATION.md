# Showcase 002B CC0 Mannequin & World Styling Verification

- **Branch:** `showcase/002b-cc0-mannequin`
- **Base Commit:** `c1bf0dad014ecf258f8b108c555364f7bfd1397d` (clean Stage B `task/002b-escape-run-chunks` baseline; zero `TASK_003` commits inherited)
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

## Pending CI Deliverable
- Remote `showcase/002b-cc0-mannequin` CI APK (`Builds/ns_showcase_mannequin_<sha7>.apk`) via GitHub Actions `build_android_private_dev.yml`.
