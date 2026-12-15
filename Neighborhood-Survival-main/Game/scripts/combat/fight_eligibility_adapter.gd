class_name FightEligibilityAdapter
extends RefCounted


static func build(
	player: Variant,
	mode_name: StringName = &"ESCAPE",
	arena_parent_ok: bool = true,
	eligibility_override: int = -1
) -> FightEligibility:
	var open: bool = CombatTuning.b("test_state.eligibility_open")
	if eligibility_override == 0:
		open = false
	elif eligibility_override == 1:
		open = true

	var pursuit_gap_m: float = CombatTuning.f("test_state.pursuit_gap_m")
	var arena_available: bool = CombatTuning.b("test_state.arena_available") and arena_parent_ok
	var vaulting: bool = false
	var staggered: bool = false

	if typeof(player) == TYPE_OBJECT and is_instance_valid(player):
		if player.has_method("is_vaulting"):
			vaulting = bool(player.call("is_vaulting"))
		if player.has_method("is_staggered"):
			staggered = bool(player.call("is_staggered"))

	return FightEligibility.make(
		open,
		1 if open else 0,
		pursuit_gap_m,
		arena_available,
		vaulting,
		staggered,
		mode_name
	)
