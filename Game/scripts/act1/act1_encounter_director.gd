class_name Act1EncounterDirector
extends Node

## Architecture:
## Central signal-driven orchestrator for the Act 1 Prologue street gameplay loop.
## Connects to PrologueBuilder's `street_entered` signal and dynamically spawns and
## coordinates:
##   - Act1PlayerCombatAdapter (Fists -> Jammed Revolver -> Working Revolver)
##   - 3x Act1ZombieAI (FSM: Idle, Chase, Attack, Dead — strictly ignoring the Kid)
##   - Act1KidNPC (mildly infected, hilarious, holds Machine Oil, 2 playful dodges)
##   - Act1RustedRevolverPickup (ground pickup near the Kid)
##   - Act1HudController (Health, screaming ESCAPE! low-HP banner, touch buttons)
##
## Lifecycle & Leak Guarantee:
## Tracks every spawned entity and disconnects every signal in `_cleanup_encounter()`
## and `_exit_tree()`, guaranteeing zero dangling references or leaked listeners.

enum NarrativeStage {
	BEDROOM,
	STREET_FISTS,
	ESCAPE_ALERT,
	REVOLVER_JAMMED,
	CHASE_KID_FOR_OIL,
	FIX_REVOLVER,
	SHOOT_ZOMBIES,
	ACT1_CLEARED,
}

signal stage_changed(old_stage: int, new_stage: int)
signal act1_completed

var _stage: int = NarrativeStage.BEDROOM
var _street_root: Node3D = null
var _player_body: CharacterBody3D = null
var _combat_adapter: Act1PlayerCombatAdapter = null
var _weapon_ctrl: Act1WeaponController = null
var _hud: Act1HudController = null
var _kid_npc: Act1KidNPC = null
var _revolver_pickup: Act1RustedRevolverPickup = null
var _zombies: Array[Act1ZombieAI] = []
var _prologue_source: Node = null


func bind_to_prologue_builder(prologue_builder: Node) -> void:
	if _prologue_source == prologue_builder:
		return
	_unbind_prologue_builder()
	_prologue_source = prologue_builder
	if is_instance_valid(_prologue_source) and _prologue_source.has_signal("street_entered"):
		if not _prologue_source.is_connected("street_entered", _on_street_entered):
			_prologue_source.connect("street_entered", _on_street_entered)


func get_stage() -> int:
	return _stage


func _on_street_entered(street_root: Node3D, player: CharacterBody3D) -> void:
	start_street_encounter(street_root, player)


func start_street_encounter(street_root: Node3D, player: CharacterBody3D) -> void:
	_cleanup_encounter()
	_street_root = street_root
	_player_body = player
	if not is_instance_valid(_street_root) or not is_instance_valid(_player_body):
		return

	# 1. Attach player combat adapter without modifying Game/scripts/player.gd
	_combat_adapter = Act1PlayerCombatAdapter.new()
	_combat_adapter.name = "Act1PlayerCombatAdapter"
	_player_body.add_child(_combat_adapter)
	_combat_adapter.setup(_player_body, Callable(self, "_get_live_zombies"))
	_weapon_ctrl = _combat_adapter.get_weapon_controller()

	_combat_adapter.health_changed.connect(_on_player_health_changed)
	_combat_adapter.low_health_escape_triggered.connect(_on_low_health_escape)
	_combat_adapter.player_downed.connect(_on_player_downed)
	_combat_adapter.interact_requested.connect(_on_interact_requested)

	if _weapon_ctrl != null:
		_weapon_ctrl.weapon_state_changed.connect(_on_weapon_state_changed)
		_weapon_ctrl.revolver_jammed_click.connect(_on_revolver_jammed_click)
		_weapon_ctrl.oil_collected.connect(_on_oil_collected)
		_weapon_ctrl.revolver_fixed.connect(_on_revolver_fixed)
		_weapon_ctrl.ammo_changed.connect(_on_ammo_changed)

	# 2. Spawn mobile-first HUD
	_hud = Act1HudController.new()
	_street_root.add_child(_hud)
	_hud.primary_action_pressed.connect(_on_hud_primary_pressed)
	_hud.interact_action_pressed.connect(_on_interact_requested)
	_hud.fix_oil_action_pressed.connect(_on_hud_fix_pressed)
	_hud.retry_pressed.connect(_on_retry_pressed)
	_hud.update_health(_combat_adapter.get_health(), _combat_adapter.get_max_health())
	_refresh_weapon_hud()

	# 3. Spawn hilarious mildly infected Kid NPC (ignored by zombies)
	_kid_npc = Act1KidNPC.new()
	_kid_npc.name = "Act1KidNPC"
	_kid_npc.position = Vector3(2.2, 0.0, -13.5)
	_street_root.add_child(_kid_npc)
	_kid_npc.banter_spoken.connect(_on_kid_banter)
	_kid_npc.oil_handed_over.connect(_on_kid_oil_handed_over)
	_kid_npc.player_proximity_changed.connect(_on_interact_proximity_changed)

	# 4. Spawn rusted Revolver on the ground near the Kid
	_revolver_pickup = Act1RustedRevolverPickup.new()
	_revolver_pickup.position = Vector3(0.4, 0.0, -11.4)
	_street_root.add_child(_revolver_pickup)
	_revolver_pickup.revolver_picked_up.connect(_on_revolver_picked_up)
	_revolver_pickup.player_in_pickup_range.connect(_on_interact_proximity_changed)

	# 5. Spawn 3 street zombies targeting ONLY the player
	var spawn_points: Array[Vector3] = [
		Vector3(-1.8, 0.0, -7.2),
		Vector3(1.9, 0.0, -9.2),
		Vector3(-0.6, 0.0, -15.6),
	]
	for idx: int in range(spawn_points.size()):
		var zombie := Act1ZombieAI.new()
		zombie.name = "Act1Zombie_%02d" % idx
		zombie.position = spawn_points[idx]
		_street_root.add_child(zombie)
		zombie.set_target(_player_body)
		zombie.strike_landed.connect(_on_zombie_strike_landed)
		zombie.defeated.connect(_on_zombie_defeated)
		_zombies.append(zombie)

	_set_stage(NarrativeStage.STREET_FISTS)
	_hud.set_objective("Infected approaching! Fight with FISTS — watch your health!")


func _get_live_zombies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for z in _zombies:
		if is_instance_valid(z) and not z.is_dead():
			out.append(z)
	return out


func _on_zombie_strike_landed(_zombie: Act1ZombieAI, damage: float, knockback_dir: Vector3) -> void:
	if is_instance_valid(_combat_adapter):
		_combat_adapter.apply_zombie_hit(damage, knockback_dir)


func _on_zombie_defeated(_zombie: Act1ZombieAI) -> void:
	var remaining: int = _get_live_zombies().size()
	if remaining <= 0 and _stage != NarrativeStage.ACT1_CLEARED:
		_set_stage(NarrativeStage.ACT1_CLEARED)
		if is_instance_valid(_hud):
			_hud.set_escape_alert(false)
			_hud.set_objective("Street cleared! Hamad survived the first wave.")
			_hud.show_banter("Kid: WHOA! You actually fixed it! Okay, now we're teammates!", 6.0)
		act1_completed.emit()


func _on_player_health_changed(current_hp: float, max_hp: float) -> void:
	if is_instance_valid(_hud):
		_hud.update_health(current_hp, max_hp)


func _on_low_health_escape(_current_hp: float) -> void:
	if _stage == NarrativeStage.STREET_FISTS:
		_set_stage(NarrativeStage.ESCAPE_ALERT)
	if is_instance_valid(_hud):
		_hud.set_escape_alert(true)
		_hud.set_objective("ESCAPE! Break away down the street toward the kid and rusted revolver!")


func _on_player_downed() -> void:
	if is_instance_valid(_hud):
		_hud.set_escape_alert(false)
		_hud.set_retry_visible(true, "Hamad was overwhelmed. Tap RETRY STREET to try again.")


func _on_interact_requested() -> void:
	if not is_instance_valid(_player_body) or _weapon_ctrl == null:
		return

	if is_instance_valid(_revolver_pickup) and not _revolver_pickup.is_collected():
		if _revolver_pickup.try_collect(_player_body):
			return

	if is_instance_valid(_kid_npc) and _kid_npc.has_oil():
		var has_jammed: bool = _weapon_ctrl.get_state() == Act1WeaponController.WeaponState.JAMMED_REVOLVER
		_kid_npc.try_interact(_player_body, has_jammed)


func _on_revolver_picked_up(_player: Node3D) -> void:
	if _weapon_ctrl == null:
		return
	_weapon_ctrl.pickup_rusted_revolver()
	_set_stage(NarrativeStage.REVOLVER_JAMMED)
	if is_instance_valid(_hud):
		_hud.set_objective("Rusted Revolver picked up — try firing or chase the Kid for Machine Oil!")
		_hud.show_banter("The revolver's cylinder is rusted stiff! It needs oil.", 4.0)
	_refresh_weapon_hud()


func _on_revolver_jammed_click() -> void:
	if _stage == NarrativeStage.REVOLVER_JAMMED:
		_set_stage(NarrativeStage.CHASE_KID_FOR_OIL)
	if is_instance_valid(_hud):
		_hud.show_banter("*CLICK!* JAMMED! Chase the kid holding the Machine Oil bottle!", 4.0)
		_hud.set_objective("Revolver JAMMED! Chase the Kid NPC and grab the Machine Oil!")


func _on_kid_banter(line: String) -> void:
	if is_instance_valid(_hud):
		_hud.show_banter("Kid: " + line, 4.5)


func _on_kid_oil_handed_over(_player: Node3D) -> void:
	if _weapon_ctrl != null:
		_weapon_ctrl.collect_machine_oil()


func _on_oil_collected() -> void:
	_set_stage(NarrativeStage.FIX_REVOLVER)
	_refresh_weapon_hud()
	if is_instance_valid(_hud):
		_hud.set_objective("Machine Oil obtained! Press [F] or tap FIX WITH OIL to free the revolver!")


func _on_revolver_fixed(ammo_loaded: int) -> void:
	_set_stage(NarrativeStage.SHOOT_ZOMBIES)
	_refresh_weapon_hud()
	if is_instance_valid(_hud):
		_hud.set_escape_alert(false)
		_hud.set_objective("Revolver freed (%d rounds)! Defeat the remaining zombies!" % ammo_loaded)
		_hud.show_banter("Cylinder oiled and spinning cleanly! Time to fight back!", 3.5)


func _on_weapon_state_changed(_old_state: int, _new_state: int) -> void:
	_refresh_weapon_hud()


func _on_ammo_changed(_current_ammo: int, _max_ammo: int) -> void:
	_refresh_weapon_hud()


func _on_interact_proximity_changed(_in_range: bool) -> void:
	if not is_instance_valid(_hud):
		return
	if is_instance_valid(_revolver_pickup) and _revolver_pickup.is_player_in_range():
		_hud.set_interact_prompt(true, "PICK UP\nREVOLVER")
		return
	if is_instance_valid(_kid_npc) and _kid_npc.has_oil() and _kid_npc.is_player_in_range():
		_hud.set_interact_prompt(true, "ASK KID\nFOR OIL")
		return
	_hud.set_interact_prompt(false)


func _on_hud_primary_pressed() -> void:
	if is_instance_valid(_combat_adapter):
		_combat_adapter.trigger_primary_action()


func _on_hud_fix_pressed() -> void:
	if is_instance_valid(_combat_adapter):
		_combat_adapter.trigger_fix_revolver()


func _on_retry_pressed() -> void:
	if is_instance_valid(_street_root) and is_instance_valid(_player_body):
		_player_body.position = Vector3(0.0, 0.95, -1.2)
		start_street_encounter(_street_root, _player_body)


func _refresh_weapon_hud() -> void:
	if is_instance_valid(_hud) and _weapon_ctrl != null:
		_hud.update_weapon_display(_weapon_ctrl.get_state_label(), _weapon_ctrl.can_fix_revolver())


func _set_stage(next_stage: int) -> void:
	if _stage == next_stage:
		return
	var prev: int = _stage
	_stage = next_stage
	stage_changed.emit(prev, next_stage)


func _cleanup_encounter() -> void:
	if is_instance_valid(_combat_adapter):
		if _combat_adapter.health_changed.is_connected(_on_player_health_changed):
			_combat_adapter.health_changed.disconnect(_on_player_health_changed)
		if _combat_adapter.low_health_escape_triggered.is_connected(_on_low_health_escape):
			_combat_adapter.low_health_escape_triggered.disconnect(_on_low_health_escape)
		if _combat_adapter.player_downed.is_connected(_on_player_downed):
			_combat_adapter.player_downed.disconnect(_on_player_downed)
		if _combat_adapter.interact_requested.is_connected(_on_interact_requested):
			_combat_adapter.interact_requested.disconnect(_on_interact_requested)
		_combat_adapter.queue_free()
	_combat_adapter = null

	if is_instance_valid(_weapon_ctrl):
		if _weapon_ctrl.weapon_state_changed.is_connected(_on_weapon_state_changed):
			_weapon_ctrl.weapon_state_changed.disconnect(_on_weapon_state_changed)
		if _weapon_ctrl.revolver_jammed_click.is_connected(_on_revolver_jammed_click):
			_weapon_ctrl.revolver_jammed_click.disconnect(_on_revolver_jammed_click)
		if _weapon_ctrl.oil_collected.is_connected(_on_oil_collected):
			_weapon_ctrl.oil_collected.disconnect(_on_oil_collected)
		if _weapon_ctrl.revolver_fixed.is_connected(_on_revolver_fixed):
			_weapon_ctrl.revolver_fixed.disconnect(_on_revolver_fixed)
		if _weapon_ctrl.ammo_changed.is_connected(_on_ammo_changed):
			_weapon_ctrl.ammo_changed.disconnect(_on_ammo_changed)
	_weapon_ctrl = null

	if is_instance_valid(_hud):
		if _hud.primary_action_pressed.is_connected(_on_hud_primary_pressed):
			_hud.primary_action_pressed.disconnect(_on_hud_primary_pressed)
		if _hud.interact_action_pressed.is_connected(_on_interact_requested):
			_hud.interact_action_pressed.disconnect(_on_interact_requested)
		if _hud.fix_oil_action_pressed.is_connected(_on_hud_fix_pressed):
			_hud.fix_oil_action_pressed.disconnect(_on_hud_fix_pressed)
		if _hud.retry_pressed.is_connected(_on_retry_pressed):
			_hud.retry_pressed.disconnect(_on_retry_pressed)
		_hud.queue_free()
	_hud = null

	if is_instance_valid(_kid_npc):
		if _kid_npc.banter_spoken.is_connected(_on_kid_banter):
			_kid_npc.banter_spoken.disconnect(_on_kid_banter)
		if _kid_npc.oil_handed_over.is_connected(_on_kid_oil_handed_over):
			_kid_npc.oil_handed_over.disconnect(_on_kid_oil_handed_over)
		if _kid_npc.player_proximity_changed.is_connected(_on_interact_proximity_changed):
			_kid_npc.player_proximity_changed.disconnect(_on_interact_proximity_changed)
		_kid_npc.queue_free()
	_kid_npc = null

	if is_instance_valid(_revolver_pickup):
		if _revolver_pickup.revolver_picked_up.is_connected(_on_revolver_picked_up):
			_revolver_pickup.revolver_picked_up.disconnect(_on_revolver_picked_up)
		if _revolver_pickup.player_in_pickup_range.is_connected(_on_interact_proximity_changed):
			_revolver_pickup.player_in_pickup_range.disconnect(_on_interact_proximity_changed)
		_revolver_pickup.queue_free()
	_revolver_pickup = null

	for z in _zombies:
		if is_instance_valid(z):
			if z.strike_landed.is_connected(_on_zombie_strike_landed):
				z.strike_landed.disconnect(_on_zombie_strike_landed)
			if z.defeated.is_connected(_on_zombie_defeated):
				z.defeated.disconnect(_on_zombie_defeated)
			z.queue_free()
	_zombies.clear()


func _unbind_prologue_builder() -> void:
	if is_instance_valid(_prologue_source) and _prologue_source.has_signal("street_entered"):
		if _prologue_source.is_connected("street_entered", _on_street_entered):
			_prologue_source.disconnect("street_entered", _on_street_entered)
	_prologue_source = null


func _exit_tree() -> void:
	_unbind_prologue_builder()
	_cleanup_encounter()
	_street_root = null
	_player_body = null
