# RESPONSE 03 — DEEPSEEK INDEPENDENT AUDIT (TASK_002A v2)

- **Source**: DeepSeek Web (`https://chat.deepseek.com/a/chat/s/9e6e0f31-2593-4888-a2de-9622d91a100f`), `DeepThink` enabled (`Thought for 11 seconds`)
- **Date Captured**: `2026-12-07`
- **Input Handoff**: `HANDOFF_03_DEEPSEEK_AUDIT.md` (auditing Claude `RESPONSE_02_CLAUDE_SPECIFICATION.md`)

---

## Verbatim DeepSeek Audit Output

(1) Audit Verdict: REVISE_SPEC

Claude's spec is 85% solid but contains redundant folder structures, a dangerous manual UI scaling math trap, and an over-restrictive CI check that will break future controller expansion.

(2) Omissions, Math Bugs & Contradictions

1. Redundant `Specs/` Folder: Claude proposes a new root `Specs/` folder. This directly contradicts our File-Based Handoff system. We already have `Studio_Pipeline/` (for tasks/decisions) and `Reports/` (for build logs). Reject `Specs/` to prevent context fragmentation.
2. `SafeAreaLayout` DPI Math Trap: `dp_to_viewport(dp) = dp * dpi/160 * viewport_h/window_h`. This manual math will double-scale buttons when Godot's stretch mode (`canvas_items` or `viewport`) is active, causing massive UI clipping on the Tecno Spark. Godot’s `Control` nodes handle DPI automatically via `custom_minimum_size` and anchors. Use anchors, not manual pixel math.
3. Over-Restrictive Player Grep: The CI grep forbidding `TouchInput` and `CameraRig` strings in `player.gd` is AI paranoia. While logic must be routed via `gameplay_router.gd`, the player script still needs basic node references (e.g., `@onready var camera = $CameraRig`). Over-restricting this will force a rewrite in 002b.
4. Hardcoded Escape Bounds: `+/-7.0 m corridor` in `MovementConstraint` is a static trap. Escape mode must derive its lateral bounds dynamically from the active chunk's geometry (e.g., `chunk.get_road_width()`), otherwise every generated level will be forced into a narrow 14m hallway.
5. Headless Autoload Safety: If `Tuning` and `Perf` are autoloads, running `SceneTree(-s)` tests can fail if they try to access `get_tree().current_scene` before a scene is loaded. Ensure they use `call_deferred` or standalone static methods for tests.

(3) Local Preflight / Verification Items
Before Antigravity implements, it must verify:
- DPI String: Run `adb shell wm size` and `adb shell wm density` on the Tecno BG6 to confirm Godot `DisplayServer.screen_get_dpi()` returns exactly 320. If it returns something else (like 160), the 48dp button constraint will be wrong.
- Export Package: Confirm Godot 4.3 accepts `.private` in `export_presets.cfg` without AAPT2 throwing a reserved keyword error. If it fails, switch to `.privatedev` immediately.
- Memory API: Confirm `OS.get_memory_info()` keys on Godot 4.3 Android Go return valid integers (not null) for `available` and `total`.
- NTFS Collision: Verify the case-collision fix (deleting `Game/docs/`) prevents Godot from generating a second `Docs` folder on Windows.

(4) Targeted Guardrails for Implementation
- UI Lock: `SafeAreaLayout.gd` must exclusively use `Control` anchors and `custom_minimum_size = Vector2(96, 96)` (48dp at 2x DPI). No manual `viewport_h/window_h` multiplications.
- Router Mandate: `Player.gd` must emit intents to `gameplay_router.gd`. The router decides if `camera_rig.gd` applies a look delta or if `touch_input.gd` clears states. Player cannot directly call camera functions.
- Dynamic Bounds: `MovementConstraint` must default to infinite (`0.0` to `0.0` means unlocked) and rely on physical primitive walls (`>= 0.5m`) for Arena/Exploration. Escape mode passes bounds as variables, never hardcoded floats.
- Autoload Pattern: Access `Tuning` and `Perf` via a singleton pattern (e.g., `Tuning.get_val("speed")`) that degrades gracefully to default variables if the autoload is missing during headless tests.

---

## Antigravity Hydrogen Coordinator Resolution (RejectingBlind Acceptance)

1. **Accepted Revision (`Specs/` rejected)**: Confirmed. All specs stay in `Studio_Pipeline/` and build reports in `Reports/`. Delete `Game/data/` and `Game/docs/` when integrating (avoiding NTFS case collision with ignored root `Docs/`).
2. **Resolved UI / DPI Hybrid Design**: Reconciled Claude's and DeepSeek's math. Rather than applying `viewport_h / window_h` multipliers inside a `viewport`-stretched root or double-scaling `Control`s, run **3D rendering inside a dedicated `SubViewportContainer` / `SubViewport`** scaled to the active `RES` preset (`[720, 576, 432, 324]`, keeping the exact verified approach in `ns_002a`) while keeping `DebugOverlay` on a root `CanvasLayer` at native window resolution (`1612x720` on `TECNO BG6`) inside `DisplayServer.get_display_safe_area()` using `Control` anchors and `custom_minimum_size >= dp_to_px(48)` (`>= 96x96 px` at `320 dpi`, or `max(96, dp * dpi / 160)` floor). That guarantees sharp 96+ px physical touch buttons at ALL `RES` presets with zero scaling distortion.
3. **Overruled DeepSeek Point 3 (`player.gd` decoupling)**: DeepSeek argued `@onready var camera = $CameraRig` should be allowed in `player.gd`. Antigravity overrules that finding to preserve ChatGPT's & Claude's decoupled `GameplayRouter` boundary: `player.gd` MUST NOT reference `TouchInput`, `CameraRig`, or `Camera3D` directly (`set_move_intent(intent, basis_yaw)` + signals only).
4. **Resolved Dynamic `ESCAPE` Bounds**: Accepted in spirit: `MovementConstraint` uses a configurable `use_lateral_bounds: bool = false` (and `lateral_min` / `lateral_max` variables initialized by `GameplayRouter` from `Tuning` defaults in `002a` and chunk width in later phases).
5. **Corrected Autoload Verification Fact (Locally Observed in Godot 4.3 `-s`)**: DeepSeek suggested bare `Tuning.get_val(...)` calls in tests; our local Godot 4.3 verification already proved `-s` (`SceneTree`) test runners fail to compile bare autoload names (`Identifier not found: Tuning`) before autoloads load. Implementation scripts MUST avoid touching `get_tree().current_scene` when null, and `tests/*.gd` (`extends SceneTree`) MUST look up autoloads dynamically via `root.get_node_or_null("Tuning")` and `root.get_node_or_null("Perf")` (verified 28/28 passing pattern).
