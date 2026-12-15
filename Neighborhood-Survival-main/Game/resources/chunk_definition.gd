class_name ChunkDefinition
extends Resource

const VALID_ENTRY_PROFILES: Array[StringName] = [&"open", &"hazard_head"]
const VALID_EXIT_PROFILES: Array[StringName] = [&"open", &"hazard_tail"]

@export var chunk_id: StringName = &""
@export var scene_path: String = ""
@export var length_m: float = 40.0
@export var entry_socket: ChunkSocket = null
@export var exit_socket: ChunkSocket = null
@export var road_half_width: float = 7.0
@export var entry_profile: StringName = &"open"
@export var exit_profile: StringName = &"open"
@export var difficulty_rating: float = 0.0
@export var available_actions: PackedStringArray = PackedStringArray()
@export var hazard_metadata: Array[Dictionary] = []
@export var biome_id: StringName = &"greybox"


func validate_self(min_len: float = 40.0, max_len: float = 60.0) -> PackedStringArray:
	var issues := PackedStringArray()

	if String(chunk_id).strip_edges().is_empty():
		issues.append("missing_chunk_id")

	if scene_path.strip_edges().is_empty():
		issues.append("missing_scene_path")
	elif not ResourceLoader.exists(scene_path):
		issues.append("scene_not_found:" + scene_path)

	if is_nan(length_m) or is_inf(length_m) or length_m < min_len or length_m > max_len:
		issues.append("length_out_of_range:%.2f" % length_m)

	if entry_socket == null:
		issues.append("missing_entry_socket")

	if exit_socket == null:
		issues.append("missing_exit_socket")

	if is_nan(road_half_width) or is_inf(road_half_width) or road_half_width <= 0.0:
		issues.append("invalid_road_half_width:%.2f" % road_half_width)

	if not VALID_ENTRY_PROFILES.has(entry_profile):
		issues.append("invalid_entry_profile:" + String(entry_profile))

	if not VALID_EXIT_PROFILES.has(exit_profile):
		issues.append("invalid_exit_profile:" + String(exit_profile))

	if is_nan(difficulty_rating) or is_inf(difficulty_rating) or difficulty_rating < 0.0 or difficulty_rating > 1.0:
		issues.append("difficulty_out_of_range:%.2f" % difficulty_rating)

	for i in range(hazard_metadata.size()):
		var h: Dictionary = hazard_metadata[i]
		if not h.has("z_m"):
			issues.append("hazard_missing_z_m:%d" % i)
			continue
		var raw_z: Variant = h["z_m"]
		if not (raw_z is float or raw_z is int):
			issues.append("hazard_invalid_z_m:%d" % i)
			continue
		var z_val := float(raw_z)
		if is_nan(z_val) or is_inf(z_val) or z_val < 0.0 or z_val > length_m:
			issues.append("hazard_z_out_of_range:%d:%.2f" % [i, z_val])

	return issues


func get_scene() -> PackedScene:
	if scene_path.strip_edges().is_empty():
		return null
	if not ResourceLoader.exists(scene_path):
		return null
	var res := ResourceLoader.load(scene_path)
	if res is PackedScene:
		return res as PackedScene
	return null


func expected_entry_profile(window_m: float = 12.0) -> StringName:
	for h in hazard_metadata:
		if not h.has("z_m"):
			continue
		var raw_z: Variant = h["z_m"]
		if (raw_z is float or raw_z is int) and float(raw_z) < window_m:
			return &"hazard_head"
	return &"open"


func expected_exit_profile(window_m: float = 12.0) -> StringName:
	var threshold := length_m - window_m
	for h in hazard_metadata:
		if not h.has("z_m"):
			continue
		var raw_z: Variant = h["z_m"]
		if (raw_z is float or raw_z is int) and float(raw_z) > threshold:
			return &"hazard_tail"
	return &"open"
