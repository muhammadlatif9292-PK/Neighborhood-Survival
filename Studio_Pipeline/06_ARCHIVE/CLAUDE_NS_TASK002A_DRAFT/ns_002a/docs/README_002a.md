# Task 002a: greybox controller and touch input (Godot 4.3, GDScript)

Primitives only. No imported assets, no plugins. Compatibility renderer.
Read docs/DECISION_SHEET.md first. This task changes none of its decisions.

## Open and run
1. Open the folder in Godot 4.3 once (this builds the class cache), then press Play.
2. Desktop test: mouse acts as a finger (left half steers, right half swipes). Keyboard:
   WASD/arrows steer; Space = swipe up (jump), C = down (slide), Q/E = dodge left/right.
3. Android: export a debug APK with your existing preset. Required preset settings:
   - add `*.json` to "Filters to export non-resource files" (otherwise tuning.json is skipped
     and the overlay shows `tuning DEFAULTS`)
   - arm64-v8a, no permissions needed, landscape (set in project.godot)

## Controls
| Where | What |
|---|---|
| Left half | Relative-drag steering. Origin is where the thumb lands and follows the thumb past the radius. Dead zone, then speed scales with drag; past 85% it blends into sprint. |
| Right half | One swipe per touch: up = jump, down = slide (placeholder), left/right = dodge (placeholder). Fires as soon as the travel threshold is crossed. |
| Both | Each thumb is tracked by finger index, so both work at once. |
| Top-right buttons | FPS 30/60, RES (576/432/324 render height), CAM follow/fixed, SWIPE TEST, LOG. Touching them never starts a steer or swipe. |

## Files
| File | Role |
|---|---|
| scripts/tuning.gd | Autoload. Reads data/tuning.json; in-code defaults if the file is missing |
| data/tuning.json | Every gameplay number with unit and source note (BUILD-2 rule 6) |
| scripts/touch_input.gd | Two-thumb input, swipe classifier, keyboard fallback |
| scripts/player.gd | CharacterBody3D controller: sprint, jump (coyote + buffer), slide, dodge |
| scripts/camera_rig.gd | Chase camera on a SpringArm3D; yaw FOLLOW or FIXED |
| scripts/main.gd | Builds the test level from primitives and wires everything |
| scripts/perf_logger.gd | user://perf.csv each second, user://perf_summary.txt, PERF_SUMMARY in logcat |
| scripts/swipe_test.gd | The 50-swipe acceptance test, writes user://swipe_test.csv |
| scripts/debug_overlay.gd | Live stats and the five buttons |
| scenes/player.tscn | Player with the PlayerVisual slot (placeholder capsule until a model is put there) |
| tests/headless_test.gd | 25 automated checks, see below |

## Device test protocol (the acceptance numbers)
1. Install on the Tecno. Leave FPS 30, RES 576. Play 5 minutes: run the strip (the road
   along -Z), jump the steps, use the ramp and pillars, slide, dodge. LOG starts by itself.
2. Tap SWIPE TEST and do the 50 prompts. The result line shows on screen.
3. Tap LOG OFF to write the summary. Then repeat with RES 432 and with FPS 60 if you want
   to compare.
4. Collect: perf_summary.txt (avg fps, p95, p99, max frame time, hitches over 50 ms, peak
   static memory), perf.csv, swipe_test.csv. If you cannot reach user://, read the
   PERF_SUMMARY line from `adb logcat -s godot`.
5. Total RAM is not in these logs. Use `adb shell dumpsys meminfo <package>` after the run.
6. Fill docs/BUILD_REPORT_002a.md with the real numbers.

## Verified here (Godot 4.3 headless, dummy renderer)
25 of 25 checks pass: scene builds, tuning.json loads, steering vector and movement, camera
does not turn on pure sideways input and does turn on forward-plus-sideways, two thumbs at
once (swipe while steering), jump / slide / dodge fire, release stops the player, 100 of 100
jittered swipes (+/-20 degrees) classified correctly, diagonals and slow drags rejected,
touches inside button rectangles ignored, perf logger and swipe test write their files.

## NOT verified (needs the phone)
- Android export and install; frame rate, frame time, heat and memory on the Tecno
- Whether the render monitors (draw calls, objects) report in the Compatibility renderer on
  device. If they show 0, use the editor Monitors or a GPU profiler.
- How the controls and the camera FEEL: stick radius, dead zone, swipe distance, speeds,
  jump height and camera yaw mode are all TEST values in tuning.json
- Where user:// lives on your device build
- Mali-G57 behaviour with per-vertex materials and fog

## Known design questions for the phone test
- CAM FOLLOW or FIXED? FOLLOW turns the camera only while the stick has a forward component.
- Is the 0.075-of-width stick radius comfortable for your thumb?
- Is 0.045 of width enough travel for a deliberate swipe without false triggers?
