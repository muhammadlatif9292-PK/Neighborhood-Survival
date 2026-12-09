# MICRO-BATCH E (4 FILES) — SWIPE HARNESS, MAIN LEVEL & SCENES

Matching Batches A–D exact names/signals, output ONLY the **4 COMPLETE files** below (`zero ... placeholders`):

1. `### Game/scripts/swipe_test.gd` (`class_name SwipeTest extends Node`):
   - Guided 50-swipe harness (`balanced across UP, DOWN, LEFT, RIGHT` -> target `>= 47/50` while left thumb may steer simultaneously), connecting cleanly to `TouchInput.swipe` & `SafeAreaLayout`, writing `user://swipe_test.csv` (`trial, expected, actual, correct, latency_ms`) and summarizing exact pass count (`PASSED / TOTAL`). Avoids placing visual prompts inside ignore/cutout rects.

2. `### Game/scripts/main.gd` (`class_name Main extends Node`):
   - Wires the **Hybrid Layout**: finds/creates `SubViewportContainer` (`stretch = true`, full screen) -> `SubViewport` (`size` adjusted dynamically per `DebugOverlay.res_preset_changed`, default `576` maintaining `1612/720` aspect -> `1290x576`, `1612x720`, `967x432`, `725x324`), containing `WorldEnvironment` (procedural Sky/Environment, NO heavy shadows), `DirectionalLight3D`, primitive greybox arena (`StaticBody3D` + `BoxShape3D` / `BoxMesh` floor, `>= 0.5 m` thick walls, low vault box `0.9 m`, slide arch `1.2 m` clear underneath, dodge pillars, and open clear `±7 m` escape corridor aligned with `escape.half_width`), `Player` (`player.tscn`), and `CameraRig`.
   - Root UI/control children outside the scaled `SubViewport`: `TouchInput`, `GameplayRouter`, `SafeAreaLayout`, `DebugOverlay`, `SwipeTest`.
   - Handles `"log"` (`Perf.start_session()` / `stop_session()`), `"hit"` (`Player.apply_stagger()`), `"swipe"` (`SwipeTest.start_or_stop()`), and `"reload"` (`Perf.begin_reload_check(); get_tree().reload_current_scene()`). On `_ready()`, if `Perf` was waiting on a reload check, calls `Perf.finish_reload_check()`. Updates `Perf.set_context()` whenever mode/profile changes.

3. `### Game/scenes/player.tscn`:
   - Godot `4.3` `.tscn` text format (`load_steps=... format=3`): root `CharacterBody3D` named `Player` (`player.gd`), `CollisionShape3D` (`CapsuleShape3D` radius `0.35`, height `1.75`, centered `y = 0.875`), and `Node3D` named **`PlayerVisual`** (`BUILD-2` slot) holding primitive `MeshInstance3D` capsule (`CapsuleMesh`) + forward nose marker (`BoxMesh`).

4. `### Game/scenes/main.tscn`:
   - Godot `4.3` `.tscn` text format matching `main.gd` (`Main` root node with `main.gd`, `SubViewportContainer` -> `SubViewport` -> `World3D` + `Player` instance (`player.tscn`) + `CameraRig`, plus `TouchInput`, `GameplayRouter`, `SafeAreaLayout`, `DebugOverlay`, `SwipeTest`).

Output ONLY these 4 complete files now, then stop for Micro-Batch F.
