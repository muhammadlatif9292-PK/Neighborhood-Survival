class_name FightEligibility
extends RefCounted

var has_weapon: bool = false
var ammo: int = 0
var pursuit_gap_m: float = 0.0
var arena_available: bool = false
var is_vaulting: bool = false
var is_staggered: bool = false
var mode: StringName = &"EXPLORATION"
var arena_id: StringName = &"fight_test_arena"


static func make(
	p_has_weapon: bool,
	p_ammo: int,
	p_pursuit_gap_m: float,
	p_arena_available: bool,
	p_is_vaulting: bool,
	p_is_staggered: bool,
	p_mode: StringName,
	p_arena_id: StringName = &"fight_test_arena"
) -> FightEligibility:
	var item := FightEligibility.new()
	item.has_weapon = p_has_weapon
	item.ammo = p_ammo
	item.pursuit_gap_m = p_pursuit_gap_m
	item.arena_available = p_arena_available
	item.is_vaulting = p_is_vaulting
	item.is_staggered = p_is_staggered
	item.mode = p_mode
	item.arena_id = p_arena_id
	return item
