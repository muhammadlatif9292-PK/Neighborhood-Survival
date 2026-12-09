class_name SafetyTypes
extends RefCounted

enum Faction { PROTECTED_CAMEO, PROTECTED_ALLY, NEUTRAL, HOSTILE }
const UNTAGGED: int = -1
enum FearState { CALM, RATTLED, PANICKING, BOLTS }
enum Vec { RAY, AIM_ASSIST, BALLISTIC, AOE, MELEE }


static func faction_name(code: int) -> StringName:
	if code == UNTAGGED:
		return &"UNTAGGED"
	var keys: Array = Faction.keys()
	if code >= 0 and code < keys.size():
		return StringName(str(keys[code]))
	return &"UNTAGGED"


static func fear_state_name(code: int) -> StringName:
	var keys: Array = FearState.keys()
	if code >= 0 and code < keys.size():
		return StringName(str(keys[code]))
	return &"CALM"


static func vec_name(code: int) -> StringName:
	var keys: Array = Vec.keys()
	if code >= 0 and code < keys.size():
		return StringName(str(keys[code]))
	return &"RAY"
