# Draft Dependency Map: `TASK_003` — Core Combat & Encounter Arena Interfaces (`Track 4`)

> **Status:** `DRAFT_DEPENDENCY_MAP_ONLY` (Strictly documentation outside `Game/` per ChatGPT Track 4 guidance. Full API specification and implementation are **deferred** until `TASK_002A` merges and `TASK_002B` Stage B `FightGate` + `Player` vault interfaces stabilize. Preserves all `[OPEN]` Bible items including `G13` weapon/enemy/ammo roster).

---

## 1. Upstream Dependencies (`TASK_002A` + `TASK_002B`)

| Upstream Module | Exported Interface / Hook Required by `TASK_003` | Source Task |
|---|---|---|
| `Player` (`player.gd`) | `GameplayMode.COMBAT`, `apply_stagger(duration, impulse)`, `set_input_enabled()`, `locomotion_state_changed`, animation role hooks (`HitReact`, `Knockdown`) — keeping zero weapon/zombie refs inside core movement | `TASK_002A` |
| `CameraRig` (`camera_rig.gd`) | `ProfileId.COMBAT` (`fov = 62`, `distance = 3.8`), normalized `get_look_ray(max_distance)` for reticle aim target query | `TASK_002A` |
| `TouchInput` (`touch_input.gd`) | Reserved right-thumb gesture / action slots (`camera_look` + combat action buttons respecting `SafeAreaLayout` & `>= 96x96 px` targets) | `TASK_002A` |
| `FightGate` + `ArenaTransition` | Snapshots active `ChunkManager`/`RunDirector` run state, verifies eligibility, loads combat encounter arena, calls `notify_returned(&"WON" \| &"RETREAT" \| &"ABORT")` | `TASK_002B` (Stage B) |
| `SafetyTargetFilter` (`Track 2B`) | Central `PROTECTED_CAMEO` suppression check wired ahead of weapon aim, melee arcs, ballistic raycasts, and splash queries | `Track 2B` Contract |

---

## 2. Planned Sub-Modules for Future `TASK_003` Specification (Not Frozen Yet)

1. **Melee Attack Interface:** Role-named swing/combo states external to `Player` movement (`MeleeComponent` attached on player or router), emitting strike windows without embedding weapon logic inside `player.gd`.
2. **Firearm / Aim Interface:** Driven by `CameraRig.get_look_ray()` + `SafetyTargetFilter` (weapon lowers cleanly on protected cameos); consumes ammo counters strictly from `G13` (pending Owner decision).
3. **Unified Damage Event Bus:** `DamagePacket` (`amount`, `impulse`, `stagger_s`, `hit_point`, `hit_normal`, `source_kind`) dispatched to enemies or routed to `Player.apply_stagger()`.
4. **Impact Stack (`GAME_BIBLE G12`):** Hit-stop freeze micro-frames, directional hit reaction trigger (`HitReact` role anim), swapped-mesh damage states (no runtime dismemberment), pooled blood/impact decal ring buffer (`DecalPool`), limited ragdoll on defeat (`<= 2` active on Spark Go class), layered impact audio/haptics.
5. **Encounter Arena Lifecycle:** Single prebuilt greybox arena entry via `ArenaTransition`, clean spawn markers (`SpawnPoint_01..03`), `>= 0` zombie test archetype slot (`ZombieVisual` under `BUILD-2` with shared `SkeletonProfileHumanoid` & `6–10` `[TEST]` ceiling / halved anim updates `> 15 m`), full node cleanup + `0` orphans on return to escape run.
