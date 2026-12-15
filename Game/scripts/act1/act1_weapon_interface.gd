class_name Act1WeaponController
extends Node

## Architecture:
## Clean, strictly typed weapon state interface for the Act 1 Prologue street loop.
## Encapsulates the exact three-stage progression:
##   1. FISTS            -> Close-range unarmed strikes (starting state in the street).
##   2. JAMMED_REVOLVER  -> Picked up near the Kid NPC; pulling the trigger clicks uselessly
##                          until Machine Oil is obtained and applied.
##   3. WORKING_REVOLVER -> Unlocked after the simplified fictional machine-oil maintenance
##                          step; fires limited prototype rounds (3 test rounds per DEC-019).
##
## Safety Invariant:
## Every strike/shot filters out nodes in groups "protected_kid", "infected_kid", or
## "protected_cameo" so the Kid NPC can never receive damage from Hamad.

enum WeaponState {
	FISTS,
	JAMMED_REVOLVER,
	WORKING_REVOLVER,
}

signal weapon_state_changed(old_state: int, new_state: int)
signal attack_executed(state: int, hit_targets: Array[Node3D], damage: float)
signal revolver_jammed_click
signal oil_collected
signal revolver_fixed(ammo_loaded: int)
signal ammo_changed(current_ammo: int, max_ammo: int)

const FIST_DAMAGE: float = 18.0
const FIST_RANGE_M: float = 2.15
const FIST_COOLDOWN_S: float = 0.42

const REVOLVER_DAMAGE: float = 65.0
const REVOLVER_RANGE_M: float = 18.0
const REVOLVER_COOLDOWN_S: float = 0.55
const PROTOTYPE_MAX_AMMO: int = 3

var _state: int = WeaponState.FISTS
var _has_machine_oil: bool = false
var _ammo: int = 0
var _cooldown_remaining_s: float = 0.0


func _physics_process(delta: float) -> void:
	if _cooldown_remaining_s > 0.0:
		_cooldown_remaining_s = maxf(0.0, _cooldown_remaining_s - delta)


func get_state() -> int:
	return _state


func get_state_label() -> String:
	match _state:
		WeaponState.FISTS:
			return "FISTS"
		WeaponState.JAMMED_REVOLVER:
			return "RUSTED REVOLVER (JAMMED)"
		WeaponState.WORKING_REVOLVER:
			return "REVOLVER (%d/%d)" % [_ammo, PROTOTYPE_MAX_AMMO]
		_:
			return "FISTS"


func has_machine_oil() -> bool:
	return _has_machine_oil


func get_ammo() -> int:
	return _ammo


func is_on_cooldown() -> bool:
	return _cooldown_remaining_s > 0.0


func can_fix_revolver() -> bool:
	return _state == WeaponState.JAMMED_REVOLVER and _has_machine_oil


func pickup_rusted_revolver() -> bool:
	if _state != WeaponState.FISTS:
		return false
	var prev: int = _state
	_state = WeaponState.JAMMED_REVOLVER
	_ammo = 0
	weapon_state_changed.emit(prev, _state)
	ammo_changed.emit(_ammo, PROTOTYPE_MAX_AMMO)
	return true


func collect_machine_oil() -> bool:
	if _has_machine_oil:
		return false
	_has_machine_oil = true
	oil_collected.emit()
	return true


func fix_revolver_with_oil() -> bool:
	## Simplified fictional maintenance interaction: applies Machine Oil to free
	## the rust-stiffened revolver mechanism and unlock firing.
	if not can_fix_revolver():
		return false
	var prev: int = _state
	_state = WeaponState.WORKING_REVOLVER
	_ammo = PROTOTYPE_MAX_AMMO
	weapon_state_changed.emit(prev, _state)
	ammo_changed.emit(_ammo, PROTOTYPE_MAX_AMMO)
	revolver_fixed.emit(_ammo)
	return true


func use_primary(origin: Vector3, forward: Vector3, candidates: Array[Node3D]) -> Dictionary:
	if _cooldown_remaining_s > 0.0:
		return {"ok": false, "reason": &"COOLDOWN", "hits": []}

	var flat_fwd := Vector3(forward.x, 0.0, forward.z)
	if flat_fwd.length_squared() < 0.0001:
		flat_fwd = Vector3.FORWARD
	else:
		flat_fwd = flat_fwd.normalized()

	match _state:
		WeaponState.FISTS:
			_cooldown_remaining_s = FIST_COOLDOWN_S
			var hits: Array[Node3D] = _resolve_cone_hits(origin, flat_fwd, FIST_RANGE_M, 0.35, candidates, FIST_DAMAGE)
			attack_executed.emit(_state, hits, FIST_DAMAGE)
			return {"ok": true, "reason": &"FIST_STRIKE", "hits": hits}

		WeaponState.JAMMED_REVOLVER:
			_cooldown_remaining_s = 0.35
			revolver_jammed_click.emit()
			return {"ok": false, "reason": &"JAMMED", "hits": []}

		WeaponState.WORKING_REVOLVER:
			if _ammo <= 0:
				_cooldown_remaining_s = 0.35
				var prev: int = _state
				_state = WeaponState.FISTS
				weapon_state_changed.emit(prev, _state)
				return {"ok": false, "reason": &"EMPTY_FALLBACK_FISTS", "hits": []}

			_cooldown_remaining_s = REVOLVER_COOLDOWN_S
			_ammo -= 1
			ammo_changed.emit(_ammo, PROTOTYPE_MAX_AMMO)
			var shot_hits: Array[Node3D] = _resolve_single_shot_hit(origin, flat_fwd, REVOLVER_RANGE_M, candidates, REVOLVER_DAMAGE)
			attack_executed.emit(_state, shot_hits, REVOLVER_DAMAGE)
			return {"ok": true, "reason": &"REVOLVER_FIRED", "hits": shot_hits, "ammo_left": _ammo}

	return {"ok": false, "reason": &"UNKNOWN", "hits": []}


func _is_protected_npc(node: Node3D) -> bool:
	return (
		node.is_in_group("protected_kid")
		or node.is_in_group("infected_kid")
		or node.is_in_group("protected_cameo")
	)


func _resolve_cone_hits(
	origin: Vector3,
	flat_fwd: Vector3,
	max_range: float,
	min_dot: float,
	candidates: Array[Node3D],
	damage: float
) -> Array[Node3D]:
	var hit_list: Array[Node3D] = []
	for target in candidates:
		if not is_instance_valid(target) or not target.is_inside_tree():
			continue
		if _is_protected_npc(target):
			continue
		if target.has_method("is_dead") and bool(target.call("is_dead")):
			continue
		var delta_vec := target.global_position - origin
		delta_vec.y = 0.0
		var dist: float = delta_vec.length()
		if dist > max_range:
			continue
		var dir: Vector3 = delta_vec.normalized() if dist > 0.001 else flat_fwd
		if dist > 0.45 and flat_fwd.dot(dir) < min_dot:
			continue
		if target.has_method("receive_hit"):
			target.call("receive_hit", damage, dir)
		hit_list.append(target)
	return hit_list


func _resolve_single_shot_hit(
	origin: Vector3,
	flat_fwd: Vector3,
	max_range: float,
	candidates: Array[Node3D],
	damage: float
) -> Array[Node3D]:
	var best_target: Node3D = null
	var best_dist: float = max_range + 1.0
	var best_dir: Vector3 = flat_fwd

	for target in candidates:
		if not is_instance_valid(target) or not target.is_inside_tree():
			continue
		if _is_protected_npc(target):
			continue
		if target.has_method("is_dead") and bool(target.call("is_dead")):
			continue
		var delta_vec := target.global_position - origin
		delta_vec.y = 0.0
		var dist: float = delta_vec.length()
		if dist > max_range or dist < 0.05:
			continue
		var dir: Vector3 = delta_vec / dist
		if flat_fwd.dot(dir) < 0.72:
			continue
		if dist < best_dist:
			best_dist = dist
			best_target = target
			best_dir = dir

	var hits: Array[Node3D] = []
	if best_target != null:
		if best_target.has_method("receive_hit"):
			best_target.call("receive_hit", damage, best_dir)
		hits.append(best_target)
	return hits
