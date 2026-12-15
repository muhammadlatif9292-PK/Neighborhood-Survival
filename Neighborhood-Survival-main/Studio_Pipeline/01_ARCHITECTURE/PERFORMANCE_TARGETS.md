# NEIGHBORHOOD SURVIVAL — PERFORMANCE TARGETS & HARDWARE CONSTRAINTS

> **Mandatory Rule (`T8`)**: Gameplay budgets below marked `[TEST]` are starting targets to measure on the phone (`04_TESTING/PERFORMANCE_REPORTS/DEVICE_PROFILE_TECNO_BG6.md`). Device specifications below are **ADB-VERIFIED** on `2026-12-06`.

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
  - Offload APK compilation to GitHub Actions (primary) or Google Colab (fallback).

---

## 2. Verified Target Device Baseline (`TECNO BG6` — Spark Go 2024)
- **ADB Device ID**: `109973341V002618` (`product:BG6-OP`, `model:TECNO_BG6`, `device:TECNO-BG6`)
- **OS**: Android `13` (API `33`), **`ro.config.low_ram = true`** (Android Go Edition)
- **SoC / CPU**: `Unisoc T606` (`ums9230`, `8` cores), primary ABI `arm64-v8a` (`armeabi-v7a` also supported)
- **GPU**: `ARM Mali-G57` (`OpenGL ES 3.2 v1.r40p0`), hardware **ASTC** (`LDR`/`HDR`) + `ETC2` supported
- **Display**:
  - Landscape resolution: `1612 x 720` (`720 x 1612` physical portrait)
  - Density: `320` dpi (`2.0x` scale -> **`48 dp = 96 px`**, **`56 dp = 112 px`**)
  - Refresh Rate: Active `60.0 Hz` (`90.0 Hz` mode supported)
  - Safe Area / Cutout: `80 px` (`40 dp`) punch-hole cutout (`Rect(312, 0 - 408, 80)` portrait -> sits along landscape side edge; HUD/buttons must respect cutout safe area)
- **Memory**: `MemTotal = 3,861,584 kB (~3.68 GiB)`, `MemAvailable = 1,384,028 kB (~1.32 GiB)` idle
- **Storage (`/data`)**: `11 GB` free of `53 GB`

### Starting Mobile Budgets (`[TEST]` — `TECH-2` & Decision Sheet Sec 12)
| Subsystem | Low Preset Floor (`TECNO BG6`) | Optional High Preset (Later) | Measurement / Telemetry Source |
| :--- | :--- | :--- | :--- |
| **Renderer** | `gl_compatibility` (`ETC2/ASTC` VRAM compression, `MSAA = 0`) | Tested later | `project.godot` |
| **Frame Rate & Pacing** | `30 fps` default (`33.3 ms` budget); measure **avg, p95, and worst frame time** | `60 fps` toggle (`16.6 ms`) | `Performance.TIME_FPS`, `perf.csv` |
| **Base Resolution** | `720p` (`1612x720` landscape) with render-scale option | Native `720p` | Viewport / scale toggle |
| **Lighting & Shadows** | Baked/ambient lighting + fog; NO expensive real-time shadows; blob shadows | Tested later | Draw calls & GPU frame time |
| **Active Zombies** | `6–10` concurrent active (`[TEST]`); halve skeleton anim updates beyond `~15 m` | `12–20` (`[TEST]`) | Gameplay profiler |
| **Textures** | `<= 512 px`, hardware ASTC/ETC2, `~250 MB` upper texture pool cap | — | Import settings & VRAM |
| **App RAM (Android Go!)** | **Safety note**: `~800 MB` is near the `1.32 GiB` idle available RAM on `low_ram=true`; keep target footprint well below `400–500 MB` PSS to avoid Go LMK kills | — | `Performance.MEMORY_STATIC` + `adb shell dumpsys meminfo` |
| **Gore / Ragdolls** | Max `~30` recycled blood decals; 3 swapped damage meshes; `4–6` active ragdolls max on kill | — | Pool caps |
| **Touch Targets & Cutout** | `>= 48 dp` (`96 px`) min; recommend `>= 56 dp` (`112 px`) buttons; keep `>= 80 px` cutout margin | — | Real phone touch test |
| **Stability & Heat** | `10`-minute continuous session: FPS, p95/max ms, memory leak check, heat check, background/resume reset (`T8`) | — | Real phone run |

---

## 3. Task 002a Telemetry Requirements (Headless vs Device)
- **Allowed Headless (`Godot --headless`)**: Scene load, autoload initialization, script parse/compile errors, `InputEventScreenTouch`/`Drag` math, state transitions, physics collision & anti-tunneling, CSV file output plumbing.
- **Must Measure on `TECNO BG6`**: Real `Mali-G57` Compatibility rendering, real FPS average + p95 + worst frame time (`33.3 ms` ref), static memory + Android `dumpsys meminfo`, draw calls, `50`-swipe ergonomics with simultaneous left-thumb steering, `80 px` cutout clearance, `10`-min thermal/memory stability, and background/resume input reset.
