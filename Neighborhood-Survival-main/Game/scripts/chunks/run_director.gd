class_name RunDirector
extends RefCounted

const DEFAULT_FIXED_SEED := 1337
const DEFAULT_FALLBACK_ID := &"chunk_01"
const DEFAULT_RECENT_WINDOW := 6
const DEFAULT_RAMP_SCALE_M := 1500.0
const DEFAULT_WAVE_AMP := 0.12
const DEFAULT_WAVE_PERIOD_M := 180.0
const DEFAULT_BAND_BASE := 0.15
const DEFAULT_BAND_STEP := 0.15
const DEFAULT_BAND_STEPS_MAX := 3

var _lib: ChunkLibrary = null
var _pairs: ChunkPairValidator.PairMatrix = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _fixed_seed: int = DEFAULT_FIXED_SEED
var _fallback_chunk_id: StringName = DEFAULT_FALLBACK_ID
var _recent_window: int = DEFAULT_RECENT_WINDOW
var _ramp_scale_m: float = DEFAULT_RAMP_SCALE_M
var _wave_amp: float = DEFAULT_WAVE_AMP
var _wave_period_m: float = DEFAULT_WAVE_PERIOD_M
var _band_base: float = DEFAULT_BAND_BASE
var _band_step: float = DEFAULT_BAND_STEP
var _band_steps_max: int = DEFAULT_BAND_STEPS_MAX

var _history: Array[StringName] = []
var _prev_id: StringName = &""
var _distance_m: float = 0.0
var _pick_count: int = 0

var _picks: int = 0
var _fallbacks: int = 0
var _double_fallbacks: int = 0
var _widen_steps: int = 0
var _consecutive_fallbacks: int = 0
var _max_consecutive_fallbacks: int = 0
var _silent: bool = false


func setup(lib: ChunkLibrary, pairs: ChunkPairValidator.PairMatrix, tuning_node: Node = null) -> void:
	_lib = lib
	_pairs = pairs
	_read_tuning(tuning_node)
	reset(-1)


func reset(seed_val: int = -1) -> void:
	var active_seed: int = seed_val if seed_val >= 0 else _fixed_seed
	_rng = RandomNumberGenerator.new()
	_rng.seed = active_seed
	_history.clear()
	_prev_id = &""
	_distance_m = 0.0
	_pick_count = 0
	_picks = 0
	_fallbacks = 0
	_double_fallbacks = 0
	_widen_steps = 0
	_consecutive_fallbacks = 0
	_max_consecutive_fallbacks = 0


func next_chunk(distance_m: float = -1.0) -> ChunkDefinition:
	if _lib == null:
		return null

	var eval_dist: float = distance_m if distance_m >= 0.0 else _distance_m
	var fallback_def := _resolve_fallback_chunk()
	var chosen: ChunkDefinition = null
	var is_fallback_pick: bool = false

	if _pick_count == 0:
		chosen = fallback_def
		_consecutive_fallbacks = 0
	else:
		var target := difficulty_target(eval_dist)
		var sorted_chunks := _lib.get_sorted_chunks()
		var candidates: Array[ChunkDefinition] = []

		# Cap upward difficulty spikes on first pass so early runs use chunk_01 breathers safely
		var up_cap: float = 0.25 if _consecutive_fallbacks < 1 else -1.0
		for step in range(_band_steps_max + 1):
			if step > 0:
				_widen_steps += 1
			var band := _band_base + float(step) * _band_step
			candidates = _filter_candidates(sorted_chunks, target, band, up_cap)
			if not candidates.is_empty():
				break

		if not candidates.is_empty():
			chosen = _weighted_pick(candidates, target)
			_consecutive_fallbacks = 0
			_push_history(chosen.chunk_id)
		else:
			chosen = fallback_def
			is_fallback_pick = true
			_fallbacks += 1
			_consecutive_fallbacks += 1
			if _consecutive_fallbacks > _max_consecutive_fallbacks:
				_max_consecutive_fallbacks = _consecutive_fallbacks
			if chosen != null and chosen.chunk_id == _prev_id:
				_double_fallbacks += 1
				if not _silent:
					print("FALLBACK_DOUBLE")

	if chosen == null:
		return null

	_prev_id = chosen.chunk_id
	_pick_count += 1
	_picks += 1
	_distance_m = eval_dist + maxf(0.0, chosen.length_m)
	if is_fallback_pick:
		pass
	return chosen


func peek(offset: int = 0) -> ChunkDefinition:
	if _lib == null:
		return null
	var steps := maxi(0, offset) + 1
	var saved := snapshot()
	var prev_silent := _silent
	_silent = true
	var result: ChunkDefinition = null
	for _i in range(steps):
		result = next_chunk(-1.0)
	restore(saved)
	_silent = prev_silent
	return result


func difficulty_target(distance_m: float) -> float:
	var scale := maxf(1.0, _ramp_scale_m)
	var period := maxf(1.0, _wave_period_m)
	var raw := 1.0 - exp(-maxf(0.0, distance_m) / scale) + _wave_amp * sin(maxf(0.0, distance_m) / period)
	return clampf(raw, 0.0, 1.0)


func get_history() -> Array[StringName]:
	return _history.duplicate()


func get_stats() -> Dictionary:
	return {
		"picks": _picks,
		"fallbacks": _fallbacks,
		"double_fallbacks": _double_fallbacks,
		"widen_steps": _widen_steps,
		"max_consecutive_fallbacks": _max_consecutive_fallbacks,
	}


func snapshot() -> Dictionary:
	var hist_strings: Array[String] = []
	for h in _history:
		hist_strings.append(String(h))
	return {
		"rng_seed": _rng.seed,
		"rng_state": _rng.state,
		"history": hist_strings,
		"prev_id": String(_prev_id),
		"distance_m": _distance_m,
		"pick_count": _pick_count,
		"picks": _picks,
		"fallbacks": _fallbacks,
		"double_fallbacks": _double_fallbacks,
		"widen_steps": _widen_steps,
		"consecutive_fallbacks": _consecutive_fallbacks,
		"max_consecutive_fallbacks": _max_consecutive_fallbacks,
	}


func restore(s: Dictionary) -> void:
	if s.is_empty():
		return
	_rng = RandomNumberGenerator.new()
	_rng.seed = int(s.get("rng_seed", _fixed_seed))
	if s.has("rng_state"):
		_rng.state = int(s["rng_state"])

	_history.clear()
	var raw_hist: Variant = s.get("history", [])
	if raw_hist is Array:
		for item in (raw_hist as Array):
			_history.append(StringName(str(item)))

	_prev_id = StringName(str(s.get("prev_id", "")))
	_distance_m = float(s.get("distance_m", 0.0))
	_pick_count = int(s.get("pick_count", 0))
	_picks = int(s.get("picks", 0))
	_fallbacks = int(s.get("fallbacks", 0))
	_double_fallbacks = int(s.get("double_fallbacks", 0))
	_widen_steps = int(s.get("widen_steps", 0))
	_consecutive_fallbacks = int(s.get("consecutive_fallbacks", 0))
	_max_consecutive_fallbacks = int(s.get("max_consecutive_fallbacks", 0))


func _filter_candidates(sorted_chunks: Array[ChunkDefinition], target: float, band: float, upward_cap: float = -1.0) -> Array[ChunkDefinition]:
	var result: Array[ChunkDefinition] = []
	for c in sorted_chunks:
		if c == null:
			continue
		if c.chunk_id == _fallback_chunk_id:
			continue
		if _prev_id != &"" and _pairs != null and not _pairs.allowed(_prev_id, c.chunk_id):
			continue
		if _is_in_recent_history(c.chunk_id):
			continue
		if absf(c.difficulty_rating - target) > band + 0.0001:
			continue
		if upward_cap >= 0.0 and c.difficulty_rating > target + upward_cap + 0.0001:
			continue
		result.append(c)
	return result


func _weighted_pick(candidates: Array[ChunkDefinition], target: float) -> ChunkDefinition:
	if candidates.size() == 1:
		# Advance RNG once for consistent stream progression across identical decision points
		var _unused := _rng.randf()
		return candidates[0]

	var weights: PackedFloat64Array = PackedFloat64Array()
	var total_w: float = 0.0
	for c in candidates:
		var w := 1.0 / (0.05 + absf(c.difficulty_rating - target))
		weights.append(w)
		total_w += w

	if total_w <= 0.0:
		return candidates[0]

	var roll := _rng.randf() * total_w
	var accum := 0.0
	for i in range(candidates.size()):
		accum += weights[i]
		if roll <= accum:
			return candidates[i]
	return candidates[candidates.size() - 1]


func _push_history(chunk_id: StringName) -> void:
	if _recent_window <= 0:
		return
	_history.append(chunk_id)
	while _history.size() > _recent_window:
		_history.remove_at(0)


func _is_in_recent_history(chunk_id: StringName) -> bool:
	if _recent_window <= 0 or _history.is_empty():
		return false
	var start_idx := maxi(0, _history.size() - _recent_window)
	for i in range(start_idx, _history.size()):
		if _history[i] == chunk_id:
			return true
	return false


func _resolve_fallback_chunk() -> ChunkDefinition:
	if _lib == null:
		return null
	var fb := _lib.get_chunk(_fallback_chunk_id)
	if fb != null:
		return fb
	var sorted := _lib.get_sorted_chunks()
	if not sorted.is_empty():
		return sorted[0]
	return null


func _read_tuning(tuning_node: Node) -> void:
	_fixed_seed = DEFAULT_FIXED_SEED
	_fallback_chunk_id = DEFAULT_FALLBACK_ID
	_recent_window = DEFAULT_RECENT_WINDOW
	_ramp_scale_m = DEFAULT_RAMP_SCALE_M
	_wave_amp = DEFAULT_WAVE_AMP
	_wave_period_m = DEFAULT_WAVE_PERIOD_M
	_band_base = DEFAULT_BAND_BASE
	_band_step = DEFAULT_BAND_STEP
	_band_steps_max = DEFAULT_BAND_STEPS_MAX

	if tuning_node == null:
		return
	if tuning_node.has_method("get_int"):
		_fixed_seed = int(tuning_node.call("get_int", "escape.director.fixed_seed", DEFAULT_FIXED_SEED))
		_recent_window = int(tuning_node.call("get_int", "escape.director.recent_window", DEFAULT_RECENT_WINDOW))
		_band_steps_max = int(tuning_node.call("get_int", "escape.director.band_steps_max", DEFAULT_BAND_STEPS_MAX))
	if tuning_node.has_method("get_str"):
		var fb_str := str(tuning_node.call("get_str", "escape.director.fallback_chunk_id", String(DEFAULT_FALLBACK_ID))).strip_edges()
		if not fb_str.is_empty():
			_fallback_chunk_id = StringName(fb_str)
	if tuning_node.has_method("get_float"):
		_ramp_scale_m = float(tuning_node.call("get_float", "escape.director.ramp_scale_m", DEFAULT_RAMP_SCALE_M))
		_wave_amp = float(tuning_node.call("get_float", "escape.director.wave_amp", DEFAULT_WAVE_AMP))
		_wave_period_m = float(tuning_node.call("get_float", "escape.director.wave_period_m", DEFAULT_WAVE_PERIOD_M))
		_band_base = float(tuning_node.call("get_float", "escape.director.band_initial", DEFAULT_BAND_BASE))
		_band_step = float(tuning_node.call("get_float", "escape.director.band_step", DEFAULT_BAND_STEP))
