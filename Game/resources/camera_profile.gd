class_name CameraProfile
extends Resource

@export var profile_name: String = "exploration"
@export var distance: float = 5.0
@export var height: float = 1.5
@export var shoulder_offset: float = 0.0
@export var pitch_deg: float = -14.0
@export var pitch_min_deg: float = -60.0
@export var pitch_max_deg: float = 15.0
@export var fov: float = 70.0
@export var follow_rate: float = 8.0
@export var yaw_rate: float = 5.0
@export var yaw_mode: String = "FOLLOW"
@export var look_ahead_distance: float = 0.0
@export var look_ahead_speed_ref: float = 6.0
@export var look_ahead_rate: float = 4.0
@export var blend_time: float = 0.35


static func _unwrap(d: Dictionary, key: String, fallback: Variant) -> Variant:
	if not d.has(key):
		return fallback
	var entry: Variant = d[key]
	if entry is Dictionary and (entry as Dictionary).has("value"):
		return (entry as Dictionary)["value"]
	return entry


static func from_dict(id_name: String, d: Dictionary) -> CameraProfile:
	var profile := CameraProfile.new()
	profile.profile_name = id_name
	profile.distance = float(_unwrap(d, "distance", profile.distance))
	profile.height = float(_unwrap(d, "height", profile.height))
	profile.shoulder_offset = float(_unwrap(d, "shoulder_offset", profile.shoulder_offset))
	profile.pitch_deg = float(_unwrap(d, "pitch_deg", profile.pitch_deg))
	profile.pitch_min_deg = float(_unwrap(d, "pitch_min_deg", profile.pitch_min_deg))
	profile.pitch_max_deg = float(_unwrap(d, "pitch_max_deg", profile.pitch_max_deg))
	profile.fov = float(_unwrap(d, "fov", profile.fov))
	profile.follow_rate = float(_unwrap(d, "follow_rate", profile.follow_rate))
	profile.yaw_rate = float(_unwrap(d, "yaw_rate", profile.yaw_rate))
	profile.yaw_mode = str(_unwrap(d, "yaw_mode", profile.yaw_mode))
	profile.look_ahead_distance = float(_unwrap(d, "look_ahead_distance", profile.look_ahead_distance))
	profile.look_ahead_speed_ref = float(_unwrap(d, "look_ahead_speed_ref", profile.look_ahead_speed_ref))
	profile.look_ahead_rate = float(_unwrap(d, "look_ahead_rate", profile.look_ahead_rate))
	profile.blend_time = float(_unwrap(d, "blend_time", profile.blend_time))
	return profile
