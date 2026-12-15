extends SceneTree

const TuningScript := preload("res://scripts/tuning.gd")

const REQUIRED_PLAYER_KEYS := [
	"player.run_speed",
	"player.sprint_speed",
	"player.accel",
	"player.decel",
	"player.air_accel",
	"player.turn_rate",
	"player.jump_velocity",
	"player.gravity",
	"player.coyote_time",
	"player.jump_buffer_time",
	"player.slide_speed",
	"player.slide_duration",
	"player.slide_cooldown",
	"player.slide_min_speed",
	"player.dodge_speed",
	"player.dodge_duration",
	"player.dodge_cooldown",
	"player.stagger_default",
	"player.stagger_drag",
	"player.idle_speed_threshold",
	"player.sprint_enter_intent",
	"player.sprint_exit_intent",
]

const REQUIRED_TOUCH_KEYS := [
	"touch.deadzone_px",
	"touch.max_radius_px",
	"touch.swipe_min_distance_px",
	"touch.swipe_max_duration_s",
	"touch.swipe_max_angle_deg",
	"touch.swipe_cooldown_s",
	"touch.look_channel_enabled",
	"touch.look_sensitivity_x",
	"touch.look_sensitivity_y",
]

const CAMERA_PROFILES := ["exploration", "escape", "combat", "horror"]

const CAMERA_PROFILE_FIELDS := [
	"distance",
	"height",
	"shoulder_offset",
	"pitch_deg",
	"pitch_min_deg",
	"pitch_max_deg",
	"fov",
	"follow_rate",
	"yaw_rate",
	"yaw_mode",
	"look_ahead_distance",
	"look_ahead_speed_ref",
	"look_ahead_rate",
	"blend_time",
]

const MODE_NAMES := ["exploration", "escape", "combat", "horror"]

const MODE_FIELDS := [
	"speed_mult",
	"sprint_enabled",
	"jump_enabled",
	"slide_enabled",
	"dodge_enabled",
]

const REQUIRED_OTHER_KEYS := [
	"camera.debug_look_enabled",
	"escape.forward_speed",
	"escape.lateral_speed",
	"escape.half_width",
	"ui.min_touch_dp",
	"ui.cutout_margin_dp",
	"ui.fallback_dpi",
	"ui.watermark_alpha",
	"perf.frame_budget_ms",
	"perf.test_duration_s",
	"perf.hitch_ms",
	"system.default_res_height",
	"escape.chunks.active_behind",
	"escape.chunks.active_ahead",
	"escape.chunks.preload_offset",
	"escape.chunks.length_min_m",
	"escape.chunks.length_max_m",
	"escape.chunks.max_meshes",
	"escape.chunks.max_tris",
	"escape.chunks.min_collider_dim_m",
	"escape.validator.seam_clearance_m",
	"escape.validator.visibility_m",
	"escape.validator.post_hazard_m",
	"escape.validator.hazard_gap_min_m",
	"escape.validator.profile_window_m",
	"escape.validator.socket_pos_tol_m",
	"escape.validator.socket_yaw_tol_deg",
	"escape.validator.floor_step_tol_m",
	"escape.validator.min_gap_time_s",
	"escape.validator.speed_max_mps",
	"escape.director.fixed_seed",
	"escape.director.recent_window",
	"escape.director.ramp_scale_m",
	"escape.director.wave_amp",
	"escape.director.wave_period_m",
	"escape.director.band_initial",
	"escape.director.band_step",
	"escape.director.band_steps_max",
	"escape.director.fallback_chunk_id",
	"escape.fight.pursuit_gap_min_m",
	"escape.fight.retrigger_cooldown_s",
	"escape.fight.return_gap_m",
	"escape.fight.allowed_mode",
	"escape.fight.debug_has_weapon",
	"escape.fight.debug_ammo",
	"escape.fight.debug_arena_available",
	"vault.height_min_m",
	"vault.height_max_m",
	"vault.thickness_max_m",
	"vault.reach_m",
	"vault.takeoff_min_m",
	"vault.takeoff_max_m",
	"vault.speed_min_mps",
	"vault.speed_max_mps",
	"vault.approach_angle_max_deg",
	"vault.duration_s",
	"vault.apex_clear_m",
	"vault.arc_segments",
	"vault.body_radius_m",
	"vault.body_height_m",
	"vault.ceiling_clear_m",
	"vault.landing_offset_m",
	"vault.landing_clear_radius_m",
	"vault.landing_floor_tol_m",
	"vault.candidate_ttl_s",
	"vault.pose_tolerance_m",
	"vault.repeat_tolerance_m",
	"vault.cooldown_s",
	"vault.max_casts_per_query",
	"vault.allowed_modes",
	"prayer.safe_pocket_radius_m",
	"combat_foundation.max_active_attackers",
	"combat_foundation.token_ttl_s",
	"combat_foundation.untagged_policy",
	"combat_foundation.neutral_damageable",
	"combat_foundation.aim_assist_includes_neutral",
	"combat_foundation.protect_margin_m",
	"combat_foundation.reticle_hold_s",
	"combat_foundation.max_packet_amount",
	"combat_foundation.fear.rattled_distance_m",
	"combat_foundation.fear.gunfire_radius_m",
	"combat_foundation.fear.explosion_radius_m",
	"combat_foundation.fear.bolt_after_s",
	"combat_foundation.fear.recover_after_s",
	"combat_foundation.fear.extra_notify_m",
	"combat_foundation.encounter.max_spawn",
	"combat_foundation.test_hostile_hp",
	"combat_foundation.test_cameo_hp",
	"combat_foundation.test_ray_max_m",
	"combat_foundation.test_aoe_radius_m",
	"combat_foundation.test_melee_range_m",
	"combat_foundation.test_melee_arc_deg",
	# TASK_004 combat_loop keys (33)
	"combat_loop.encounter_timeout_s",
	"combat_loop.transition_timeout_s",
	"combat_loop.neutral_strike_allowed",
	"combat_loop.test_state.eligibility_open",
	"combat_loop.test_state.pursuit_gap_m",
	"combat_loop.test_state.arena_available",
	"combat_loop.test_strike.amount",
	"combat_loop.test_strike.stagger_s",
	"combat_loop.test_strike.impulse",
	"combat_loop.test_strike.ray_max_m",
	"combat_loop.test_strike.melee_range_m",
	"combat_loop.test_strike.melee_arc_deg",
	"combat_loop.test_strike.aoe_radius_m",
	"combat_loop.test_strike.aoe_forward_m",
	"combat_loop.test_strike.assist_cone_deg",
	"combat_loop.test_strike.cooldown_s",
	"combat_loop.agent.speed_mps",
	"combat_loop.agent.strike_range_m",
	"combat_loop.agent.reacquire_margin_m",
	"combat_loop.agent.telegraph_s",
	"combat_loop.agent.strike_s",
	"combat_loop.agent.token_retry_s",
	"combat_loop.agent.player_stagger_s",
	"combat_loop.agent.player_impulse",
	"combat_loop.agent.stagger_min_s",
	"combat_loop.agent.stagger_max_s",
	"combat_loop.dummy.width_m",
	"combat_loop.dummy.hostile_height_m",
	"combat_loop.dummy.cameo_height_m",
	"combat_loop.dummy.min_collider_dim_m",
	"combat_loop.budget.scene_max_meshes",
	"combat_loop.budget.encounter_max_meshes",
	"combat_loop.budget.memory_growth_mb",
	# TASK_007 Act 1 survival loop keys (18)
	"survival.player.max_hp",
	"survival.player.invuln_after_hit_s",
	"survival.player.invuln_after_respawn_s",
	"survival.player.respawn_fade_s",
	"survival.player.shove_cooldown_s",
	"survival.player.shove_self_stagger_s",
	"survival.adult.contact_damage",
	"survival.adult.contact_cooldown_s",
	"survival.adult.contact_range_m",
	"survival.adult.shove_range_m",
	"survival.adult.shove_arc_deg",
	"survival.adult.shove_distance_m",
	"survival.adult.shove_stagger_s",
	"survival.escape.ready_hp_threshold",
	"survival.escape.chase_unlock_s",
	"survival.escape.chunk_terminal_dist_m",
	"survival.escape.chunk_terminal_count",
	"survival.escape.fade_s",
]

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run_tests")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		if detail.is_empty():
			print("FAIL: %s" % label)
		else:
			print("FAIL: %s (%s)" % [label, detail])


func _run_tests() -> void:
	await process_frame

	var tuning: Node = root.get_node_or_null("Tuning")
	_check(tuning != null, "autoload_tuning_present")
	if tuning == null:
		_finish()
		return

	var is_loaded: bool = bool(tuning.get("loaded"))
	var schema_ver: int = int(tuning.get("schema_version"))
	var sha_str: String = str(tuning.get("last_sha256"))
	var issues: PackedStringArray = tuning.call("validate")

	_check(is_loaded, "tuning_loaded_from_file", "loaded=%s issues=%s" % [str(is_loaded), str(issues)])
	_check(schema_ver == 2, "tuning_schema_version_is_2", "got=%d" % schema_ver)
	_check(issues.is_empty(), "tuning_validate_zero_issues", "issues=%s" % str(issues))
	_check(sha_str.length() == 64, "tuning_sha256_recorded", "len=%d" % sha_str.length())

	var all_keys: Array[String] = []
	for k in REQUIRED_PLAYER_KEYS:
		all_keys.append(k)
	for k in REQUIRED_TOUCH_KEYS:
		all_keys.append(k)
	for k in REQUIRED_OTHER_KEYS:
		all_keys.append(k)
	for prof in CAMERA_PROFILES:
		for field in CAMERA_PROFILE_FIELDS:
			all_keys.append("camera.profiles.%s.%s" % [prof, field])
	for m in MODE_NAMES:
		for field in MODE_FIELDS:
			all_keys.append("modes.%s.%s" % [m, field])

	var missing_keys: PackedStringArray = PackedStringArray()
	var missing_sources: PackedStringArray = PackedStringArray()
	var missing_units: PackedStringArray = PackedStringArray()

	for key in all_keys:
		var exists: bool = bool(tuning.call("has_key", key))
		if not exists:
			missing_keys.append(key)
			continue
		var src: String = str(tuning.call("source_of", key)).strip_edges()
		var unit: String = str(tuning.call("unit_of", key)).strip_edges()
		if src.is_empty():
			missing_sources.append(key)
		if unit.is_empty():
			missing_units.append(key)

	_check(missing_keys.is_empty(), "all_required_schema_keys_present", "missing=%s" % str(missing_keys))
	_check(missing_sources.is_empty(), "all_required_keys_have_non_empty_source", "missing=%s" % str(missing_sources))
	_check(missing_units.is_empty(), "all_required_keys_have_non_empty_unit", "missing=%s" % str(missing_units))

	var snap: Dictionary = tuning.call("snapshot")
	_check(snap.size() >= all_keys.size(), "snapshot_contains_all_flattened_keys", "snap=%d expected>=%d" % [snap.size(), all_keys.size()])

	_check(is_equal_approx(float(tuning.call("get_float", "player.run_speed", 0.0)), 5.5), "value_player_run_speed_5_5")
	_check(is_equal_approx(float(tuning.call("get_float", "escape.half_width", 0.0)), 7.0), "value_escape_half_width_7_0")
	_check(int(tuning.call("get_int", "system.default_res_height", 0)) == 576, "value_system_default_res_height_576")
	_check(not bool(tuning.call("get_bool", "modes.horror.sprint_enabled", true)), "value_horror_sprint_disabled")
	_check(str(tuning.call("get_str", "camera.profiles.escape.yaw_mode", "")) == "FIXED", "value_escape_yaw_mode_fixed")
	_check(str(tuning.call("get_str", "camera.profiles.exploration.yaw_mode", "")) == "MANUAL", "value_exploration_yaw_mode_manual")
	_check(str(tuning.call("get_str", "camera.profiles.combat.yaw_mode", "")) == "MANUAL", "value_combat_yaw_mode_manual")
	_check(str(tuning.call("get_str", "camera.profiles.horror.yaw_mode", "")) == "MANUAL", "value_horror_yaw_mode_manual")
	_check(is_equal_approx(float(tuning.call("get_float", "camera.profiles.escape.look_ahead_distance", 0.0)), 4.0), "value_escape_look_ahead_4_0")
	_check(bool(tuning.call("get_bool", "touch.look_channel_enabled", false)), "value_touch_look_channel_true")
	_check(bool(tuning.call("get_bool", "camera.debug_look_enabled", false)), "value_camera_debug_look_true")

	var esc_dict: Dictionary = tuning.call("get_dict", "camera.profiles.escape", {})
	_check(esc_dict.has("fov") and is_equal_approx(float(esc_dict["fov"]), 75.0), "get_dict_camera_profile_escape_fov_75")

	_test_legacy_and_recovery_on_temp_instance()
	_finish()


func _test_legacy_and_recovery_on_temp_instance() -> void:
	var temp: Node = TuningScript.new()
	_check(not bool(temp.get("loaded")), "temp_tuning_starts_unloaded_with_defaults")
	_check(is_equal_approx(float(temp.call("get_float", "player.run_speed", -1.0)), 5.5), "temp_tuning_defaults_run_speed_5_5")
	_check(int(temp.call("get_int", "system.default_res_height", -1)) == 576, "temp_tuning_defaults_res_576")

	var legacy_dist: float = float(temp.call("get_float", "camera.exploration.distance", -1.0))
	_check(is_equal_approx(legacy_dist, 5.0), "legacy_flat_camera_key_fallback_reads_profile", "got=%.2f" % legacy_dist)
	var legacy_has: bool = bool(temp.call("has_key", "camera.escape.fov"))
	_check(legacy_has, "legacy_flat_camera_has_key_true")

	var legacy_root := {
		"schema_version": 2,
		"camera": {
			"exploration": {
				"distance": {
					"value": 6.5,
					"min": 1.0,
					"max": 15.0,
					"unit": "m",
					"source": "LEGACY_TEST",
					"status": "TEST",
				}
			}
		}
	}
	var out_vals: Dictionary = {}
	var out_meta: Dictionary = {}
	var flat_issues := PackedStringArray()
	temp.call("_flatten_root", legacy_root, out_vals, out_meta, flat_issues)
	_check(
		out_vals.has("camera.profiles.exploration.distance") and is_equal_approx(float(out_vals["camera.profiles.exploration.distance"]), 6.5),
		"legacy_flat_camera_section_flattens_to_profiles"
	)

	var invalid_vals: Dictionary = {
		"player.run_speed": -10.0,
		"player.sprint_enter_intent": 0.6,
		"player.sprint_exit_intent": 0.8,
		"camera.profiles.escape.yaw_mode": "INVALID_MODE",
		"touch.look_channel_enabled": "not_a_bool",
	}
	var invalid_meta: Dictionary = {}
	var val_issues := PackedStringArray()
	temp.call("_validate_parsed", invalid_vals, invalid_meta, val_issues)
	_check(val_issues.size() >= 4, "invalid_values_rejected_by_validator", "issues=%s" % str(val_issues))

	var sim_issues := PackedStringArray(["json_parse_error:line_1:unexpected_token"])
	var ok_after_err: bool = bool(temp.call("_finalize_reload", sim_issues))
	_check(not ok_after_err and not bool(temp.get("loaded")), "invalid_json_recovery_marks_unloaded")
	_check(is_equal_approx(float(temp.call("get_float", "player.jump_velocity", -1.0)), 6.2), "invalid_json_recovery_preserves_in_code_defaults")
	temp.free()


func _finish() -> void:
	var total := _passed + _failed
	print("TUNING_SCHEMA_TEST SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
