# MICRO-BATCH A (4 FILES) — PROJECT, TUNING SCHEMA V2 & RESOURCES

Output ONLY the following **4 COMPLETE files** under exact path headers (`### Game/...`), **zero `...` placeholders**, strictly Godot `4.3.stable` format / typed GDScript 2.0:

1. `### Game/project.godot`
   - Preserve starter settings (`config_version=5`, `config/name="Neighborhood Survival"`, `run/main_scene="res://scenes/main.tscn"`, `config/features=PackedStringArray("4.3", "GL Compatibility")`, `config/icon="res://icon.svg"`, `pointing/emulate_touch_from_mouse=true`, `pointing/android/enable_pan_and_scale_gestures=false`, `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `textures/vram_compression/import_etc2_astc=true`, `anti_aliasing/quality/msaa_3d=0`).
   - Add `window/size/viewport_width=1612`, `window/size/viewport_height=720`, `window/handheld/orientation=0`, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, `[physics]` `common/physics_ticks_per_second=60`, and `[autoload]` `Tuning="*res://scripts/tuning.gd"` and `Perf="*res://scripts/perf_logger.gd"`.

2. `### Game/configuration/tuning.json` (`schema_version`: `2`)
   - Annotate every leaf entry with `"value"`, `"unit"`, `"source"`, `"status": "TEST"`, plus sensible `"min"` and `"max"` bounds for validation:
   - `player.*`: `run_speed=5.5`, `sprint_speed=7.5`, `accel=28.0`, `decel=32.0`, `air_accel=10.0`, `turn_rate=12.0`, `jump_velocity=6.2`, `gravity=18.0`, `coyote_time=0.12`, `jump_buffer_time=0.12`, `slide_speed=8.5`, `slide_duration=0.55`, `slide_cooldown=0.45`, `slide_min_speed=3.0`, `dodge_speed=9.0`, `dodge_duration=0.28`, `dodge_cooldown=0.35`, `stagger_default=0.5`, `stagger_drag=8.0`, `idle_speed_threshold=0.3`, `sprint_enter_intent=0.85`, `sprint_exit_intent=0.75`.
   - `touch.*`: `deadzone_px=12.0`, `max_radius_px=110.0`, `swipe_min_distance_px=52.0`, `swipe_max_duration_s=0.35`, `swipe_max_angle_deg=32.0`, `swipe_cooldown_s=0.18`, `look_channel_enabled=false`.
   - `camera.debug_look_enabled=false`, and `camera.profiles.{exploration,escape,combat,horror}`:
     - `exploration`: `distance=5.0, height=1.5, shoulder_offset=0.0, pitch_deg=-14.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=70.0, follow_rate=8.0, yaw_rate=5.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.35`
     - `escape`: `distance=6.0, height=1.8, shoulder_offset=0.0, pitch_deg=-10.0, pitch_min_deg=-30.0, pitch_max_deg=5.0, fov=75.0, follow_rate=10.0, yaw_rate=6.0, yaw_mode="FIXED", look_ahead_distance=4.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.35`
     - `combat`: `distance=3.8, height=1.6, shoulder_offset=0.0, pitch_deg=-8.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=62.0, follow_rate=10.0, yaw_rate=8.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.25`
     - `horror`: `distance=3.2, height=1.4, shoulder_offset=0.0, pitch_deg=-6.0, pitch_min_deg=-60.0, pitch_max_deg=15.0, fov=58.0, follow_rate=6.0, yaw_rate=4.0, yaw_mode="FOLLOW", look_ahead_distance=0.0, look_ahead_speed_ref=6.0, look_ahead_rate=4.0, blend_time=0.50`
   - `modes.{exploration,escape,combat,horror}.*`: `speed_mult` (`1.0`, `1.1`, `0.85`, `0.60`), `sprint_enabled` (`true`, `true`, `true`, `false`), `jump_enabled`, `slide_enabled`, `dodge_enabled` (all `true` initially).
   - `escape.*`: `forward_speed=6.0`, `lateral_speed=5.0`, `half_width=7.0`.
   - `ui.*`: `min_touch_dp=48`, `cutout_margin_dp=8`, `fallback_dpi=320`, `watermark_alpha=0.55`.
   - `perf.*`: `frame_budget_ms=33.3`, `test_duration_s=600`, `hitch_ms=50.0`.
   - `system.default_res_height=576`.

3. `### Game/resources/camera_profile.gd` (`class_name CameraProfile extends Resource`):
   - All 15 exported/typed fields (`profile_name: String`, `distance: float`, `height: float`, `shoulder_offset: float`, `pitch_deg: float`, `pitch_min_deg: float`, `pitch_max_deg: float`, `fov: float`, `follow_rate: float`, `yaw_rate: float`, `yaw_mode: String`, `look_ahead_distance: float`, `look_ahead_speed_ref: float`, `look_ahead_rate: float`, `blend_time: float`) + `static func from_dict(id_name: String, d: Dictionary) -> CameraProfile`.

4. `### Game/resources/movement_constraint.gd` (`class_name MovementConstraint extends Resource`):
   - `lock_heading: bool = false`, `use_lateral_bounds: bool = false`, `forward_axis: Vector3 = Vector3.FORWARD`, `forward_speed: float = 0.0`, `lateral_axis: Vector3 = Vector3.RIGHT`, `lateral_speed: float = 0.0`, `lateral_min: float = 0.0`, `lateral_max: float = 0.0`, `path_origin: Vector3 = Vector3.ZERO`.

Output ONLY these 4 complete files now, then stop for Micro-Batch B.
