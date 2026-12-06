# NEIGHBORHOOD SURVIVAL — PERFORMANCE TARGETS & HARDWARE CONSTRAINTS

> **Mandatory Rule (`T8`)**: All numbers below marked `[TEST]` are starting budgets to validate and tune on the actual Tecno phone. Never treat assumed estimates as verified benchmarks.

---

## 1. Verified Development Machine (CF-31 MK2)
- **Model**: `Panasonic Corporation CF-31JBGEF1M`
- **CPU**: `Intel Core i5-2520M @ 2.50GHz` (2 physical cores / 4 threads)
- **RAM**: `4 GB` (`4,177,821,696` bytes; observed free physical RAM as low as `~150 MB` when browser tabs are open)
- **GPU**: `Intel HD Graphics 3000` (Driver `9.17.10.4459`; runs Godot 4.3 `gl_compatibility` via ANGLE D3D11 OpenGL ES 3.0.0)
- **Storage**: `223.57 GB` Kingston SATA SSD (`C:` 97.96 GB free, `E:` 66.52 GB free)
- **Operational Impact**:
  - Keep Godot scenes modular and texture imports compact (`<= 512 px`).
  - Run automated Godot logic/input checks headless (`Godot_v4.3-stable_win64_console.exe --headless`).
  - Close unneeded browser tabs before opening full Godot Editor; offload heavy asset conversion/extraction to Google Colab.

---

## 2. Target Device Baseline (Low-Tier Performance Floor)
- **Reported Device**: Tecno Spark (2024), Android 13 (`Spark Go 2024` presumed per `TECH-1` — **pending `adb` verification**)
- **Assumed Class Hardware (`[UNVERIFIED UNTIL ADB CHECK]`)**: Unisoc T606 (2x A75 + 6x A55 @ 1.6 GHz), Mali-G57 MP1, 3–4 GB RAM, 720x1612 display, Android 13 Go Edition.

### Starting Mobile Budgets (`[TEST]` — `TECH-2` & Decision Sheet Sec 12)
| Subsystem | Low Preset Floor (Spark Go Class) | Optional High Preset (Later) | Measurement / Telemetry Source |
| :--- | :--- | :--- | :--- |
| **Renderer** | `gl_compatibility` (`ETC2/ASTC` VRAM compression, `MSAA = 0`) | Tested later | `project.godot` |
| **Frame Rate** | `30 fps` default (`33.3 ms` frame budget) | `60 fps` toggle (`16.6 ms`) | `Performance.TIME_FPS`, `perf.csv` |
| **Base Resolution** | `720p` (with base-res scaling option, e.g. `540p`/`720p`) | Native `720p` | Viewport / render scale setting |
| **Lighting & Shadows** | Baked/ambient lighting + fog; NO expensive real-time shadows; blob shadows | Tested later | Draw calls & GPU frame time |
| **Active Zombies** | `6–10` concurrent active (`[TEST]`); halve skeleton anim updates beyond `~15 m` | `12–20` (`[TEST]`) | Gameplay profiler |
| **Textures** | `<= 512 px`, ASTC/ETC2, `~250 MB` total texture pool ceiling | — | Import settings & VRAM |
| **App RAM** | Target `<= ~800 MB` RSS/total on Android Go | — | `Performance.MEMORY_STATIC` + Android `dumpsys meminfo` |
| **Gore / Ragdolls** | Max `~30` recycled blood decals; 3 swapped damage meshes; `4–6` active ragdolls max on kill | — | Pool caps |
| **Touch Targets** | `>= 48 dp` minimum (`~56 dp` comfortable mobile buttons) | — | Android layout / DPI check |
| **Thermal Check** | Measure frame time, memory, and device heat after `10 minutes` continuous play (`T8`) | — | Real phone run |

---

## 3. Task 002a Telemetry Requirements (Headless vs Device)
- **Allowed Headless (`Godot --headless`)**: Scene load, autoload initialization, script compile errors, `InputEventScreenTouch`/`Drag` math, state transitions, physics collision & anti-tunneling, CSV file output plumbing.
- **Must Measure on Real Phone**: Real FPS average, worst `1%` frame time, static/total memory, draw call count, thumb ergonomics (`50` swipe recognition rate), camera smoothness without jitter, and thermal stability.
